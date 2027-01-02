import {
  Bell,
  FileEdit,
  Info,
  Plus,
  RefreshCw,
  RotateCw,
  Search,
} from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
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
import type {
  NotificationItem,
  NotificationListSummary,
  NotificationStatus,
  NotificationType,
  PostListItem,
} from '../../services/portalBackend';
import { NotificationComposerModal } from './NotificationComposerModal';

function statusTone(
  status: NotificationStatus,
): 'ok' | 'warn' | 'danger' | 'info' | 'brand' | 'muted' {
  switch (status) {
    case 'accepted':
      return 'ok';
    case 'partial_failure':
      return 'warn';
    case 'failed':
      return 'danger';
    case 'queued':
      return 'info';
    default:
      return 'brand';
  }
}

function formatDate(iso: string | null, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(d);
}

export function NotificationsPage() {
  const { backend } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const [searchParams, setSearchParams] = useSearchParams();

  const [items, setItems] = useState<NotificationItem[]>([]);
  const [summary, setSummary] = useState<NotificationListSummary>({
    draft: 0,
    queued: 0,
    accepted: 0,
    partialFailure: 0,
    failed: 0,
  });
  const [publishedPosts, setPublishedPosts] = useState<PostListItem[]>([]);
  const [nextCursorId, setNextCursorId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<NotificationStatus | ''>('');
  const [typeFilter, setTypeFilter] = useState<NotificationType | ''>('');

  const [composerOpen, setComposerOpen] = useState(false);
  const [editingDraft, setEditingDraft] = useState<NotificationItem | null>(null);
  const [initialPostId, setInitialPostId] = useState<string | null>(null);

  const loadNotifications = useCallback(
    async (cursor?: string) => {
      if (!cursor) setLoading(true);
      setError(null);
      try {
        const res = await backend.listNotifications({
          limit: 20,
          ...(cursor ? { cursorId: cursor } : {}),
          ...(statusFilter ? { status: statusFilter } : {}),
          ...(typeFilter ? { type: typeFilter } : {}),
          ...(search.trim() ? { search: search.trim() } : {}),
        });
        setItems((prev) =>
          cursor ? [...prev, ...res.notifications] : res.notifications,
        );
        setNextCursorId(res.nextCursorId);
        setSummary(res.summary);
      } catch {
        setError(strings.governance.notifications.loadError);
      } finally {
        setLoading(false);
      }
    },
    [
      backend,
      statusFilter,
      typeFilter,
      search,
      strings.governance.notifications.loadError,
    ],
  );

  useEffect(() => {
    const t = window.setTimeout(() => void loadNotifications(), 160);
    return () => window.clearTimeout(t);
  }, [loadNotifications]);

  useEffect(() => {
    let active = true;
    backend
      .listPosts({ status: 'published', limit: 50 })
      .then((posts) => {
        if (!active) return;
        setPublishedPosts(posts.filter((p) => p.visibility === 'public'));
      })
      .catch(() => {
        // Non-fatal
      });
    return () => {
      active = false;
    };
  }, [backend]);

  useEffect(() => {
    const linkedPostId = searchParams.get('postId');
    if (linkedPostId) {
      setEditingDraft(null);
      setInitialPostId(linkedPostId);
      setComposerOpen(true);
      const next = new URLSearchParams(searchParams);
      next.delete('postId');
      setSearchParams(next, { replace: true });
    }
  }, [searchParams, setSearchParams]);

  async function handleRetry(id: string) {
    try {
      const res = await backend.retryNotificationDispatch(id);
      pushToast(
        strings.governance.notifications.retriedToast(
          strings.governance.notifications.statuses[res.status],
        ),
        res.status === 'accepted' ? 'ok' : 'warn',
      );
      await loadNotifications();
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : strings.governance.notifications.loadError,
      );
    }
  }

  const nStrings = strings.governance.notifications;

  const columns: TableColumn<NotificationItem>[] = [
    {
      key: 'title',
      header: nStrings.cols.title,
      isRowHeader: true,
      render: (n) => (
        <div
          style={{
            display: 'flex',
            flexDirection: 'column',
            gap: '0.2rem',
            minInlineSize: '220px',
            maxInlineSize: '285px',
            whiteSpace: 'normal',
            overflowWrap: 'anywhere',
          }}
        >
          <strong style={{ fontSize: '0.88rem', lineHeight: 1.35 }}>
            {locale === 'ar' ? n.titleAr || n.titleEn : n.titleEn || n.titleAr}
          </strong>
          <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', lineHeight: 1.4 }}>
            {locale === 'ar' ? n.bodyAr || n.bodyEn : n.bodyEn || n.bodyAr}
          </span>
          <code className="cy-mono" style={{ fontSize: '0.71rem', color: 'var(--cy-sub)' }} dir="ltr">
            {n.route}
          </code>
        </div>
      ),
    },
    {
      key: 'type',
      header: nStrings.cols.type,
      render: (n) => (
        <StatusBadge tone={n.type === 'security_alert' ? 'danger' : 'info'}>
          {nStrings.types[n.type]}
        </StatusBadge>
      ),
    },
    {
      key: 'topics',
      header: nStrings.cols.audience,
      render: (n) => (
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.28rem' }}>
          {n.topics.map((t) => (
            <StatusBadge
              key={t}
              tone={n.failedTopics.includes(t) ? 'danger' : 'muted'}
            >
              {t}
            </StatusBadge>
          ))}
        </div>
      ),
    },
    {
      key: 'status',
      header: nStrings.cols.status,
      render: (n) => (
        <StatusBadge tone={statusTone(n.status)}>
          {nStrings.statuses[n.status]}
        </StatusBadge>
      ),
    },
    {
      key: 'attempts',
      header: nStrings.cols.attempts,
      render: (n) => (
        <span className="cy-mono" style={{ fontSize: '0.8rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {n.acceptedCount}/{n.topics.length} · #{n.attemptCount}
        </span>
      ),
    },
    {
      key: 'date',
      header: nStrings.cols.date,
      render: (n) => (
        <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {formatDate(n.updatedAt || n.createdAt, locale)}
        </span>
      ),
    },
    {
      key: 'actions',
      header: nStrings.cols.actions,
      render: (n) => (
        <div style={{ display: 'inline-flex', gap: '0.35rem', flexWrap: 'wrap' }}>
          {n.status === 'draft' && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
              onClick={() => {
                setEditingDraft(n);
                setInitialPostId(null);
                setComposerOpen(true);
              }}
            >
              <FileEdit size={13} aria-hidden="true" />
              <span>{nStrings.editDraftBtn}</span>
            </button>
          )}
          {(n.status === 'partial_failure' || n.status === 'failed') && (
            <button
              type="button"
              className="cy-btn cy-btn-danger"
              style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem', whiteSpace: 'nowrap' }}
              onClick={() => void handleRetry(n.id)}
            >
              <RotateCw size={13} aria-hidden="true" />
              <span>{nStrings.retryBtn}</span>
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      <div className="cy-settings-banner">
        <Info size={16} aria-hidden="true" style={{ color: 'var(--cy-info)', flexShrink: 0 }} />
        <span>{nStrings.localOnlyNotice}</span>
      </div>

      <section className="cy-gov-stats" aria-label={nStrings.title}>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{nStrings.stats.draft}</span>
          <span className="cy-gov-stat-val">{summary.draft}</span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{nStrings.stats.queued}</span>
          <span className="cy-gov-stat-val">{summary.queued}</span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{nStrings.stats.accepted}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-essential)' }}>
            {summary.accepted}
          </span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{nStrings.stats.partial}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-optional)' }}>
            {summary.partialFailure}
          </span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{nStrings.stats.failed}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-advanced)' }}>
            {summary.failed}
          </span>
        </div>
      </section>

      <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        <div className="cy-toolbar">
          <div className="cy-filters-row">
            <div className="cy-input-wrap" style={{ flex: '1 1 190px', maxInlineSize: '250px' }}>
              <input
                type="search"
                className="cy-input"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={nStrings.filters.search}
                aria-label={nStrings.filters.search}
                style={{ paddingInlineStart: '2.35rem' }}
              />
              <Search
                size={16}
                aria-hidden="true"
                style={{
                  position: 'absolute',
                  insetInlineStart: '0.8rem',
                  color: 'var(--cy-sub)',
                  pointerEvents: 'none',
                }}
              />
            </div>

            <select
              className="cy-select"
              value={statusFilter}
              onChange={(e) =>
                setStatusFilter(e.target.value as NotificationStatus | '')
              }
              aria-label={nStrings.filters.allStatuses}
            >
              <option value="">{nStrings.filters.allStatuses}</option>
              {(['draft', 'queued', 'accepted', 'partial_failure', 'failed'] as const).map(
                (st) => (
                  <option key={st} value={st}>
                    {nStrings.statuses[st]}
                  </option>
                ),
              )}
            </select>

            <select
              className="cy-select"
              value={typeFilter}
              onChange={(e) =>
                setTypeFilter(e.target.value as NotificationType | '')
              }
              aria-label={nStrings.filters.allTypes}
            >
              <option value="">{nStrings.filters.allTypes}</option>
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
                  {nStrings.types[t]}
                </option>
              ))}
            </select>
          </div>

          <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="cy-icon-btn"
              aria-label={strings.refresh}
              onClick={() => void loadNotifications()}
            >
              <RefreshCw size={15} aria-hidden="true" />
            </button>
            <button
              type="button"
              className="cy-btn cy-btn-primary"
              onClick={() => {
                setEditingDraft(null);
                setInitialPostId(null);
                setComposerOpen(true);
              }}
            >
              <Plus size={16} aria-hidden="true" />
              <span>{nStrings.composeBtn}</span>
            </button>
          </div>
        </div>

        <p style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
          {nStrings.honestCountNote}
        </p>

        {error && (
          <ErrorBanner
            message={error}
            retryLabel={strings.retry}
            onRetry={() => void loadNotifications()}
          />
        )}

        {loading ? (
          <SkeletonTable rows={4} />
        ) : items.length === 0 ? (
          <EmptyState
            icon={Bell}
            title={nStrings.emptyTitle}
            description={nStrings.emptyDesc}
            action={
              <button
                type="button"
                className="cy-btn cy-btn-primary"
                onClick={() => {
                  setEditingDraft(null);
                  setInitialPostId(null);
                  setComposerOpen(true);
                }}
              >
                <Plus size={16} aria-hidden="true" />
                <span>{nStrings.composeBtn}</span>
              </button>
            }
          />
        ) : (
          <>
            <DataTable
              caption={nStrings.title}
              columns={columns}
              rows={items}
              rowKey={(n) => n.id}
            />
            {nextCursorId && (
              <div style={{ display: 'flex', justifyContent: 'center' }}>
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  onClick={() => void loadNotifications(nextCursorId)}
                >
                  {nStrings.loadMore}
                </button>
              </div>
            )}
          </>
        )}
      </section>

      <NotificationComposerModal
        open={composerOpen}
        editingDraft={editingDraft}
        initialPostId={initialPostId}
        publishedPosts={publishedPosts}
        onClose={() => setComposerOpen(false)}
        onSaveDraft={async (payload) => {
          await backend.saveNotificationDraft(payload);
          pushToast(nStrings.draftSavedToast, 'ok');
          await loadNotifications();
        }}
        onDispatch={async (payload) => {
          const res = await backend.dispatchNotification(payload);
          if (res.duplicate) {
            pushToast(nStrings.duplicateToast, 'info');
          } else {
            pushToast(
              nStrings.dispatchedToast(nStrings.statuses[res.status]),
              res.status === 'accepted' ? 'ok' : 'warn',
            );
          }
          await loadNotifications();
        }}
      />
    </div>
  );
}
