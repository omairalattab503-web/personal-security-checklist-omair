import { Pencil, Plus, Search, Tag, Trash2 } from 'lucide-react';
import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type { TagItem } from '../../services/portalBackend';

export function TagsPage() {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [tags, setTags] = useState<TagItem[]>([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | undefined>(undefined);
  const [slug, setSlug] = useState('');
  const [nameAr, setNameAr] = useState('');
  const [nameEn, setNameEn] = useState('');
  const [active, setActive] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<TagItem | null>(null);

  const dialogRef = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  useEffect(() => {
    const d = dialogRef.current;
    if (!d) return;
    if (modalOpen && !d.open) {
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
    } else if (!modalOpen && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [modalOpen]);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setTags(await backend.listTags());
    } catch {
      setError(strings.cms.toasts.genericError);
    } finally {
      setLoading(false);
    }
  }, [backend, strings.cms.toasts.genericError]);

  useEffect(() => {
    void load();
  }, [load]);

  function openNew() {
    setEditingId(undefined);
    setSlug('');
    setNameAr('');
    setNameEn('');
    setActive(true);
    setModalOpen(true);
  }

  function openEdit(t: TagItem) {
    setEditingId(t.id);
    setSlug(t.slug);
    setNameAr(t.nameAr);
    setNameEn(t.nameEn);
    setActive(t.active);
    setModalOpen(true);
  }

  async function handleSave() {
    setSubmitting(true);
    setError(null);
    try {
      await backend.upsertTag({
        ...(editingId ? { tagId: editingId } : {}),
        slug: slug.trim().toLowerCase(),
        nameAr: nameAr.trim(),
        nameEn: nameEn.trim(),
        active,
      });
      pushToast(strings.cms.toasts.tagSaved, 'ok');
      setModalOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(t: TagItem) {
    setError(null);
    try {
      await backend.deleteTag(t.id);
      pushToast(strings.cms.toasts.tagDeleted, 'ok');
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  const term = search.trim().toLowerCase();
  const filtered = term
    ? tags.filter((t) =>
        `${t.nameAr} ${t.nameEn} ${t.slug}`.toLowerCase().includes(term),
      )
    : tags;

  const columns: TableColumn<TagItem>[] = [
    {
      key: 'name',
      header: locale === 'ar' ? strings.cms.categoriesPage.nameAr : strings.cms.categoriesPage.nameEn,
      isRowHeader: true,
      render: (t) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.15rem' }}>
          <strong>{locale === 'ar' ? t.nameAr : t.nameEn}</strong>
          <span className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
            {t.slug}
          </span>
        </div>
      ),
    },
    {
      key: 'pair',
      header: locale === 'ar' ? strings.cms.categoriesPage.nameEn : strings.cms.categoriesPage.nameAr,
      render: (t) => (
        <span style={{ color: 'var(--cy-sub)', fontSize: '0.86rem' }}>
          {locale === 'ar' ? t.nameEn : t.nameAr}
        </span>
      ),
    },
    {
      key: 'posts',
      header: strings.cms.tagsPage.postsCount,
      render: (t) => <StatusBadge tone={t.postCount > 0 ? 'info' : 'muted'}>{t.postCount}</StatusBadge>,
    },
    {
      key: 'status',
      header: strings.cms.filterStatus,
      render: (t) => (
        <StatusBadge tone={t.active ? 'ok' : 'muted'}>
          {t.active ? strings.cms.tagsPage.active : strings.cms.tagsPage.inactive}
        </StatusBadge>
      ),
    },
    {
      key: 'actions',
      header: strings.cms.postCols.actions,
      render: (t) => (
        <div style={{ display: 'flex', gap: '0.4rem' }}>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
            onClick={() => openEdit(t)}
          >
            <Pencil size={13} aria-hidden="true" />
            <span>{strings.cms.edit}</span>
          </button>
          {isAdmin && (
            <button
              type="button"
              className="cy-btn cy-btn-danger"
              style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
              onClick={() => setDeleteTarget(t)}
            >
              <Trash2 size={13} aria-hidden="true" />
              <span>{strings.cms.tagsPage.deleteTag}</span>
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
      <div className="cy-toolbar">
        <div className="cy-filters-row">
          <div>
            <h2 className="cy-card-title">{strings.cms.tagsPage.title}</h2>
            <p className="cy-card-sub">{strings.cms.tagsPage.sub}</p>
          </div>
          <div className="cy-input-wrap" style={{ flex: '1 1 200px', maxInlineSize: '280px', marginInlineStart: 'auto' }}>
            <input
              type="search"
              className="cy-input"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={strings.cms.tagsPage.searchTags}
              aria-label={strings.cms.tagsPage.searchTags}
              style={{ paddingInlineStart: '2.3rem' }}
            />
            <Search
              size={16}
              aria-hidden="true"
              style={{
                position: 'absolute',
                insetInlineStart: '0.75rem',
                color: 'var(--cy-sub)',
                pointerEvents: 'none',
              }}
            />
          </div>
        </div>
        <button type="button" className="cy-btn cy-btn-primary" onClick={openNew}>
          <Plus size={16} aria-hidden="true" />
          <span>{strings.cms.tagsPage.newTag}</span>
        </button>
      </div>

      {error && <ErrorBanner message={error} />}

      {loading ? (
        <SkeletonTable rows={4} />
      ) : filtered.length === 0 ? (
        <EmptyState
          icon={Tag}
          title={strings.cms.tagsPage.title}
          description={strings.cms.tagsPage.empty}
        />
      ) : (
        <DataTable
          caption={strings.cms.tagsPage.title}
          columns={columns}
          rows={filtered}
          rowKey={(t) => t.id}
        />
      )}

      <dialog
        ref={dialogRef}
        className="cy-dialog"
        aria-labelledby={titleId}
        onClose={() => setModalOpen(false)}
      >
        <h2 id={titleId} style={{ fontSize: '1.1rem', fontWeight: 800, marginBlockEnd: '1rem' }}>
          {editingId ? strings.cms.tagsPage.editTag : strings.cms.tagsPage.newTag}
        </h2>
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <div className="cy-field">
            <label htmlFor="tag-name-ar" className="cy-label">
              {strings.cms.categoriesPage.nameAr}
            </label>
            <input
              id="tag-name-ar"
              className="cy-input"
              value={nameAr}
              onChange={(e) => setNameAr(e.target.value)}
              required
            />
          </div>
          <div className="cy-field">
            <label htmlFor="tag-name-en" className="cy-label">
              {strings.cms.categoriesPage.nameEn}
            </label>
            <input
              id="tag-name-en"
              dir="ltr"
              className="cy-input"
              value={nameEn}
              onChange={(e) => setNameEn(e.target.value)}
              required
            />
          </div>
          <div className="cy-field">
            <label htmlFor="tag-slug" className="cy-label">
              {strings.cms.fields.slug}
            </label>
            <input
              id="tag-slug"
              dir="ltr"
              className="cy-input cy-mono"
              pattern="[a-z0-9]+(-[a-z0-9]+)*"
              value={slug}
              onChange={(e) => setSlug(e.target.value.toLowerCase())}
              required
            />
          </div>
          <label className="cy-checkbox-row">
            <input
              type="checkbox"
              checked={active}
              onChange={(e) => setActive(e.target.checked)}
            />
            <span>{strings.cms.tagsPage.active}</span>
          </label>
        </div>

        <div className="cy-dialog-actions">
          <button
            type="button"
            autoFocus
            className="cy-btn cy-btn-secondary"
            onClick={() => dialogRef.current?.close('cancel')}
          >
            {strings.cancel}
          </button>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            disabled={submitting || !nameAr.trim() || !nameEn.trim() || slug.trim().length < 3}
            onClick={() => void handleSave()}
          >
            {strings.cms.tagsPage.save}
          </button>
        </div>
      </dialog>

      <ConfirmDialog
        open={deleteTarget !== null}
        title={strings.cms.tagsPage.deleteConfirmTitle}
        description={strings.cms.tagsPage.deleteConfirmDesc}
        confirmLabel={strings.cms.tagsPage.deleteTag}
        cancelLabel={strings.cancel}
        destructive
        onCancel={() => setDeleteTarget(null)}
        onConfirm={() => {
          const t = deleteTarget;
          setDeleteTarget(null);
          if (t) void handleDelete(t);
        }}
      />
    </section>
  );
}
