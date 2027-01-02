import { Activity, Info, RefreshCw, Search } from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type {
  AuditCategory,
  AuditLogFullEntry,
} from '../../services/portalBackend';

function formatDate(iso: string | null, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(d);
}

export function ActivityLogsPage() {
  const { backend } = useAuth();
  const { strings, locale } = useI18n();
  const lStrings = strings.governance.activityLogs;

  const [logs, setLogs] = useState<AuditLogFullEntry[]>([]);
  const [nextCursorId, setNextCursorId] = useState<string | null>(null);
  const [expandedId, setExpandedId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [category, setCategory] = useState<AuditCategory | ''>('');
  const [dateFrom, setDateFrom] = useState('');
  const [dateTo, setDateTo] = useState('');

  const loadLogs = useCallback(
    async (cursor?: string) => {
      if (!cursor) setLoading(true);
      setError(null);
      try {
        const res = await backend.listActivityLogs({
          limit: 25,
          ...(cursor ? { cursorId: cursor } : {}),
          ...(category ? { category } : {}),
          ...(dateFrom ? { dateFromIso: new Date(`${dateFrom}T00:00:00.000Z`).toISOString() } : {}),
          ...(dateTo ? { dateToIso: new Date(`${dateTo}T23:59:59.999Z`).toISOString() } : {}),
          ...(search.trim() ? { search: search.trim() } : {}),
        });
        setLogs((prev) => (cursor ? [...prev, ...res.logs] : res.logs));
        setNextCursorId(res.nextCursorId);
      } catch {
        setError(lStrings.loadError);
      } finally {
        setLoading(false);
      }
    },
    [backend, category, dateFrom, dateTo, search, lStrings.loadError],
  );

  useEffect(() => {
    const t = window.setTimeout(() => void loadLogs(), 160);
    return () => window.clearTimeout(t);
  }, [loadLogs]);

  const expandedEntry = logs.find((l) => l.id === expandedId) ?? null;

  const columns: TableColumn<AuditLogFullEntry>[] = [
    {
      key: 'time',
      header: lStrings.cols.time,
      render: (l) => (
        <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {formatDate(l.createdAt, locale)}
        </span>
      ),
    },
    {
      key: 'action',
      header: lStrings.cols.action,
      isRowHeader: true,
      render: (l) => (
        <code className="cy-mono" style={{ fontSize: '0.78rem', fontWeight: 700 }} dir="ltr">
          {l.action}
        </code>
      ),
    },
    {
      key: 'severity',
      header: lStrings.cols.severity,
      render: (l) => (
        <StatusBadge
          tone={
            l.severity === 'critical'
              ? 'danger'
              : l.severity === 'warning'
                ? 'warn'
                : 'info'
          }
        >
          {lStrings.severities[l.severity]}
        </StatusBadge>
      ),
    },
    {
      key: 'actor',
      header: lStrings.cols.actor,
      render: (l) => <StatusBadge tone="muted">{l.actorRole}</StatusBadge>,
    },
    {
      key: 'summary',
      header: lStrings.cols.summary,
      render: (l) => (
        <span style={{ fontSize: '0.83rem', color: 'var(--cy-text)' }}>
          {l.summary}
        </span>
      ),
    },
    {
      key: 'details',
      header: lStrings.cols.details,
      render: (l) => (
        <button
          type="button"
          className="cy-btn cy-btn-ghost"
          style={{ minBlockSize: '30px', paddingInline: '0.55rem', fontSize: '0.76rem' }}
          onClick={() => setExpandedId((cur) => (cur === l.id ? null : l.id))}
        >
          {expandedId === l.id ? lStrings.hideBtn : lStrings.inspectBtn}
        </button>
      ),
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      <div className="cy-settings-banner">
        <Info size={16} aria-hidden="true" style={{ color: 'var(--cy-info)', flexShrink: 0 }} />
        <span>{lStrings.redactionNote}</span>
      </div>

      <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        <div className="cy-toolbar">
          <div className="cy-filters-row">
            <div className="cy-input-wrap" style={{ flex: '1 1 220px', maxInlineSize: '295px' }}>
              <input
                type="search"
                className="cy-input"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={lStrings.filters.search}
                aria-label={lStrings.filters.search}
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
              value={category}
              onChange={(e) => setCategory(e.target.value as AuditCategory | '')}
              aria-label={lStrings.filters.allCategories}
            >
              <option value="">{lStrings.filters.allCategories}</option>
              <option value="posts">{lStrings.filters.posts}</option>
              <option value="media">{lStrings.filters.media}</option>
              <option value="notifications">{lStrings.filters.notifications}</option>
              <option value="roles">{lStrings.filters.roles}</option>
              <option value="settings">{lStrings.filters.settings}</option>
              <option value="platform">{lStrings.filters.platform}</option>
            </select>

            <input
              type="date"
              className="cy-input"
              style={{ maxInlineSize: '160px' }}
              value={dateFrom}
              onChange={(e) => setDateFrom(e.target.value)}
              aria-label={lStrings.filters.fromDate}
            />
            <input
              type="date"
              className="cy-input"
              style={{ maxInlineSize: '160px' }}
              value={dateTo}
              onChange={(e) => setDateTo(e.target.value)}
              aria-label={lStrings.filters.toDate}
            />
          </div>

          <button
            type="button"
            className="cy-icon-btn"
            aria-label={strings.refresh}
            onClick={() => void loadLogs()}
          >
            <RefreshCw size={15} aria-hidden="true" />
          </button>
        </div>

        {error && (
          <ErrorBanner
            message={error}
            retryLabel={strings.retry}
            onRetry={() => void loadLogs()}
          />
        )}

        {expandedEntry && (
          <div className="cy-audit-detail">
            <div>
              <strong>{lStrings.actorUidLabel}:</strong>{' '}
              <code className="cy-mono" dir="ltr">{expandedEntry.actorUid}</code>
            </div>
            <div>
              <strong>{lStrings.cols.target}:</strong>{' '}
              <code className="cy-mono" dir="ltr">
                {expandedEntry.targetType}/{expandedEntry.targetId}
              </code>
            </div>
            <div>
              <strong>{lStrings.diffKeysLabel}:</strong>{' '}
              <span className="cy-mono">
                {expandedEntry.diffKeys.length ? expandedEntry.diffKeys.join(', ') : '—'}
              </span>
            </div>
          </div>
        )}

        {loading ? (
          <SkeletonTable rows={5} />
        ) : logs.length === 0 ? (
          <EmptyState
            icon={Activity}
            title={lStrings.emptyTitle}
            description={lStrings.emptyDesc}
          />
        ) : (
          <>
            <DataTable
              caption={lStrings.title}
              columns={columns}
              rows={logs}
              rowKey={(l) => l.id}
            />
            {nextCursorId && (
              <div style={{ display: 'flex', justifyContent: 'center' }}>
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  onClick={() => void loadLogs(nextCursorId)}
                >
                  {lStrings.loadMore}
                </button>
              </div>
            )}
          </>
        )}
      </section>
    </div>
  );
}
