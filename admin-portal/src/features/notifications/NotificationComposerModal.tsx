import { Save, Send, X } from 'lucide-react';
import { useEffect, useId, useMemo, useRef, useState } from 'react';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { ErrorBanner } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type {
  NotificationAudience,
  NotificationItem,
  NotificationTopic,
  NotificationType,
  PostListItem,
} from '../../services/portalBackend';
import { MobileNotificationPreview } from './MobileNotificationPreview';

function computeTopics(
  type: NotificationType,
  audience: NotificationAudience,
): NotificationTopic[] {
  const pair: [NotificationTopic, NotificationTopic] =
    type === 'security_alert'
      ? ['security_alerts_ar', 'security_alerts_en']
      : type === 'announcement'
        ? ['announcements_ar', 'announcements_en']
        : ['posts_ar', 'posts_en'];
  if (audience === 'ar') return [pair[0]];
  if (audience === 'en') return [pair[1]];
  return pair;
}

function computeRoute(type: NotificationType, targetPostId: string | null): string {
  if (!targetPostId) return 'cyberelle://inbox';
  if (type === 'security_alert') return `cyberelle://alerts/${targetPostId}`;
  if (type === 'announcement') return `cyberelle://announcements/${targetPostId}`;
  return `cyberelle://posts/${targetPostId}`;
}

