import {
  Archive,
  ArrowLeft,
  ArrowRight,
  Bell,
  CalendarClock,
  CheckCircle2,
  Clock,
  History,
  Image as ImageIcon,
  RotateCcw,
  Save,
  Send,
  Smartphone,
  Sparkles,
  Trash2,
  Undo2,
  Video,
  FileText,
} from 'lucide-react';
import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import {
  EmptyState,
  ErrorBanner,
  SkeletonCard,
  StatusBadge,
} from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type {
  ActivityLogEntry,
  AlertSeverity,
  CategoryItem,
  ContentBlock,
  PostContentType,
  PostSavePayload,
  PostSeo,
  PostStatus,
  PostVersionEntry,
  PostVisibility,
  TagItem,
  VerifiedMediaItem,
} from '../../services/portalBackend';
import { BlockEditor, VerifiedMediaPickerDialog } from './BlockEditor';
import { MobilePostPreview } from './MobilePostPreview';

function slugify(input: string): string {
  return input
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-')
    .slice(0, 80);
}

function formatDateTime(iso: string | null, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(d);
}

function defaultFutureDatetimeLocal(): string {
  const d = new Date(Date.now() + 2 * 60 * 60 * 1000);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function PostEditorPage() {
  const { postId: routePostId } = useParams();
  const isNew = !routePostId || routePostId === 'new';

  const { backend, hasRole, profile } = useAuth();
  const { strings, locale, dir } = useI18n();
  const { pushToast } = useToast();
  const navigate = useNavigate();

  const isAdmin = hasRole(['admin', 'super_admin']);

  const [loading, setLoading] = useState(!isNew);
  const [error, setError] = useState<string | null>(null);
  const [activeTab, setActiveTab] = useState<'content' | 'preview' | 'versions'>('content');
  const [editLang, setEditLang] = useState<'ar' | 'en'>(locale);

  const [categories, setCategories] = useState<CategoryItem[]>([]);
  const [tags, setTags] = useState<TagItem[]>([]);
  const [status, setStatus] = useState<PostStatus>('draft');
  const [currentVersion, setCurrentVersion] = useState(1);
  const [versions, setVersions] = useState<PostVersionEntry[]>([]);
  const [auditLogs, setAuditLogs] = useState<ActivityLogEntry[]>([]);
  const [lastReviewNote, setLastReviewNote] = useState<string | null>(null);
  const [coverUrl, setCoverUrl] = useState<string | null>(null);

  // Editable fields
  const [slug, setSlug] = useState('');
  const [slugTouched, setSlugTouched] = useState(!isNew);
  const [contentType, setContentType] = useState<PostContentType>('article');
  const [alertSeverity, setAlertSeverity] = useState<AlertSeverity>('warning');
  const [titleAr, setTitleAr] = useState('');
  const [titleEn, setTitleEn] = useState('');
  const [summaryAr, setSummaryAr] = useState('');
  const [summaryEn, setSummaryEn] = useState('');
  const [blocksAr, setBlocksAr] = useState<ContentBlock[]>([]);
  const [blocksEn, setBlocksEn] = useState<ContentBlock[]>([]);
  const [coverMediaId, setCoverMediaId] = useState<string | null>(null);
  const [galleryMediaIds, setGalleryMediaIds] = useState<string[]>([]);
  const [videoMediaId, setVideoMediaId] = useState<string | null>(null);
  const [categoryId, setCategoryId] = useState('');
  const [tagIds, setTagIds] = useState<string[]>([]);
  const [authorDisplayName, setAuthorDisplayName] = useState(
    profile?.displayName || 'CYBERELLE Editorial',
  );
  const [visibility, setVisibility] = useState<PostVisibility>('public');
  const [featured, setFeatured] = useState(false);
  const [seo, setSeo] = useState<PostSeo>({});
  const [changeSummary, setChangeSummary] = useState('');

  // Autosave / Save status
  const [saveState, setSaveState] = useState<
    'idle' | 'dirty' | 'saving' | 'autosaved' | 'saved' | 'error'
  >('idle');
  const hydratedRef = useRef(false);
  const lastSavedSnapshotRef = useRef<string | null>(null);

  // Dialogs
  const [publishConfirmOpen, setPublishConfirmOpen] = useState(false);
  const [deleteConfirmOpen, setDeleteConfirmOpen] = useState(false);
  const [restoreVersionTarget, setRestoreVersionTarget] = useState<number | null>(null);
  const [scheduleOpen, setScheduleOpen] = useState(false);
  const [scheduleValue, setScheduleValue] = useState(defaultFutureDatetimeLocal);
  const [scheduleError, setScheduleError] = useState<string | null>(null);
  const [reviewNoteOpen, setReviewNoteOpen] = useState(false);
  const [reviewNoteInput, setReviewNoteInput] = useState('');

  // Verified Media Picker
  const [pickerOpen, setPickerOpen] = useState(false);
  const [pickerType, setPickerType] = useState<'image' | 'video'>('image');
  const [pickerItems, setPickerItems] = useState<VerifiedMediaItem[]>([]);
  const [pickerLoading, setPickerLoading] = useState(false);
  const pickerCallbackRef = useRef<((m: VerifiedMediaItem) => void) | null>(null);

  const scheduleDialogRef = useRef<HTMLDialogElement>(null);
  const reviewDialogRef = useRef<HTMLDialogElement>(null);
  const scheduleTitleId = useId();
  const reviewTitleId = useId();

  useEffect(() => {
    const d = scheduleDialogRef.current;
    if (!d) return;
    if (scheduleOpen && !d.open) {
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
    } else if (!scheduleOpen && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [scheduleOpen]);

  useEffect(() => {
    const d = reviewDialogRef.current;
    if (!d) return;
    if (reviewNoteOpen && !d.open) {
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
    } else if (!reviewNoteOpen && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [reviewNoteOpen]);

  const loadAll = useCallback(async () => {
    setError(null);
    try {
      const [cats, tgs] = await Promise.all([
        backend.listCategories(),
        backend.listTags(),
      ]);
      setCategories(cats);
      setTags(tgs);
      if (isNew) {
        if (cats.length > 0 && !categoryId) setCategoryId(cats[0].id);
        hydratedRef.current = true;
        setLoading(false);
        return;
      }
      setLoading(true);
      const detail = await backend.getPostDetail(routePostId!);
      const p = detail.post;
      setStatus(p.status);
      setCurrentVersion(p.currentVersion);
      setVersions(detail.versions);
      setAuditLogs(detail.auditLogs);
      setLastReviewNote(p.lastReviewNote);
      setCoverUrl(p.coverUrls?.card800 ?? p.coverUrls?.hero1200 ?? null);

      setSlug(p.slug);
      setSlugTouched(true);
      setContentType(p.contentType);
      setAlertSeverity(p.alertSeverity ?? 'warning');
      setTitleAr(p.titleAr);
      setTitleEn(p.titleEn);
      setSummaryAr(p.summaryAr);
      setSummaryEn(p.summaryEn);
      setBlocksAr(p.blocksAr);
      setBlocksEn(p.blocksEn);
      setCoverMediaId(p.coverMediaId);
      setGalleryMediaIds(p.galleryMediaIds);
      setVideoMediaId(p.videoMediaId);
      setCategoryId(p.categoryId);
      setTagIds(p.tagIds);
      setAuthorDisplayName(p.authorDisplayName || 'CYBERELLE Editorial');
      setVisibility(p.visibility);
      setFeatured(p.featured);
      setSeo(p.seo ?? {});
      lastSavedSnapshotRef.current = JSON.stringify({
        slug: p.slug.trim(),
        contentType: p.contentType,
        alertSeverity: p.contentType === 'security_alert' ? (p.alertSeverity ?? 'warning') : null,
        titleAr: p.titleAr.trim(),
        titleEn: p.titleEn.trim(),
        summaryAr: p.summaryAr.trim(),
        summaryEn: p.summaryEn.trim(),
        blocksAr: p.blocksAr,
        blocksEn: p.blocksEn,
        coverMediaId: p.coverMediaId,
        galleryMediaIds: p.galleryMediaIds,
        videoMediaId: p.videoMediaId,
        categoryId: p.categoryId,
        tagIds: p.tagIds,
        authorDisplayName: (p.authorDisplayName || 'CYBERELLE Editorial').trim(),
        visibility: p.visibility,
        featured: p.featured,
        seo: p.seo ?? {},
      });
      setSaveState('idle');
      hydratedRef.current = true;
    } catch {
      setError(strings.cms.loadPostsError);
    } finally {
      setLoading(false);
    }
  }, [backend, isNew, routePostId, categoryId, strings.cms.loadPostsError]);

  useEffect(() => {
    void loadAll();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [routePostId]);

  const canEditFields =
    status !== 'archived' && (isAdmin || status === 'draft' || status === 'in_review');

  const buildPayload = useCallback((): PostSavePayload => {
    return {
      slug: slug.trim(),
      contentType,
      alertSeverity: contentType === 'security_alert' ? alertSeverity : null,
      titleAr: titleAr.trim(),
      titleEn: titleEn.trim(),
      summaryAr: summaryAr.trim(),
      summaryEn: summaryEn.trim(),
      blocksAr,
      blocksEn,
      coverMediaId,
      galleryMediaIds,
      videoMediaId,
      categoryId,
      tagIds,
      authorDisplayName: authorDisplayName.trim() || 'CYBERELLE Editorial',
      visibility,
      featured,
      seo,
    };
  }, [
    slug,
    contentType,
    alertSeverity,
    titleAr,
    titleEn,
    summaryAr,
    summaryEn,
    blocksAr,
    blocksEn,
    coverMediaId,
    galleryMediaIds,
    videoMediaId,
    categoryId,
    tagIds,
    authorDisplayName,
    visibility,
    featured,
    seo,
  ]);

  // Mark dirty ONLY when payload actually diverges from last loaded/saved snapshot
  useEffect(() => {
    if (!hydratedRef.current || !canEditFields) return;
    if (lastSavedSnapshotRef.current === null) return;
    const currentSnapshot = JSON.stringify(buildPayload());
    if (currentSnapshot === lastSavedSnapshotRef.current) return;
    setSaveState((prev) => (prev === 'saving' ? prev : 'dirty'));
  }, [buildPayload, canEditFields]);

  // Debounced autosave (2500ms) for existing editable drafts only (no version noise)
  useEffect(() => {
    if (
      isNew ||
      !routePostId ||
      !hydratedRef.current ||
      saveState !== 'dirty' ||
      status !== 'draft' ||
      !canEditFields
    ) {
      return;
    }
    if (!slug.trim() || (!titleAr.trim() && !titleEn.trim()) || !categoryId) return;

    const timer = window.setTimeout(async () => {
      try {
        setSaveState('saving');
        const nextPayload = buildPayload();
        await backend.updatePost(routePostId, nextPayload, { autosave: true });
        lastSavedSnapshotRef.current = JSON.stringify(nextPayload);
        setSaveState('autosaved');
      } catch {
        setSaveState('error');
      }
    }, 2500);
    return () => window.clearTimeout(timer);
  }, [
    isNew,
    routePostId,
    saveState,
    status,
    canEditFields,
    slug,
    titleAr,
    titleEn,
    categoryId,
    backend,
    buildPayload,
  ]);

  async function handleExplicitSave() {
    if (!slug.trim() || slug.trim().length < 3) {
      setError(strings.cms.fields.slugError);
      return;
    }
    if (!titleAr.trim() && !titleEn.trim()) {
      setError(strings.cms.toasts.genericError);
      return;
    }
    if (!categoryId) {
      setError(strings.cms.toasts.genericError);
      return;
    }

    setError(null);
    setSaveState('saving');
    try {
      if (isNew) {
        const res = await backend.createPost(buildPayload());
        pushToast(strings.cms.toasts.postCreated, 'ok');
        navigate(`/posts/${res.postId}`, { replace: true });
      } else {
        const res = await backend.updatePost(routePostId!, buildPayload(), {
          autosave: false,
          ...(changeSummary.trim() ? { changeSummary: changeSummary.trim() } : {}),
        });
        setCurrentVersion(res.currentVersion);
        setChangeSummary('');
        setSaveState('saved');
        pushToast(strings.cms.toasts.postSaved, 'ok');
        await loadAll();
      }
    } catch (err) {
      setSaveState('error');
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleTransition(
    targetStatus: PostStatus,
    extra?: { scheduledAtIso?: string; reviewNote?: string },
  ) {
    if (!routePostId || isNew) return;
    setError(null);
    try {
      const res = await backend.transitionPostStatus({
        postId: routePostId,
        targetStatus,
        ...(extra?.scheduledAtIso ? { scheduledAtIso: extra.scheduledAtIso } : {}),
        ...(extra?.reviewNote ? { reviewNote: extra.reviewNote } : {}),
      });
      setStatus(res.status);
      setCurrentVersion(res.currentVersion);
      pushToast(
        strings.cms.toasts.transitioned(strings.cms.statuses[res.status]),
        'ok',
      );
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleRestoreVersion(versionNumber: number) {
    if (!routePostId || isNew) return;
    setError(null);
    try {
      await backend.restorePostVersion(routePostId, versionNumber);
      pushToast(strings.cms.toasts.versionRestored(versionNumber), 'ok');
      await loadAll();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleDelete() {
    if (!routePostId || isNew) return;
    setError(null);
    try {
      await backend.deletePost(routePostId);
      pushToast(strings.cms.toasts.postDeleted, 'ok');
      navigate('/posts', { replace: true });
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function openMediaPicker(
    resourceType: 'image' | 'video',
    onSelect: (m: VerifiedMediaItem) => void,
  ) {
    pickerCallbackRef.current = onSelect;
    setPickerType(resourceType);
    setPickerOpen(true);
    setPickerLoading(true);
    try {
      const items = await backend.listVerifiedMedia(resourceType);
      setPickerItems(items);
    } catch {
      setPickerItems([]);
    } finally {
      setPickerLoading(false);
    }
  }

  const BackIcon = dir === 'rtl' ? ArrowRight : ArrowLeft;
  const currentCat = categories.find((c) => c.id === categoryId);

  if (loading) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        <SkeletonCard height={86} />
        <SkeletonCard height={360} />
      </div>
    );
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      {/* Header & Lifecycle Action Bar */}
      <header className="cy-editor-header">
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.7rem', flexWrap: 'wrap' }}>
          <Link to="/posts" className="cy-btn cy-btn-secondary" style={{ minBlockSize: '38px' }}>
            <BackIcon size={16} aria-hidden="true" />
            <span>{strings.cms.backToPosts}</span>
          </Link>

          <StatusBadge
            tone={
              status === 'published'
                ? 'ok'
                : status === 'scheduled'
                  ? 'warn'
                  : status === 'in_review'
                    ? 'info'
                    : status === 'archived'
                      ? 'muted'
                      : 'brand'
            }
          >
            {strings.cms.statuses[status]}
          </StatusBadge>

          {!isNew && (
            <span className="cy-mono" style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
              {strings.cms.versionBadge(currentVersion)}
            </span>
          )}

          <StatusBadge
            tone={
              saveState === 'error'
                ? 'danger'
                : saveState === 'dirty'
                  ? 'warn'
                  : saveState === 'saved' || saveState === 'autosaved'
                    ? 'ok'
                    : 'muted'
            }
          >
            <Clock size={11} aria-hidden="true" />
            <span>{strings.cms.saveStatus[saveState]}</span>
          </StatusBadge>
        </div>

        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.5rem', alignItems: 'center' }}>
          {canEditFields && (
            <button
              type="button"
              className="cy-btn cy-btn-primary"
              onClick={() => void handleExplicitSave()}
              disabled={saveState === 'saving'}
            >
              <Save size={15} aria-hidden="true" />
              <span>{isNew ? strings.cms.createDraft : strings.cms.saveRevision}</span>
            </button>
          )}

          {/* Role-gated Lifecycle Transitions */}
          {!isNew && status === 'draft' && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={() => void handleTransition('in_review')}
            >
              <Send size={15} aria-hidden="true" />
              <span>{strings.cms.submitForReview}</span>
            </button>
          )}

          {!isNew && isAdmin && (status === 'in_review' || status === 'scheduled') && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={() => {
                setReviewNoteInput('');
                setReviewNoteOpen(true);
              }}
            >
              <Undo2 size={15} aria-hidden="true" />
              <span>{strings.cms.returnToDraft}</span>
            </button>
          )}

          {!isNew && isAdmin && (status === 'draft' || status === 'in_review') && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={() => {
                setScheduleError(null);
                setScheduleValue(defaultFutureDatetimeLocal());
                setScheduleOpen(true);
              }}
            >
              <CalendarClock size={15} aria-hidden="true" />
              <span>{strings.cms.schedulePublish}</span>
            </button>
          )}

          {!isNew &&
            isAdmin &&
            (status === 'draft' || status === 'in_review' || status === 'scheduled') && (
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                style={{ borderColor: 'var(--cy-essential)', color: 'var(--cy-essential)' }}
                onClick={() => setPublishConfirmOpen(true)}
              >
                <CheckCircle2 size={15} aria-hidden="true" />
                <span>{strings.cms.publishNow}</span>
              </button>
            )}

          {!isNew && isAdmin && status === 'published' && (
            <>
              {visibility === 'public' && (
                <Link
                  to={`/notifications?postId=${encodeURIComponent(routePostId!)}`}
                  className="cy-btn cy-btn-secondary"
                >
                  <Bell size={15} aria-hidden="true" />
                  <span>{strings.governance.notifications.sendForPost}</span>
                </Link>
              )}
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                onClick={() => void handleTransition('draft')}
              >
                <Undo2 size={15} aria-hidden="true" />
                <span>{strings.cms.unpublish}</span>
              </button>
            </>
          )}

          {!isNew && isAdmin && status !== 'archived' && (
            <button
              type="button"
              className="cy-btn cy-btn-danger"
              onClick={() => void handleTransition('archived')}
            >
              <Archive size={15} aria-hidden="true" />
              <span>{strings.cms.archivePost}</span>
            </button>
          )}

          {!isNew && isAdmin && status === 'archived' && (
            <>
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                onClick={() => void handleTransition('draft')}
              >
                <RotateCcw size={15} aria-hidden="true" />
                <span>{strings.cms.restoreDraft}</span>
              </button>
              <button
                type="button"
                className="cy-btn cy-btn-danger-solid"
                onClick={() => setDeleteConfirmOpen(true)}
              >
                <Trash2 size={15} aria-hidden="true" />
                <span>{strings.cms.deletePost}</span>
              </button>
            </>
          )}
        </div>
      </header>

      {error && <ErrorBanner message={error} />}

      {lastReviewNote && (
        <div className="cy-banner cy-banner-info">
          <FileText size={16} aria-hidden="true" />
          <span>
            <strong>{strings.cms.reviewNoteLabel}:</strong> {lastReviewNote}
          </span>
        </div>
      )}

      {/* Accessible Tablist */}
      <div className="cy-tablist" role="tablist" aria-label={strings.cms.editPost}>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'content'}
          className="cy-tab"
          onClick={() => setActiveTab('content')}
        >
          <FileText size={15} aria-hidden="true" />
          <span>{strings.cms.tabs.content}</span>
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'preview'}
          className="cy-tab"
          onClick={() => setActiveTab('preview')}
        >
          <Smartphone size={15} aria-hidden="true" />
          <span>{strings.cms.tabs.preview}</span>
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'versions'}
          className="cy-tab"
          onClick={() => setActiveTab('versions')}
        >
          <History size={15} aria-hidden="true" />
          <span>{strings.cms.tabs.versions}</span>
        </button>
      </div>

      {/* Tab 1: Content & Metadata */}
      {activeTab === 'content' && (
        <div className="cy-editor-grid">
          <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.65rem' }}>
              <div className="cy-lang-pill-group" role="group" aria-label="Content language">
                <button
                  type="button"
                  className={`cy-lang-pill ${editLang === 'ar' ? 'active' : ''}`}
                  onClick={() => setEditLang('ar')}
                >
                  {strings.cms.preview.langAr}
                </button>
                <button
                  type="button"
                  className={`cy-lang-pill ${editLang === 'en' ? 'active' : ''}`}
                  onClick={() => setEditLang('en')}
                >
                  {strings.cms.preview.langEn}
                </button>
              </div>
              {!isNew && canEditFields && (
                <input
                  type="text"
                  className="cy-input"
                  style={{ maxInlineSize: '280px', minBlockSize: '36px', fontSize: '0.82rem' }}
                  value={changeSummary}
                  onChange={(e) => setChangeSummary(e.target.value)}
                  placeholder={strings.cms.changeSummaryPlaceholder}
                  aria-label={strings.cms.changeSummaryLabel}
                />
              )}
            </div>

            {editLang === 'ar' ? (
              <div dir="rtl" style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
                <div className="cy-field">
                  <label htmlFor="post-title-ar" className="cy-label">
                    {strings.cms.fields.titleAr}
                  </label>
                  <input
                    id="post-title-ar"
                    className="cy-input"
                    disabled={!canEditFields}
                    value={titleAr}
                    onChange={(e) => setTitleAr(e.target.value)}
                    maxLength={140}
                  />
                </div>
                <div className="cy-field">
                  <label htmlFor="post-summary-ar" className="cy-label">
                    {strings.cms.fields.summaryAr}
                  </label>
                  <textarea
                    id="post-summary-ar"
                    className="cy-textarea"
                    style={{ minBlockSize: '74px' }}
                    disabled={!canEditFields}
                    value={summaryAr}
                    onChange={(e) => setSummaryAr(e.target.value)}
                    maxLength={320}
                  />
                </div>
                <BlockEditor
                  blocks={blocksAr}
                  dir="rtl"
                  disabled={!canEditFields}
                  onChange={setBlocksAr}
                  onRequestMediaPick={(type, cb) => void openMediaPicker(type, cb)}
                />
              </div>
            ) : (
              <div dir="ltr" style={{ display: 'flex', flexDirection: 'column', gap: '0.9rem' }}>
                <div className="cy-field">
                  <label htmlFor="post-title-en" className="cy-label">
                    {strings.cms.fields.titleEn}
                  </label>
                  <input
                    id="post-title-en"
                    className="cy-input"
                    disabled={!canEditFields}
                    value={titleEn}
                    onChange={(e) => {
                      const val = e.target.value;
                      setTitleEn(val);
                      if (!slugTouched) setSlug(slugify(val));
                    }}
                    maxLength={140}
                  />
                </div>
                <div className="cy-field">
                  <label htmlFor="post-summary-en" className="cy-label">
                    {strings.cms.fields.summaryEn}
                  </label>
                  <textarea
                    id="post-summary-en"
                    className="cy-textarea"
                    style={{ minBlockSize: '74px' }}
                    disabled={!canEditFields}
                    value={summaryEn}
                    onChange={(e) => setSummaryEn(e.target.value)}
                    maxLength={320}
                  />
                </div>
                <BlockEditor
                  blocks={blocksEn}
                  dir="ltr"
                  disabled={!canEditFields}
                  onChange={setBlocksEn}
                  onRequestMediaPick={(type, cb) => void openMediaPicker(type, cb)}
                />
              </div>
            )}
          </section>

          {/* Metadata Sidebar */}
          <aside className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.95rem' }}>
            <div className="cy-field">
              <label htmlFor="post-content-type" className="cy-label">
                {strings.cms.filterType}
              </label>
              <select
                id="post-content-type"
                className="cy-select"
                disabled={!canEditFields}
                value={contentType}
                onChange={(e) => setContentType(e.target.value as PostContentType)}
              >
                {(['article', 'story', 'security_alert'] as const).map((t) => (
                  <option key={t} value={t}>
                    {strings.cms.contentTypes[t]}
                  </option>
                ))}
              </select>
            </div>

            {contentType === 'security_alert' && (
              <div className="cy-field">
                <label htmlFor="post-severity" className="cy-label">
                  {strings.cms.fields.severity}
                </label>
                <select
                  id="post-severity"
                  className="cy-select"
                  disabled={!canEditFields}
                  value={alertSeverity}
                  onChange={(e) => setAlertSeverity(e.target.value as AlertSeverity)}
                >
                  {(['info', 'warning', 'critical'] as const).map((s) => (
                    <option key={s} value={s}>
                      {strings.cms.severities[s]}
                    </option>
                  ))}
                </select>
              </div>
            )}

            <div className="cy-field">
              <label htmlFor="post-slug" className="cy-label">
                {strings.cms.fields.slug}
              </label>
              <span className="cy-field-hint">{strings.cms.fields.slugHint}</span>
              <input
                id="post-slug"
                dir="ltr"
                className="cy-input cy-mono"
                disabled={!canEditFields}
                pattern="[a-z0-9]+(-[a-z0-9]+)*"
                minLength={3}
                required
                value={slug}
                onChange={(e) => {
                  setSlugTouched(true);
                  setSlug(e.target.value.toLowerCase());
                }}
                placeholder="protect-whatsapp-2fa"
              />
            </div>

            <div className="cy-field">
              <label htmlFor="post-category" className="cy-label">
                {strings.cms.fields.category}
              </label>
              <select
                id="post-category"
                className="cy-select"
                disabled={!canEditFields}
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value)}
              >
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>
                    {locale === 'ar' ? c.nameAr : c.nameEn}
                  </option>
                ))}
              </select>
            </div>

            <div className="cy-field">
              <span className="cy-label">{strings.cms.fields.tags}</span>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.4rem' }}>
                {tags.map((tag) => {
                  const selected = tagIds.includes(tag.id);
                  return (
                    <button
                      key={tag.id}
                      type="button"
                      disabled={!canEditFields}
                      className={`cy-tag-toggle ${selected ? 'selected' : ''}`}
                      aria-pressed={selected}
                      onClick={() =>
                        setTagIds((prev) =>
                          prev.includes(tag.id)
                            ? prev.filter((id) => id !== tag.id)
                            : [...prev, tag.id],
                        )
                      }
                    >
                      {locale === 'ar' ? tag.nameAr : tag.nameEn}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="cy-field">
              <label htmlFor="post-visibility" className="cy-label">
                {strings.cms.fields.visibility}
              </label>
              <select
                id="post-visibility"
                className="cy-select"
                disabled={!canEditFields}
                value={visibility}
                onChange={(e) => setVisibility(e.target.value as PostVisibility)}
              >
                <option value="public">{strings.cms.visibilityPublic}</option>
                <option value="internal">{strings.cms.visibilityInternal}</option>
              </select>
            </div>

            <div className="cy-field">
              <label htmlFor="post-author" className="cy-label">
                {strings.cms.fields.author}
              </label>
              <input
                id="post-author"
                className="cy-input"
                disabled={!canEditFields}
                value={authorDisplayName}
                onChange={(e) => setAuthorDisplayName(e.target.value)}
                maxLength={60}
              />
            </div>

            <label className="cy-checkbox-row">
              <input
                type="checkbox"
                disabled={!canEditFields}
                checked={featured}
                onChange={(e) => setFeatured(e.target.checked)}
              />
              <Sparkles size={14} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
              <span>{strings.cms.fields.featuredToggle}</span>
            </label>

            {/* Verified Cloudinary Cover & Video Selectors */}
            <div className="cy-field">
              <span className="cy-label">{strings.cms.fields.coverMedia}</span>
              {coverUrl && (
                <img
                  src={coverUrl}
                  alt="Cover"
                  style={{ inlineSize: '100%', blockSize: '120px', objectFit: 'cover', borderRadius: '10px' }}
                />
              )}
              <div style={{ display: 'flex', gap: '0.45rem' }}>
                <button
                  type="button"
                  disabled={!canEditFields}
                  className="cy-btn cy-btn-secondary"
                  style={{ flex: 1, minBlockSize: '36px', fontSize: '0.8rem' }}
                  onClick={() =>
                    void openMediaPicker('image', (m) => {
                      setCoverMediaId(m.id);
                      setCoverUrl(m.deliveryUrls?.card800 ?? m.deliveryUrls?.hero1200 ?? null);
                    })
                  }
                >
                  <ImageIcon size={14} aria-hidden="true" />
                  <span>{strings.cms.blocks.selectMedia}</span>
                </button>
                {coverMediaId && canEditFields && (
                  <button
                    type="button"
                    className="cy-btn cy-btn-secondary"
                    style={{ minBlockSize: '36px', fontSize: '0.8rem' }}
                    onClick={() => {
                      setCoverMediaId(null);
                      setCoverUrl(null);
                    }}
                  >
                    {strings.cms.blocks.clearMedia}
                  </button>
                )}
              </div>
            </div>

            <div className="cy-field">
              <span className="cy-label">{strings.mediaLib.galleryHeading}</span>
              {galleryMediaIds.length > 0 && (
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.35rem' }}>
                  {galleryMediaIds.map((gid) => (
                    <span
                      key={gid}
                      className="cy-tag-toggle selected"
                      style={{ cursor: 'default' }}
                    >
                      <span className="cy-mono" style={{ fontSize: '0.72rem' }}>{gid}</span>
                      {canEditFields && (
                        <button
                          type="button"
                          aria-label={`Remove ${gid}`}
                          style={{
                            border: 0,
                            background: 'transparent',
                            color: 'inherit',
                            cursor: 'pointer',
                            padding: 0,
                            fontWeight: 800,
                          }}
                          onClick={() =>
                            setGalleryMediaIds((prev) => prev.filter((id) => id !== gid))
                          }
                        >
                          ×
                        </button>
                      )}
                    </span>
                  ))}
                </div>
              )}
              <button
                type="button"
                disabled={!canEditFields || galleryMediaIds.length >= 10}
                className="cy-btn cy-btn-secondary"
                style={{ minBlockSize: '36px', fontSize: '0.8rem' }}
                onClick={() =>
                  void openMediaPicker('image', (m) => {
                    setGalleryMediaIds((prev) =>
                      prev.includes(m.id) || prev.length >= 10 ? prev : [...prev, m.id],
                    );
                  })
                }
              >
                <ImageIcon size={14} aria-hidden="true" />
                <span>{strings.mediaLib.openGalleryPicker}</span>
              </button>
            </div>

            <div className="cy-field">
              <span className="cy-label">{strings.cms.fields.videoMedia}</span>
              <div style={{ display: 'flex', gap: '0.45rem', alignItems: 'center' }}>
                <button
                  type="button"
                  disabled={!canEditFields}
                  className="cy-btn cy-btn-secondary"
                  style={{ flex: 1, minBlockSize: '36px', fontSize: '0.8rem' }}
                  onClick={() =>
                    void openMediaPicker('video', (m) => {
                      setVideoMediaId(m.id);
                    })
                  }
                >
                  <Video size={14} aria-hidden="true" />
                  <span>{videoMediaId || strings.cms.blocks.selectMedia}</span>
                </button>
                {videoMediaId && canEditFields && (
                  <button
                    type="button"
                    className="cy-btn cy-btn-secondary"
                    style={{ minBlockSize: '36px', fontSize: '0.8rem' }}
                    onClick={() => setVideoMediaId(null)}
                  >
                    {strings.cms.blocks.clearMedia}
                  </button>
                )}
              </div>
            </div>

            <details style={{ borderBlockStart: '1px solid var(--cy-line)', paddingBlockStart: '0.75rem' }}>
              <summary style={{ fontWeight: 700, fontSize: '0.84rem', cursor: 'pointer', color: 'var(--cy-sub)' }}>
                {strings.cms.fields.seoHeading}
              </summary>
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem', marginBlockStart: '0.75rem' }}>
                <input
                  className="cy-input"
                  disabled={!canEditFields}
                  placeholder={strings.cms.fields.metaTitleAr}
                  value={seo.metaTitleAr ?? ''}
                  onChange={(e) => setSeo({ ...seo, metaTitleAr: e.target.value || undefined })}
                />
                <input
                  className="cy-input"
                  disabled={!canEditFields}
                  placeholder={strings.cms.fields.metaTitleEn}
                  value={seo.metaTitleEn ?? ''}
                  onChange={(e) => setSeo({ ...seo, metaTitleEn: e.target.value || undefined })}
                />
                <textarea
                  className="cy-textarea"
                  style={{ minBlockSize: '64px' }}
                  disabled={!canEditFields}
                  placeholder={strings.cms.fields.metaDescAr}
                  value={seo.metaDescAr ?? ''}
                  onChange={(e) => setSeo({ ...seo, metaDescAr: e.target.value || undefined })}
                />
                <textarea
                  className="cy-textarea"
                  style={{ minBlockSize: '64px' }}
                  disabled={!canEditFields}
                  placeholder={strings.cms.fields.metaDescEn}
                  value={seo.metaDescEn ?? ''}
                  onChange={(e) => setSeo({ ...seo, metaDescEn: e.target.value || undefined })}
                />
              </div>
            </details>
          </aside>
        </div>
      )}

      {/* Tab 2: Mobile Preview */}
      {activeTab === 'preview' && (
        <MobilePostPreview
          contentType={contentType}
          alertSeverity={contentType === 'security_alert' ? alertSeverity : null}
          visibility={visibility}
          titleAr={titleAr}
          titleEn={titleEn}
          summaryAr={summaryAr}
          summaryEn={summaryEn}
          blocksAr={blocksAr}
          blocksEn={blocksEn}
          categoryLabelAr={currentCat?.nameAr ?? categoryId}
          categoryLabelEn={currentCat?.nameEn ?? categoryId}
          authorDisplayName={authorDisplayName}
          coverUrl={coverUrl}
        />
      )}

      {/* Tab 3: Versions & Post Audit Trail */}
      {activeTab === 'versions' && (
        <div className="cy-dashboard-grid">
          <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
            <div>
              <h3 className="cy-card-title">{strings.cms.versions.title}</h3>
              <p className="cy-card-sub">{strings.cms.versions.sub}</p>
            </div>
            {versions.length === 0 ? (
              <EmptyState
                icon={History}
                title={strings.cms.versions.title}
                description={strings.cms.versions.empty}
              />
            ) : (
              versions.map((v) => (
                <div key={v.id} className="cy-version-row">
                  <div style={{ minInlineSize: 0 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', flexWrap: 'wrap' }}>
                      <span className="cy-mono" style={{ fontWeight: 800 }}>
                        {strings.cms.versionBadge(v.versionNumber)}
                      </span>
                      <StatusBadge tone={v.status === 'published' ? 'ok' : 'muted'}>
                        {strings.cms.statuses[v.status]}
                      </StatusBadge>
                      <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
                        {v.actorDisplayName}
                      </span>
                    </div>
                    <p style={{ fontSize: '0.84rem', marginBlockStart: '0.25rem' }}>
                      {v.changeSummary}
                    </p>
                    <span style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
                      {formatDateTime(v.createdAt, locale)}
                    </span>
                  </div>
                  {canEditFields && v.versionNumber !== currentVersion && (
                    <button
                      type="button"
                      className="cy-btn cy-btn-secondary"
                      style={{ minBlockSize: '34px', fontSize: '0.8rem', flexShrink: 0 }}
                      onClick={() => setRestoreVersionTarget(v.versionNumber)}
                    >
                      <RotateCcw size={13} aria-hidden="true" />
                      <span>{strings.cms.versions.restore}</span>
                    </button>
                  )}
                </div>
              ))
            )}
          </section>

          <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
            <div>
              <h3 className="cy-card-title">{strings.cms.versions.auditTitle}</h3>
              <p className="cy-card-sub">/admin_activity_logs</p>
            </div>
            {auditLogs.length === 0 ? (
              <EmptyState
                icon={Clock}
                title={strings.cms.versions.auditTitle}
                description={strings.cms.versions.auditEmpty}
              />
            ) : (
              auditLogs.map((log) => (
                <div key={log.id} className="cy-version-row">
                  <div>
                    <div style={{ display: 'flex', gap: '0.45rem', alignItems: 'center' }}>
                      <span className="cy-mono" style={{ fontSize: '0.78rem', fontWeight: 700 }}>
                        {log.action}
                      </span>
                      <StatusBadge tone="muted">{log.actorRole}</StatusBadge>
                    </div>
                    <p style={{ fontSize: '0.84rem', marginBlockStart: '0.2rem' }}>{log.summary}</p>
                    <span style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
                      {formatDateTime(log.createdAt, locale)}
                    </span>
                  </div>
                </div>
              ))
            )}
          </section>
        </div>
      )}

      {/* Dialogs */}
      <ConfirmDialog
        open={publishConfirmOpen}
        title={strings.cms.publishConfirmTitle}
        description={strings.cms.publishConfirmDesc}
        confirmLabel={strings.cms.publishNow}
        cancelLabel={strings.cancel}
        onCancel={() => setPublishConfirmOpen(false)}
        onConfirm={() => {
          setPublishConfirmOpen(false);
          void handleTransition('published');
        }}
      />

      <ConfirmDialog
        open={deleteConfirmOpen}
        title={strings.cms.deleteConfirmTitle}
        description={strings.cms.deleteConfirmDesc}
        confirmLabel={strings.cms.deletePost}
        cancelLabel={strings.cancel}
        destructive
        onCancel={() => setDeleteConfirmOpen(false)}
        onConfirm={() => {
          setDeleteConfirmOpen(false);
          void handleDelete();
        }}
      />

      <ConfirmDialog
        open={restoreVersionTarget !== null}
        title={strings.cms.versions.restoreConfirmTitle(restoreVersionTarget ?? 1)}
        description={strings.cms.versions.restoreConfirmDesc}
        confirmLabel={strings.cms.versions.restore}
        cancelLabel={strings.cancel}
        onCancel={() => setRestoreVersionTarget(null)}
        onConfirm={() => {
          const target = restoreVersionTarget;
          setRestoreVersionTarget(null);
          if (target !== null) void handleRestoreVersion(target);
        }}
      />

      {/* Schedule Publish Modal */}
      <dialog
        ref={scheduleDialogRef}
        className="cy-dialog"
        aria-labelledby={scheduleTitleId}
        onClose={() => setScheduleOpen(false)}
      >
        <h2 id={scheduleTitleId} style={{ fontSize: '1.1rem', fontWeight: 800, marginBlockEnd: '0.4rem' }}>
          {strings.cms.scheduleModalTitle}
        </h2>
        <p style={{ color: 'var(--cy-sub)', fontSize: '0.86rem', marginBlockEnd: '1rem' }}>
          {strings.cms.scheduleModalDesc}
        </p>
        <div className="cy-field">
          <label htmlFor="schedule-dt" className="cy-label">
            {strings.cms.scheduleDateLabel}
          </label>
          <input
            id="schedule-dt"
            type="datetime-local"
            dir="ltr"
            className="cy-input"
            value={scheduleValue}
            onChange={(e) => {
              setScheduleError(null);
              setScheduleValue(e.target.value);
            }}
          />
          {scheduleError && <span className="cy-field-error">{scheduleError}</span>}
        </div>
        <div className="cy-dialog-actions">
          <button
            type="button"
            autoFocus
            className="cy-btn cy-btn-secondary"
            onClick={() => scheduleDialogRef.current?.close('cancel')}
          >
            {strings.cancel}
          </button>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            onClick={() => {
              const ms = Date.parse(scheduleValue);
              if (Number.isNaN(ms) || ms <= Date.now()) {
                setScheduleError(strings.cms.schedulePastError);
                return;
              }
              scheduleDialogRef.current?.close('confirm');
              void handleTransition('scheduled', {
                scheduledAtIso: new Date(ms).toISOString(),
              });
            }}
          >
            {strings.cms.scheduleConfirm}
          </button>
        </div>
      </dialog>

      {/* Return to Draft with Review Note Modal */}
      <dialog
        ref={reviewDialogRef}
        className="cy-dialog"
        aria-labelledby={reviewTitleId}
        onClose={() => setReviewNoteOpen(false)}
      >
        <h2 id={reviewTitleId} style={{ fontSize: '1.1rem', fontWeight: 800, marginBlockEnd: '0.5rem' }}>
          {strings.cms.returnToDraft}
        </h2>
        <div className="cy-field">
          <label htmlFor="review-note-input" className="cy-label">
            {strings.cms.reviewNoteLabel}
          </label>
          <textarea
            id="review-note-input"
            className="cy-textarea"
            value={reviewNoteInput}
            onChange={(e) => setReviewNoteInput(e.target.value)}
            placeholder={strings.cms.reviewNotePlaceholder}
            maxLength={400}
          />
        </div>
        <div className="cy-dialog-actions">
          <button
            type="button"
            autoFocus
            className="cy-btn cy-btn-secondary"
            onClick={() => reviewDialogRef.current?.close('cancel')}
          >
            {strings.cancel}
          </button>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            onClick={() => {
              reviewDialogRef.current?.close('confirm');
              void handleTransition('draft', {
                ...(reviewNoteInput.trim() ? { reviewNote: reviewNoteInput.trim() } : {}),
              });
            }}
          >
            {strings.confirm}
          </button>
        </div>
      </dialog>

      <VerifiedMediaPickerDialog
        open={pickerOpen}
        resourceType={pickerType}
        items={pickerItems}
        loading={pickerLoading}
        onSelect={(m) => {
          pickerCallbackRef.current?.(m);
          pickerCallbackRef.current = null;
        }}
        onClose={() => setPickerOpen(false)}
      />
    </div>
  );
}
