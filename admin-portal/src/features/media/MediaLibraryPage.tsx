import {
  AlertTriangle,
  Eye,
  Film,
  Grid2x2,
  Image as ImageIcon,
  List,
  Lock,
  RefreshCw,
  Search,
  Trash2,
  UploadCloud,
} from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonCard,
  StatusBadge,
} from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type {
  BulkDeleteMediaResponse,
  MediaAssetItem,
  MediaLibrarySummaryCounts,
  MediaSortBy,
  MediaStatus,
  MediaVisibility,
} from '../../services/portalBackend';
import { CloudinaryUsageCard } from './CloudinaryUsageCard';
import { MediaDetailDrawer } from './MediaDetailDrawer';
import { MediaPreviewModal } from './MediaPreviewModal';
import { MediaUploadModal } from './MediaUploadModal';

function formatBytes(bytes: number): string {
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  if (bytes >= 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${bytes} B`;
}

function formatDuration(sec: number | null): string {
  if (!sec || sec <= 0) return '';
  const m = Math.floor(sec / 60);
  const s = Math.round(sec % 60);
  return `${m}:${String(s).padStart(2, '0')}`;
}

export function MediaLibraryPage() {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [items, setItems] = useState<MediaAssetItem[]>([]);
  const [counts, setCounts] = useState<MediaLibrarySummaryCounts>({
    totalReady: 0,
    imagesReady: 0,
    videosReady: 0,
    privateReady: 0,
    cleanupPending: 0,
  });
  const [hasMore, setHasMore] = useState(false);
  const [nextCursor, setNextCursor] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [loadingMore, setLoadingMore] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [usageRefreshKey, setUsageRefreshKey] = useState(0);

  // Filters & view state
  const [viewMode, setViewMode] = useState<'grid' | 'list'>('grid');
  const [search, setSearch] = useState('');
  const [typeFilter, setTypeFilter] = useState<'image' | 'video' | ''>('');
  const [visFilter, setVisFilter] = useState<MediaVisibility | ''>('');
  const [statusFilter, setStatusFilter] = useState<'active' | MediaStatus>('active');
  const [sortBy, setSortBy] = useState<MediaSortBy>('newest');
  const [dateFrom, setDateFrom] = useState('');
  const [dateTo, setDateTo] = useState('');

  // Selection, drawer & modals
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [activeMediaId, setActiveMediaId] = useState<string | null>(null);
  const [previewAsset, setPreviewAsset] = useState<MediaAssetItem | null>(null);
  const [uploadOpen, setUploadOpen] = useState(false);
  const [bulkConfirmOpen, setBulkConfirmOpen] = useState(false);
  const [bulkResult, setBulkResult] = useState<BulkDeleteMediaResponse | null>(null);

  const loadPage = useCallback(
    async (cursorId?: string) => {
      if (cursorId) setLoadingMore(true);
      else setLoading(true);
      setError(null);
      try {
        const res = await backend.listMediaLibrary({
          limit: 12,
          ...(cursorId ? { cursorId } : {}),
          ...(typeFilter ? { resourceType: typeFilter } : {}),
          ...(visFilter ? { visibility: visFilter } : {}),
          status: statusFilter,
          sortBy,
          ...(search.trim() ? { search: search.trim() } : {}),
          ...(dateFrom ? { dateFromIso: new Date(dateFrom).toISOString() } : {}),
          ...(dateTo ? { dateToIso: new Date(`${dateTo}T23:59:59.999Z`).toISOString() } : {}),
        });
        setItems((prev) => (cursorId ? [...prev, ...res.items] : res.items));
        setHasMore(res.hasMore);
        setNextCursor(res.nextCursor);
        setCounts(res.summaryCounts);
      } catch {
        setError(strings.cms.toasts.genericError);
      } finally {
        setLoading(false);
        setLoadingMore(false);
      }
    },
    [backend, typeFilter, visFilter, statusFilter, sortBy, search, dateFrom, dateTo, strings.cms.toasts.genericError],
  );

  useEffect(() => {
    const t = window.setTimeout(() => {
      setSelectedIds(new Set());
      void loadPage();
    }, 180);
    return () => window.clearTimeout(t);
  }, [loadPage]);

  function toggleSelect(id: string) {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  async function handleBulkDelete() {
    const ids = [...selectedIds];
    if (ids.length === 0) return;
    setError(null);
    try {
      const res = await backend.bulkDeleteMediaAssets(ids);
      setBulkResult(res);
      setSelectedIds(new Set());
      void loadPage();
      setUsageRefreshKey((k) => k + 1);
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleRetryCleanup() {
    setError(null);
    try {
      const res = await backend.retryPendingMediaCleanup();
      pushToast(
        strings.mediaLib.cleanupDoneToast(res.completedJobs, res.failedJobs),
        res.failedJobs > 0 ? 'warn' : 'ok',
      );
      void loadPage();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  const listColumns: TableColumn<MediaAssetItem>[] = [
    ...(isAdmin
      ? [
          {
            key: 'sel',
            header: '',
            render: (a: MediaAssetItem) => (
              <input
                type="checkbox"
                checked={selectedIds.has(a.id)}
                aria-label={a.fileName || a.id}
                onChange={() => toggleSelect(a.id)}
              />
            ),
          },
        ]
      : []),
    {
      key: 'name',
      header: strings.mediaLib.fileName,
      isRowHeader: true,
      render: (a) => (
        <button
          type="button"
          className="cy-btn-ghost"
          style={{
            border: 0,
            padding: 0,
            textAlign: 'start',
            cursor: 'pointer',
            color: 'var(--cy-text)',
            fontWeight: 700,
          }}
          onClick={() => setActiveMediaId(a.id)}
        >
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.45rem' }}>
            {a.visibility === 'private' ? (
              <Lock size={14} style={{ color: 'var(--cy-optional)' }} aria-hidden="true" />
            ) : a.resourceType === 'video' ? (
              <Film size={14} style={{ color: 'var(--cy-secondary)' }} aria-hidden="true" />
            ) : (
              <ImageIcon size={14} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
            )}
            <span>{a.fileName || a.id}</span>
          </span>
        </button>
      ),
    },
    {
      key: 'vis',
      header: strings.mediaLib.uploadModal.visibilityLabel,
      render: (a) => (
        <StatusBadge tone={a.visibility === 'private' ? 'warn' : 'ok'}>
          {a.visibility === 'private' ? strings.mediaLib.visPrivate : strings.mediaLib.visPublic}
        </StatusBadge>
      ),
    },
    {
      key: 'specs',
      header: strings.mediaLib.dimensionsLabel,
      render: (a) => (
        <span className="cy-mono" dir="ltr" style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', unicodeBidi: 'isolate' }}>
          {a.format.toUpperCase()} · {a.width}×{a.height}
          {a.durationSec ? ` · ${formatDuration(a.durationSec)}` : ''}
        </span>
      ),
    },
    {
      key: 'size',
      header: strings.mediaLib.sizeLabel,
      render: (a) => (
        <span className="cy-mono" dir="ltr" style={{ fontSize: '0.78rem', unicodeBidi: 'isolate' }}>
          {formatBytes(a.bytes)}
        </span>
      ),
    },
    {
      key: 'usage',
      header: strings.mediaLib.referencingPosts,
      render: (a) => (
        <StatusBadge tone={a.referenceCount > 0 ? 'info' : 'muted'}>
          {a.referenceCount > 0
            ? strings.mediaLib.inUseBadge(a.referenceCount)
            : strings.mediaLib.unusedBadge}
        </StatusBadge>
      ),
    },
    {
      key: 'actions',
      header: strings.cms.postCols.actions,
      render: (a) => (
        <button
          type="button"
          className="cy-btn cy-btn-secondary"
          style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
          onClick={() => setPreviewAsset(a)}
        >
          <Eye size={13} aria-hidden="true" />
          <span>{strings.mediaLib.previewBtn}</span>
        </button>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      {/* Top Header + Upload CTA */}
      <section className="cy-hero-banner">
        <div>
          <h2 style={{ fontSize: '1.3rem', fontWeight: 800 }}>{strings.mediaLib.title}</h2>
          <p style={{ color: 'var(--cy-sub)', fontSize: '0.86rem' }}>{strings.mediaLib.subtitle}</p>
        </div>
        <div style={{ display: 'flex', gap: '0.55rem', flexWrap: 'wrap' }}>
          {isAdmin && counts.cleanupPending > 0 && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={() => void handleRetryCleanup()}
            >
              <RefreshCw size={15} aria-hidden="true" />
              <span>{strings.mediaLib.retryCleanup}</span>
            </button>
          )}
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            onClick={() => setUploadOpen(true)}
          >
            <UploadCloud size={16} aria-hidden="true" />
            <span>{strings.mediaLib.uploadBtn}</span>
          </button>
        </div>
      </section>

      {/* Summary Counts */}
      <section className="cy-media-stats" aria-label={strings.mediaLib.title}>
        {[
          { label: strings.mediaLib.statTotal, value: counts.totalReady, color: 'var(--cy-primary)' },
          { label: strings.mediaLib.statImages, value: counts.imagesReady, color: 'var(--cy-essential)' },
          { label: strings.mediaLib.statVideos, value: counts.videosReady, color: 'var(--cy-secondary)' },
          { label: strings.mediaLib.statPrivate, value: counts.privateReady, color: 'var(--cy-optional)' },
          { label: strings.mediaLib.statCleanup, value: counts.cleanupPending, color: 'var(--cy-advanced)' },
        ].map((s) => (
          <div key={s.label} className="cy-media-stat-card">
            <span style={{ fontSize: '0.76rem', color: 'var(--cy-sub)', fontWeight: 600 }}>
              {s.label}
            </span>
            <strong className="cy-mono" style={{ fontSize: '1.45rem', fontWeight: 800, color: s.color }}>
              {s.value}
            </strong>
          </div>
        ))}
      </section>

      {/* Cloudinary Usage Monitor (Admin+ only, 60-min cache) */}
      <CloudinaryUsageCard refreshKey={usageRefreshKey} />

      {/* Cleanup Pending Notice */}
      {counts.cleanupPending > 0 && (
        <div className="cy-banner cy-banner-warn">
          <AlertTriangle size={17} style={{ flexShrink: 0 }} aria-hidden="true" />
          <span style={{ flex: 1 }}>{strings.mediaLib.cleanupBanner(counts.cleanupPending)}</span>
          {isAdmin && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              style={{ minBlockSize: '34px' }}
              onClick={() => void handleRetryCleanup()}
            >
              {strings.mediaLib.retryCleanup}
            </button>
          )}
        </div>
      )}

      {/* Bulk Delete Result Summary */}
      {bulkResult && (
        <div className="cy-banner cy-banner-info" role="status">
          <div style={{ flex: 1, display: 'flex', flexWrap: 'wrap', gap: '0.65rem', alignItems: 'center' }}>
            <strong>{strings.mediaLib.bulkSummaryTitle}:</strong>
            <span>{strings.mediaLib.bulkDeleted(bulkResult.deleted.length)}</span>
            <span>{strings.mediaLib.bulkBlocked(bulkResult.blockedInUse.length)}</span>
            {bulkResult.cleanupPending.length > 0 && (
              <span>{strings.mediaLib.bulkDeferred(bulkResult.cleanupPending.length)}</span>
            )}
            {bulkResult.failed.length > 0 && (
              <span>{strings.mediaLib.bulkFailed(bulkResult.failed.length)}</span>
            )}
          </div>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            style={{ minBlockSize: '30px', fontSize: '0.76rem' }}
            onClick={() => setBulkResult(null)}
          >
            {strings.close}
          </button>
        </div>
      )}

      {error && <ErrorBanner message={error} retryLabel={strings.retry} onRetry={() => void loadPage()} />}

      {/* Main Split Workspace: Filters + Grid/List + Optional Detail Drawer */}
      <div className={`cy-media-workspace ${activeMediaId ? 'with-drawer' : ''}`}>
        <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
          <div className="cy-toolbar">
            <div className="cy-filters-row">
              <div className="cy-input-wrap" style={{ flex: '1 1 190px', maxInlineSize: '260px' }}>
                <input
                  type="search"
                  className="cy-input"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder={strings.mediaLib.searchPlaceholder}
                  aria-label={strings.mediaLib.searchPlaceholder}
                  style={{ paddingInlineStart: '2.3rem', minBlockSize: '40px' }}
                />
                <Search
                  size={15}
                  aria-hidden="true"
                  style={{
                    position: 'absolute',
                    insetInlineStart: '0.75rem',
                    color: 'var(--cy-sub)',
                    pointerEvents: 'none',
                  }}
                />
              </div>

              <select
                className="cy-select"
                value={typeFilter}
                aria-label={strings.mediaLib.typeAll}
                onChange={(e) => setTypeFilter(e.target.value as 'image' | 'video' | '')}
              >
                <option value="">{strings.mediaLib.typeAll}</option>
                <option value="image">{strings.mediaLib.typeImage}</option>
                <option value="video">{strings.mediaLib.typeVideo}</option>
              </select>

              <select
                className="cy-select"
                value={visFilter}
                aria-label={strings.mediaLib.visAll}
                onChange={(e) => setVisFilter(e.target.value as MediaVisibility | '')}
              >
                <option value="">{strings.mediaLib.visAll}</option>
                <option value="public">{strings.mediaLib.visPublic}</option>
                <option value="private">{strings.mediaLib.visPrivate}</option>
              </select>

              <select
                className="cy-select"
                value={statusFilter}
                aria-label={strings.cms.filterStatus}
                onChange={(e) => setStatusFilter(e.target.value as 'active' | MediaStatus)}
              >
                <option value="active">{strings.mediaLib.statusActive}</option>
                <option value="ready">{strings.mediaLib.statusReady}</option>
                <option value="cleanup_pending">{strings.mediaLib.statusCleanup}</option>
                <option value="deleted">{strings.mediaLib.statusDeleted}</option>
              </select>

              <select
                className="cy-select"
                value={sortBy}
                aria-label="Sort"
                onChange={(e) => setSortBy(e.target.value as MediaSortBy)}
              >
                <option value="newest">{strings.mediaLib.sortNewest}</option>
                <option value="oldest">{strings.mediaLib.sortOldest}</option>
                <option value="largest">{strings.mediaLib.sortLargest}</option>
                <option value="most_used">{strings.mediaLib.sortMostUsed}</option>
              </select>

              <input
                type="date"
                className="cy-select"
                aria-label={strings.mediaLib.dateFrom}
                value={dateFrom}
                onChange={(e) => setDateFrom(e.target.value)}
              />
              <input
                type="date"
                className="cy-select"
                aria-label={strings.mediaLib.dateTo}
                value={dateTo}
                onChange={(e) => setDateTo(e.target.value)}
              />
            </div>

            <div className="cy-view-toggle" role="group" aria-label="View mode">
              <button
                type="button"
                className={`cy-view-btn ${viewMode === 'grid' ? 'active' : ''}`}
                aria-label={strings.mediaLib.gridView}
                aria-pressed={viewMode === 'grid'}
                onClick={() => setViewMode('grid')}
              >
                <Grid2x2 size={16} aria-hidden="true" />
              </button>
              <button
                type="button"
                className={`cy-view-btn ${viewMode === 'list' ? 'active' : ''}`}
                aria-label={strings.mediaLib.listView}
                aria-pressed={viewMode === 'list'}
                onClick={() => setViewMode('list')}
              >
                <List size={16} aria-hidden="true" />
              </button>
            </div>
          </div>

          {/* Bulk Action Bar (Admin+ only) */}
          {isAdmin && selectedIds.size > 0 && (
            <div className="cy-bulk-bar">
              <strong style={{ fontSize: '0.86rem' }}>
                {strings.mediaLib.selectedCount(selectedIds.size)}
              </strong>
              <div style={{ display: 'flex', gap: '0.5rem' }}>
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  style={{ minBlockSize: '34px', fontSize: '0.8rem' }}
                  onClick={() => setSelectedIds(new Set())}
                >
                  {strings.mediaLib.clearSelection}
                </button>
                <button
                  type="button"
                  className="cy-btn cy-btn-danger-solid"
                  style={{ minBlockSize: '34px', fontSize: '0.8rem' }}
                  onClick={() => setBulkConfirmOpen(true)}
                >
                  <Trash2 size={14} aria-hidden="true" />
                  <span>{strings.mediaLib.bulkDelete}</span>
                </button>
              </div>
            </div>
          )}

          {loading ? (
            <div className="cy-media-grid">
              {Array.from({ length: 6 }).map((_, i) => (
                <SkeletonCard key={i} height={210} />
              ))}
            </div>
          ) : items.length === 0 ? (
            <EmptyState
              icon={ImageIcon}
              title={strings.mediaLib.emptyTitle}
              description={strings.mediaLib.emptyDesc}
              action={
                <button
                  type="button"
                  className="cy-btn cy-btn-primary"
                  onClick={() => setUploadOpen(true)}
                >
                  <UploadCloud size={15} aria-hidden="true" />
                  <span>{strings.mediaLib.uploadBtn}</span>
                </button>
              }
            />
          ) : viewMode === 'list' ? (
            <DataTable
              caption={strings.mediaLib.title}
              columns={listColumns}
              rows={items}
              rowKey={(a) => a.id}
            />
          ) : (
            <div className="cy-media-grid">
              {items.map((a) => {
                const isPrivate = a.visibility === 'private';
                const thumb = !isPrivate
                  ? a.deliveryUrls?.thumb400 ?? a.deliveryUrls?.posterUrl ?? a.deliveryUrls?.card800
                  : null;
                const isSelected = selectedIds.has(a.id);

                return (
                  <article
                    key={a.id}
                    className={`cy-media-card ${isSelected || activeMediaId === a.id ? 'selected' : ''}`}
                  >
                    <div style={{ position: 'relative' }}>
                      <button
                        type="button"
                        className="cy-media-thumb"
                        onClick={() => setActiveMediaId(a.id)}
                        aria-label={a.fileName || a.id}
                      >
                        {isPrivate ? (
                          <div className="cy-media-private-veil">
                            <Lock size={22} style={{ color: 'var(--cy-optional)' }} aria-hidden="true" />
                            <span>{strings.mediaLib.privateLockedLabel}</span>
                          </div>
                        ) : thumb ? (
                          <img
                            src={thumb}
                            loading="lazy"
                            alt={a.altAr || a.altEn || a.fileName}
                          />
                        ) : a.resourceType === 'video' ? (
                          <Film size={32} aria-hidden="true" />
                        ) : (
                          <ImageIcon size={32} aria-hidden="true" />
                        )}
                      </button>

                      <div className="cy-media-thumb-overlay-top">
                        {isAdmin ? (
                          <input
                            type="checkbox"
                            checked={isSelected}
                            aria-label={`Select ${a.fileName || a.id}`}
                            onChange={() => toggleSelect(a.id)}
                            style={{ inlineSize: '18px', blockSize: '18px', cursor: 'pointer' }}
                          />
                        ) : (
                          <span />
                        )}
                        <StatusBadge tone={isPrivate ? 'warn' : a.resourceType === 'video' ? 'info' : 'ok'}>
                          {isPrivate ? (
                            <Lock size={10} aria-hidden="true" />
                          ) : a.resourceType === 'video' ? (
                            <Film size={10} aria-hidden="true" />
                          ) : null}
                          <span>{a.format.toUpperCase()}</span>
                        </StatusBadge>
                      </div>

                      {a.resourceType === 'video' && a.durationSec ? (
                        <span className="cy-media-thumb-duration" dir="ltr">
                          {formatDuration(a.durationSec)}
                        </span>
                      ) : null}
                    </div>

                    <div className="cy-media-card-body">
                      <button
                        type="button"
                        className="cy-btn-ghost cy-media-title"
                        style={{ border: 0, padding: 0, textAlign: 'start', cursor: 'pointer' }}
                        onClick={() => setActiveMediaId(a.id)}
                      >
                        {a.fileName || a.id}
                      </button>

                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
                        <span className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
                          {a.width}×{a.height} · {formatBytes(a.bytes)}
                        </span>
                      </div>

                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.4rem', marginBlockStart: '0.15rem' }}>
                        <StatusBadge
                          tone={
                            a.status === 'cleanup_pending'
                              ? 'warn'
                              : a.referenceCount > 0
                                ? 'info'
                                : 'muted'
                          }
                        >
                          {a.status === 'cleanup_pending'
                            ? strings.mediaLib.statusCleanup
                            : a.referenceCount > 0
                              ? strings.mediaLib.inUseBadge(a.referenceCount)
                              : strings.mediaLib.unusedBadge}
                        </StatusBadge>

                        <button
                          type="button"
                          className="cy-format-btn"
                          aria-label={strings.mediaLib.previewBtn}
                          onClick={() => setPreviewAsset(a)}
                        >
                          <Eye size={14} aria-hidden="true" />
                        </button>
                      </div>

                      <span style={{ fontSize: '0.7rem', color: 'var(--cy-sub)' }}>
                        {a.createdAt
                          ? new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
                              dateStyle: 'medium',
                            }).format(new Date(a.createdAt))
                          : '—'}
                      </span>
                    </div>
                  </article>
                );
              })}
            </div>
          )}

          {hasMore && (
            <div style={{ display: 'flex', justifyContent: 'center', paddingBlockStart: '0.35rem' }}>
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                disabled={loadingMore}
                onClick={() => void loadPage(nextCursor ?? undefined)}
              >
                {loadingMore ? strings.loading : strings.mediaLib.loadMore}
              </button>
            </div>
          )}
        </section>

        {activeMediaId && (
          <MediaDetailDrawer
            mediaId={activeMediaId}
            onClose={() => setActiveMediaId(null)}
            onPreview={(asset) => setPreviewAsset(asset)}
            onChanged={() => {
              void loadPage();
              setUsageRefreshKey((k) => k + 1);
            }}
          />
        )}
      </div>

      {/* Modals */}
      <MediaUploadModal
        open={uploadOpen}
        onClose={() => setUploadOpen(false)}
        onUploaded={() => {
          void loadPage();
          setUsageRefreshKey((k) => k + 1);
        }}
      />

      <MediaPreviewModal
        asset={previewAsset}
        onClose={() => setPreviewAsset(null)}
      />

      <ConfirmDialog
        open={bulkConfirmOpen}
        title={strings.mediaLib.bulkConfirmTitle(selectedIds.size)}
        description={strings.mediaLib.bulkConfirmDesc}
        confirmLabel={strings.mediaLib.bulkDelete}
        cancelLabel={strings.cancel}
        destructive
        onCancel={() => setBulkConfirmOpen(false)}
        onConfirm={() => {
          setBulkConfirmOpen(false);
          void handleBulkDelete();
        }}
      />
    </div>
  );
}
