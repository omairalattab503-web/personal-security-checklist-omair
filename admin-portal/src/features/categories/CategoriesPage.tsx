import { FolderKanban, Pencil, Plus, Power, Shield, Sparkles } from 'lucide-react';
import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type { CategoryItem } from '../../services/portalBackend';

const ICON_OPTIONS = [
  'shield',
  'lightbulb',
  'lock',
  'share',
  'warning',
  'phishing',
  'verified_user',
  'auto_awesome',
  'auto_stories',
  'notifications_active',
];

const ACCENT_OPTIONS = [
  'gold',
  'info',
  'essential',
  'optional',
  'advanced',
  'accentSecondary',
];

export function CategoriesPage() {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [categories, setCategories] = useState<CategoryItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | undefined>(undefined);
  const [slug, setSlug] = useState('');
  const [nameAr, setNameAr] = useState('');
  const [nameEn, setNameEn] = useState('');
  const [descAr, setDescAr] = useState('');
  const [descEn, setDescEn] = useState('');
  const [iconKey, setIconKey] = useState('shield');
  const [accentColorKey, setAccentColorKey] = useState('info');
  const [sortOrder, setSortOrder] = useState(10);
  const [active, setActive] = useState(true);
  const [submitting, setSubmitting] = useState(false);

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
      setCategories(await backend.listCategories());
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
    setDescAr('');
    setDescEn('');
    setIconKey('shield');
    setAccentColorKey('info');
    setSortOrder((categories.length + 1) * 10);
    setActive(true);
    setModalOpen(true);
  }

  function openEdit(c: CategoryItem) {
    setEditingId(c.id);
    setSlug(c.slug);
    setNameAr(c.nameAr);
    setNameEn(c.nameEn);
    setDescAr(c.descriptionAr);
    setDescEn(c.descriptionEn);
    setIconKey(c.iconKey);
    setAccentColorKey(c.accentColorKey);
    setSortOrder(c.sortOrder);
    setActive(c.active);
    setModalOpen(true);
  }

  async function handleSave() {
    setSubmitting(true);
    setError(null);
    try {
      await backend.upsertCategory({
        ...(editingId ? { categoryId: editingId } : {}),
        slug: slug.trim().toLowerCase(),
        nameAr: nameAr.trim(),
        nameEn: nameEn.trim(),
        descriptionAr: descAr.trim(),
        descriptionEn: descEn.trim(),
        iconKey,
        accentColorKey,
        sortOrder: Number(sortOrder) || 100,
        active,
      });
      pushToast(strings.cms.toasts.categorySaved, 'ok');
      setModalOpen(false);
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleSeed() {
    setError(null);
    try {
      const res = await backend.seedInitialCategories();
      pushToast(strings.cms.categoriesPage.seededToast(res.createdCategories), 'ok');
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleToggle(c: CategoryItem) {
    try {
      await backend.toggleCategoryActive(c.id, !c.active);
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  const columns: TableColumn<CategoryItem>[] = [
    {
      key: 'name',
      header: locale === 'ar' ? strings.cms.categoriesPage.nameAr : strings.cms.categoriesPage.nameEn,
      isRowHeader: true,
      render: (c) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.15rem' }}>
          <strong>{locale === 'ar' ? c.nameAr : c.nameEn}</strong>
          <span className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
            {c.slug}
          </span>
        </div>
      ),
    },
    {
      key: 'pair',
      header: locale === 'ar' ? strings.cms.categoriesPage.nameEn : strings.cms.categoriesPage.nameAr,
      render: (c) => (
        <span style={{ color: 'var(--cy-sub)', fontSize: '0.86rem' }}>
          {locale === 'ar' ? c.nameEn : c.nameAr}
        </span>
      ),
    },
    {
      key: 'order',
      header: strings.cms.categoriesPage.sortOrder,
      render: (c) => <span className="cy-mono">{c.sortOrder}</span>,
    },
    {
      key: 'posts',
      header: strings.cms.categoriesPage.postsCount,
      render: (c) => <StatusBadge tone="info">{c.postCount}</StatusBadge>,
    },
    {
      key: 'active',
      header: strings.cms.filterStatus,
      render: (c) => (
        <StatusBadge tone={c.active ? 'ok' : 'muted'}>
          {c.active
            ? strings.cms.categoriesPage.active
            : strings.cms.categoriesPage.inactive}
        </StatusBadge>
      ),
    },
    ...(isAdmin
      ? [
          {
            key: 'actions',
            header: strings.cms.postCols.actions,
            render: (c: CategoryItem) => (
              <div style={{ display: 'flex', gap: '0.4rem' }}>
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
                  onClick={() => openEdit(c)}
                >
                  <Pencil size={13} aria-hidden="true" />
                  <span>{strings.cms.edit}</span>
                </button>
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
                  onClick={() => void handleToggle(c)}
                  aria-label={c.active ? strings.cms.categoriesPage.inactive : strings.cms.categoriesPage.active}
                >
                  <Power size={13} aria-hidden="true" />
                </button>
              </div>
            ),
          },
        ]
      : []),
  ];

  return (
    <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
      <div className="cy-toolbar">
        <div>
          <h2 className="cy-card-title">{strings.cms.categoriesPage.title}</h2>
          <p className="cy-card-sub">{strings.cms.categoriesPage.sub}</p>
        </div>
        {isAdmin && (
          <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={() => void handleSeed()}
            >
              <Sparkles size={15} aria-hidden="true" />
              <span>{strings.cms.categoriesPage.seedDefaults}</span>
            </button>
            <button
              type="button"
              className="cy-btn cy-btn-primary"
              onClick={openNew}
            >
              <Plus size={16} aria-hidden="true" />
              <span>{strings.cms.categoriesPage.newCategory}</span>
            </button>
          </div>
        )}
      </div>

      {!isAdmin && (
        <div className="cy-banner cy-banner-info">
          <Shield size={16} aria-hidden="true" />
          <span>{strings.cms.categoriesPage.editorReadOnly}</span>
        </div>
      )}

      {error && <ErrorBanner message={error} />}

      {loading ? (
        <SkeletonTable rows={5} />
      ) : categories.length === 0 ? (
        <EmptyState
          icon={FolderKanban}
          title={strings.cms.categoriesPage.title}
          description={strings.cms.categoriesPage.empty}
        />
      ) : (
        <DataTable
          caption={strings.cms.categoriesPage.title}
          columns={columns}
          rows={categories}
          rowKey={(c) => c.id}
        />
      )}

      <dialog
        ref={dialogRef}
        className="cy-dialog cy-dialog-lg"
        aria-labelledby={titleId}
        onClose={() => setModalOpen(false)}
      >
        <h2 id={titleId} style={{ fontSize: '1.1rem', fontWeight: 800, marginBlockEnd: '1rem' }}>
          {editingId
            ? strings.cms.categoriesPage.editCategory
            : strings.cms.categoriesPage.newCategory}
        </h2>
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <div className="cy-form-grid-2">
            <div className="cy-field">
              <label htmlFor="cat-name-ar" className="cy-label">
                {strings.cms.categoriesPage.nameAr}
              </label>
              <input
                id="cat-name-ar"
                className="cy-input"
                value={nameAr}
                onChange={(e) => setNameAr(e.target.value)}
                required
              />
            </div>
            <div className="cy-field">
              <label htmlFor="cat-name-en" className="cy-label">
                {strings.cms.categoriesPage.nameEn}
              </label>
              <input
                id="cat-name-en"
                dir="ltr"
                className="cy-input"
                value={nameEn}
                onChange={(e) => setNameEn(e.target.value)}
                required
              />
            </div>
          </div>

          <div className="cy-form-grid-2">
            <div className="cy-field">
              <label htmlFor="cat-slug" className="cy-label">
                {strings.cms.fields.slug}
              </label>
              <input
                id="cat-slug"
                dir="ltr"
                className="cy-input cy-mono"
                pattern="[a-z0-9]+(-[a-z0-9]+)*"
                value={slug}
                onChange={(e) => setSlug(e.target.value.toLowerCase())}
                required
              />
            </div>
            <div className="cy-field">
              <label htmlFor="cat-order" className="cy-label">
                {strings.cms.categoriesPage.sortOrder}
              </label>
              <input
                id="cat-order"
                type="number"
                min={0}
                max={1000}
                className="cy-input cy-mono"
                value={sortOrder}
                onChange={(e) => setSortOrder(Number(e.target.value))}
              />
            </div>
          </div>

          <div className="cy-form-grid-2">
            <div className="cy-field">
              <label htmlFor="cat-icon" className="cy-label">
                {strings.cms.categoriesPage.iconKey}
              </label>
              <select
                id="cat-icon"
                className="cy-select"
                value={iconKey}
                onChange={(e) => setIconKey(e.target.value)}
              >
                {ICON_OPTIONS.map((i) => (
                  <option key={i} value={i}>
                    {i}
                  </option>
                ))}
              </select>
            </div>
            <div className="cy-field">
              <label htmlFor="cat-accent" className="cy-label">
                {strings.cms.categoriesPage.accentKey}
              </label>
              <select
                id="cat-accent"
                className="cy-select"
                value={accentColorKey}
                onChange={(e) => setAccentColorKey(e.target.value)}
              >
                {ACCENT_OPTIONS.map((a) => (
                  <option key={a} value={a}>
                    {a}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="cy-field">
            <label htmlFor="cat-desc-ar" className="cy-label">
              {strings.cms.categoriesPage.descAr}
            </label>
            <textarea
              id="cat-desc-ar"
              className="cy-textarea"
              style={{ minBlockSize: '64px' }}
              value={descAr}
              onChange={(e) => setDescAr(e.target.value)}
            />
          </div>
          <div className="cy-field">
            <label htmlFor="cat-desc-en" className="cy-label">
              {strings.cms.categoriesPage.descEn}
            </label>
            <textarea
              id="cat-desc-en"
              dir="ltr"
              className="cy-textarea"
              style={{ minBlockSize: '64px' }}
              value={descEn}
              onChange={(e) => setDescEn(e.target.value)}
            />
          </div>

          <label className="cy-checkbox-row">
            <input
              type="checkbox"
              checked={active}
              onChange={(e) => setActive(e.target.checked)}
            />
            <span>{strings.cms.categoriesPage.active}</span>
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
            {strings.cms.categoriesPage.save}
          </button>
        </div>
      </dialog>
    </section>
  );
}