function createIdempotencyKey(): string {
  if (typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function') {
    return `notif-${crypto.randomUUID()}`;
  }
  return `notif-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
}

interface NotificationComposerModalProps {
  open: boolean;
  editingDraft: NotificationItem | null;
  initialPostId: string | null;
  publishedPosts: PostListItem[];
  onClose: () => void;
  onSaveDraft: (payload: {
    notificationId?: string;
    type: NotificationType;
    audience: NotificationAudience;
    titleAr: string;
    titleEn: string;
    bodyAr: string;
    bodyEn: string;
    targetPostId: string | null;
  }) => Promise<void>;
  onDispatch: (payload: {
    notificationId?: string;
    type: NotificationType;
    audience: NotificationAudience;
    titleAr: string;
    titleEn: string;
    bodyAr: string;
    bodyEn: string;
    targetPostId: string | null;
    idempotencyKey: string;
  }) => Promise<void>;
}

export function NotificationComposerModal({
  open,
  editingDraft,
  initialPostId,
  publishedPosts,
  onClose,
  onSaveDraft,
  onDispatch,
}: NotificationComposerModalProps) {
  const { strings, locale } = useI18n();
  const dialogRef = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  const [type, setType] = useState<NotificationType>('new_post');
  const [audience, setAudience] = useState<NotificationAudience>('both');
  const [titleAr, setTitleAr] = useState('');
  const [titleEn, setTitleEn] = useState('');
  const [bodyAr, setBodyAr] = useState('');
  const [bodyEn, setBodyEn] = useState('');
  const [targetPostId, setTargetPostId] = useState<string>('');
  const [previewLang, setPreviewLang] = useState<'ar' | 'en'>(locale);
  const [idemKey, setIdemKey] = useState(createIdempotencyKey);
  const [submitting, setSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);

  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog) return;
    if (open && !dialog.open) {
      if (typeof dialog.showModal === 'function') dialog.showModal();
      else dialog.setAttribute('open', '');
    } else if (!open && dialog.open) {
      if (typeof dialog.close === 'function') dialog.close('');
      else dialog.removeAttribute('open');
    }
  }, [open]);

  useEffect(() => {
    if (!open) return;
    setFormError(null);
    setConfirmOpen(false);
    setPreviewLang(locale);
    setIdemKey(createIdempotencyKey());
    if (editingDraft) {
      setType(editingDraft.type);
      setAudience(editingDraft.audience);
      setTitleAr(editingDraft.titleAr);
      setTitleEn(editingDraft.titleEn);
      setBodyAr(editingDraft.bodyAr);
      setBodyEn(editingDraft.bodyEn);
      setTargetPostId(editingDraft.targetPostId ?? '');
      return;
    }
    const linked = initialPostId
      ? publishedPosts.find((p) => p.id === initialPostId)
      : undefined;
    if (linked) {
      setType(linked.contentType === 'security_alert' ? 'security_alert' : 'new_post');
      setAudience('both');
      setTitleAr(linked.titleAr.slice(0, 100));
      setTitleEn(linked.titleEn.slice(0, 100));
      setBodyAr(linked.summaryAr.slice(0, 240));
      setBodyEn(linked.summaryEn.slice(0, 240));
      setTargetPostId(linked.id);
    } else {
      setType('new_post');
      setAudience('both');
      setTitleAr('');
      setTitleEn('');
      setBodyAr('');
      setBodyEn('');
      setTargetPostId('');
    }
  }, [open, editingDraft, initialPostId, publishedPosts, locale]);

  const topics = useMemo(() => computeTopics(type, audience), [type, audience]);
  const route = useMemo(
    () => computeRoute(type, targetPostId || null),
    [type, targetPostId],
  );

  function validate(): boolean {
    if (
      titleAr.trim().length < 2 ||
      titleEn.trim().length < 2 ||
      bodyAr.trim().length < 2 ||
      bodyEn.trim().length < 2
    ) {
      setFormError(strings.governance.notifications.validationError);
      return false;
    }
    setFormError(null);
    return true;
  }

  async function handleDraft() {
    if (!validate()) return;
    setSubmitting(true);
    try {
      await onSaveDraft({
        ...(editingDraft ? { notificationId: editingDraft.id } : {}),
        type,
        audience,
        titleAr: titleAr.trim(),
        titleEn: titleEn.trim(),
        bodyAr: bodyAr.trim(),
        bodyEn: bodyEn.trim(),
        targetPostId: targetPostId || null,
      });
      onClose();
    } catch (err) {
      setFormError(err instanceof Error ? err.message : strings.governance.notifications.loadError);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleConfirmedSend() {
    setConfirmOpen(false);
    setSubmitting(true);
    try {
      await onDispatch({
        ...(editingDraft ? { notificationId: editingDraft.id } : {}),
        type,
        audience,
        titleAr: titleAr.trim(),
        titleEn: titleEn.trim(),
        bodyAr: bodyAr.trim(),
        bodyEn: bodyEn.trim(),
        targetPostId: targetPostId || null,
        idempotencyKey: idemKey,
      });
      onClose();
    } catch (err) {
      setFormError(err instanceof Error ? err.message : strings.governance.notifications.loadError);
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <>
      <dialog
        ref={dialogRef}
        className="cy-dialog cy-dialog-xl"
        aria-labelledby={titleId}
        onCancel={(e) => {
          e.preventDefault();
          onClose();
        }}
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: '0.75rem',
            marginBlockEnd: '1rem',
          }}
        >
          <h2 id={titleId} style={{ fontSize: '1.15rem', fontWeight: 800 }}>
            {editingDraft
              ? strings.governance.notifications.composerEditTitle
              : strings.governance.notifications.composerTitle}
          </h2>
          <button
            type="button"
            className="cy-icon-btn"
            aria-label={strings.close}
            onClick={onClose}
          >
            <X size={16} aria-hidden="true" />
          </button>
        </div>

        {formError && (
          <div style={{ marginBlockEnd: '0.9rem' }}>
            <ErrorBanner message={formError} />
          </div>
        )}

        <div className="cy-composer-grid">
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
            <div
              style={{
                display: 'grid',
                gridTemplateColumns: 'repeat(auto-fit, minmax(170px, 1fr))',
                gap: '0.75rem',
              }}
            >
              <div className="cy-field">
                <label htmlFor="notif-type" className="cy-label">
                  {strings.governance.notifications.categoryLabel}
                </label>
                <select
                  id="notif-type"
                  className="cy-select"
                  value={type}
                  onChange={(e) => setType(e.target.value as NotificationType)}
                >
                  {(
                    [
                      'new_post',
                      'security_alert',
                      'featured_content',
                      'educational_update',
                      'announcement',
                    ] as const
                  ).map((t) => (
                    <option key={t} value={t}>
                      {strings.governance.notifications.types[t]}
                    </option>
                  ))}
                </select>
              </div>

              <div className="cy-field">
                <label htmlFor="notif-audience" className="cy-label">
                  {strings.governance.notifications.audienceLabel}
                </label>
                <select
                  id="notif-audience"
                  className="cy-select"
                  value={audience}
                  onChange={(e) => setAudience(e.target.value as NotificationAudience)}
                >
                  {(['both', 'ar', 'en'] as const).map((aud) => (
                    <option key={aud} value={aud}>
                      {strings.governance.notifications.audiences[aud]}
                    </option>
                  ))}
                </select>
              </div>
            </div>

            <div className="cy-field">
              <label htmlFor="notif-post" className="cy-label">
                {strings.governance.notifications.linkedPostLabel}
              </label>
              <select
                id="notif-post"
                className="cy-select"
                value={targetPostId}
                onChange={(e) => setTargetPostId(e.target.value)}
              >
                <option value="">{strings.governance.notifications.noLinkedPost}</option>
                {publishedPosts.map((p) => (
                  <option key={p.id} value={p.id}>
                    {locale === 'ar' ? p.titleAr || p.titleEn : p.titleEn || p.titleAr}
                  </option>
                ))}
              </select>
            </div>

            <div className="cy-field" dir="rtl">
              <label htmlFor="notif-title-ar" className="cy-label">
                {strings.governance.notifications.titleArLabel}
              </label>
              <input
                id="notif-title-ar"
                className="cy-input"
                maxLength={100}
                value={titleAr}
                onChange={(e) => setTitleAr(e.target.value)}
              />
            </div>

            <div className="cy-field" dir="rtl">
              <label htmlFor="notif-body-ar" className="cy-label">
                {strings.governance.notifications.bodyArLabel}
              </label>
              <textarea
                id="notif-body-ar"
                className="cy-textarea"
                style={{ minBlockSize: '72px' }}
                maxLength={240}
                value={bodyAr}
                onChange={(e) => setBodyAr(e.target.value)}
              />
            </div>

            <div className="cy-field" dir="ltr">
              <label htmlFor="notif-title-en" className="cy-label">
                {strings.governance.notifications.titleEnLabel}
              </label>
              <input
                id="notif-title-en"
                className="cy-input"
                maxLength={100}
                value={titleEn}
                onChange={(e) => setTitleEn(e.target.value)}
              />
            </div>

            <div className="cy-field" dir="ltr">
              <label htmlFor="notif-body-en" className="cy-label">
                {strings.governance.notifications.bodyEnLabel}
              </label>
              <textarea
                id="notif-body-en"
                className="cy-textarea"
                style={{ minBlockSize: '72px' }}
                maxLength={240}
                value={bodyEn}
                onChange={(e) => setBodyEn(e.target.value)}
              />
            </div>
          </div>

          <MobileNotificationPreview
            lang={previewLang}
            onLangChange={setPreviewLang}
            type={type}
            audience={audience}
            titleAr={titleAr}
            titleEn={titleEn}
            bodyAr={bodyAr}
            bodyEn={bodyEn}
            route={route}
            topics={topics}
          />
        </div>

        <div className="cy-dialog-actions" style={{ marginBlockStart: '1.15rem' }}>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            disabled={submitting}
            onClick={onClose}
          >
            {strings.cancel}
          </button>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            disabled={submitting}
            onClick={() => void handleDraft()}
          >
            <Save size={15} aria-hidden="true" />
            <span>{strings.governance.notifications.saveDraftBtn}</span>
          </button>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            disabled={submitting}
            onClick={() => {
              if (validate()) setConfirmOpen(true);
            }}
          >
            <Send size={15} aria-hidden="true" />
            <span>{strings.governance.notifications.dispatchBtn}</span>
          </button>
        </div>
      </dialog>

      <ConfirmDialog
        open={confirmOpen}
        title={strings.governance.notifications.confirmSendTitle}
        description={strings.governance.notifications.confirmSendDesc(topics.join(', '))}
        confirmLabel={strings.governance.notifications.confirmSendBtn}
        cancelLabel={strings.cancel}
        onConfirm={() => void handleConfirmedSend()}
        onCancel={() => setConfirmOpen(false)}
      />
    </>
  );
}
