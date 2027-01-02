import {
  Activity,
  CalendarClock,
  Cloud,
  FileCheck2,
  FileEdit,
  FolderKanban,
  Image as ImageIcon,
  Newspaper,
  RefreshCw,
  Shield,
  Users,
} from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonCard,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type {
  ActivityLogEntry,
  CloudinaryUsageSummary,
  DashboardStats,
  RecentPostSummary,
} from '../../services/portalBackend';

function formatBytes(bytes: number): string {
  if (bytes >= 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024 * 1024)).toFixed(2)} GB`;
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  if (bytes >= 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${bytes} B`;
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

export function DashboardPage() {
  const { strings, locale } = useI18n();
  const { profile, backend, hasRole } = useAuth();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [stats, setStats] = useState<DashboardStats | null>(null);
  const [recentPosts, setRecentPosts] = useState<RecentPostSummary[]>([]);
  const [usage, setUsage] = useState<CloudinaryUsageSummary | null>(null);
  const [usageError, setUsageError] = useState(false);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    setUsageError(false);
    try {
      const [statsRes, postsRes] = await Promise.all([
        backend.getDashboardStats(),
        backend.getRecentPublishedPosts().catch(() => [] as RecentPostSummary[]),
      ]);
      setStats(statsRes);
      setRecentPosts(postsRes);

      if (isAdmin) {
        try {
          const usageRes = await backend.getCloudinaryUsage();
          setUsage(usageRes);
        } catch {
          setUsage(null);
          setUsageError(true);
        }
      } else {
        setUsage(null);
      }
    } catch {
      setError(strings.loadStatsError);
    } finally {
      setLoading(false);
    }
  }, [backend, isAdmin, strings.loadStatsError]);

  useEffect(() => {
    void loadData();
  }, [loadData]);

  const totalPosts = stats
    ? stats.postsPublished +
      stats.postsDraft +
      stats.postsInReview +
      stats.postsScheduled +
      stats.postsArchived
    : 0;

  const logColumns: TableColumn<ActivityLogEntry>[] = [
    {
      key: 'action',
      header: strings.activityCols.action,
      isRowHeader: true,
      render: (r) => <span className="cy-mono" style={{ fontSize: '0.8rem' }}>{r.action}</span>,
    },
    {
      key: 'target',
      header: strings.activityCols.target,
      render: (r) => (
        <span className="cy-mono" style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
          {r.targetType}/{r.targetId}
        </span>
      ),
    },
    {
      key: 'summary',
      header: strings.activityCols.summary,
      render: (r) => <span>{r.summary}</span>,
    },
    {
      key: 'role',
      header: strings.activityCols.role,
      render: (r) => (
        <StatusBadge
          tone={
            r.actorRole === 'super_admin'
              ? 'brand'
              : r.actorRole === 'admin'
                ? 'info'
                : 'muted'
          }
        >
          {r.actorRole === 'super_admin' || r.actorRole === 'admin' || r.actorRole === 'editor'
            ? strings.roleLabels[r.actorRole]
            : r.actorRole}
        </StatusBadge>
      ),
    },
    {
      key: 'time',
      header: strings.activityCols.time,
      render: (r) => (
        <span style={{ color: 'var(--cy-sub)', fontSize: '0.8rem', whiteSpace: 'nowrap' }}>
          {formatDateTime(r.createdAt, locale)}
        </span>
      ),
    },
  ];

  const kpis = stats
    ? [
        {
          label: strings.kpiUsers,
          value: isAdmin ? String(stats.usersCount) : '—',
          sub: isAdmin ? strings.roleLabels[profile?.role ?? 'admin'] : strings.kpiUsersRestricted,
          icon: Users,
          color: 'var(--cy-info)',
        },
        {
          label: strings.kpiPublished,
          value: String(stats.postsPublished),
          sub: strings.recentPublishingSub,
          icon: FileCheck2,
          color: 'var(--cy-essential)',
        },
        {
          label: strings.kpiDrafts,
          value: String(stats.postsDraft),
          sub: `${stats.postsInReview} ${strings.kpiInReview}`,
          icon: FileEdit,
          color: 'var(--cy-primary)',
        },
        {
          label: strings.kpiScheduled,
          value: String(stats.postsScheduled),
          sub: strings.pipelineTitle,
          icon: CalendarClock,
          color: 'var(--cy-optional)',
        },
        {
          label: strings.kpiMedia,
          value: String(stats.mediaReadyCount),
          sub: 'un4xuu8y',
          icon: ImageIcon,
          color: 'var(--cy-secondary)',
        },
        {
          label: strings.kpiTaxonomy,
          value: String(stats.categoriesCount + stats.tagsCount),
          sub: strings.kpiCatsTagsSub(stats.categoriesCount, stats.tagsCount),
          icon: FolderKanban,
          color: 'var(--cy-primary-deep)',
        },
      ]
    : [];

  return (
    <>
      {/* Welcome Banner */}
      <section className="cy-hero-banner">
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.35rem' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', flexWrap: 'wrap' }}>
            <h2 style={{ fontSize: '1.35rem', fontWeight: 800 }}>
              {strings.welcomeHeading}, {profile?.displayName ?? strings.adminLabel}
            </h2>
            <StatusBadge tone="brand">
              <Shield size={12} aria-hidden="true" />
              <span>{strings.roleLabels[profile?.role ?? 'editor']}</span>
            </StatusBadge>
          </div>
          <p style={{ color: 'var(--cy-sub)', fontSize: '0.875rem' }}>{strings.welcomeSub}</p>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', flexWrap: 'wrap' }}>
          <StatusBadge tone="info">{strings.sparkSafeBadge}</StatusBadge>
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            onClick={() => void loadData()}
            disabled={loading}
          >
            <RefreshCw size={15} aria-hidden="true" />
            <span>{strings.refresh}</span>
          </button>
        </div>
      </section>

      {error && <ErrorBanner message={error} retryLabel={strings.retry} onRetry={() => void loadData()} />}

      {!isAdmin && !loading && (
        <div className="cy-banner cy-banner-info">
          <Shield size={17} style={{ color: 'var(--cy-info)', flexShrink: 0 }} aria-hidden="true" />
          <span>{strings.adminOnlyNotice}</span>
        </div>
      )}

      {/* KPI Grid */}
      <section className="cy-kpi-grid" aria-label={strings.nav.dashboard}>
        {loading && !stats
          ? Array.from({ length: 6 }).map((_, i) => <SkeletonCard key={i} height={116} />)
          : kpis.map((item) => {
              const Icon = item.icon;
              return (
                <article key={item.label} className="cy-card cy-kpi-card">
                  <div className="cy-kpi-top">
                    <span style={{ color: 'var(--cy-sub)', fontSize: '0.82rem', fontWeight: 600 }}>
                      {item.label}
                    </span>
                    <span
                      className="cy-kpi-icon"
                      style={{
                        background: `color-mix(in srgb, ${item.color} 15%, transparent)`,
                        color: item.color,
                      }}
                    >
                      <Icon size={18} aria-hidden="true" />
                    </span>
                  </div>
                  <div className="cy-kpi-value">{item.value}</div>
                  <div style={{ color: 'var(--cy-sub)', fontSize: '0.76rem' }}>{item.sub}</div>
                </article>
              );
            })}
      </section>

      {/* Pipeline Breakdown + Cloudinary Usage */}
      <div className="cy-dashboard-grid">
        <section className="cy-card">
          <div className="cy-card-header">
            <div>
              <h3 className="cy-card-title">{strings.pipelineTitle}</h3>
              <p className="cy-card-sub">{strings.pipelineSub}</p>
            </div>
            <span className="cy-mono" style={{ fontSize: '0.85rem', color: 'var(--cy-sub)' }}>
              {totalPosts}
            </span>
          </div>

          {loading && !stats ? (
            <SkeletonCard height={96} />
          ) : totalPosts === 0 ? (
            <EmptyState
              icon={Newspaper}
              title={strings.pipelineEmptyTitle}
              description={strings.pipelineEmptyDesc}
            />
          ) : (
            <div>
              <div className="cy-pipeline-track" role="img" aria-label={strings.pipelineTitle}>
                {[
                  { count: stats!.postsPublished, color: 'var(--cy-essential)' },
                  { count: stats!.postsScheduled, color: 'var(--cy-optional)' },
                  { count: stats!.postsInReview, color: 'var(--cy-info)' },
                  { count: stats!.postsDraft, color: 'var(--cy-primary)' },
                  { count: stats!.postsArchived, color: 'var(--cy-sub)' },
                ]
                  .filter((seg) => seg.count > 0)
                  .map((seg, i) => (
                    <div
                      key={i}
                      style={{
                        width: `${(seg.count / totalPosts) * 100}%`,
                        background: seg.color,
                      }}
                    />
                  ))}
              </div>
              <div className="cy-pipeline-legend">
                <span>
                  <span className="cy-legend-dot" style={{ background: 'var(--cy-essential)' }} />
                  {strings.kpiPublished}: <strong className="cy-mono">{stats!.postsPublished}</strong>
                </span>
                <span>
                  <span className="cy-legend-dot" style={{ background: 'var(--cy-optional)' }} />
                  {strings.kpiScheduled}: <strong className="cy-mono">{stats!.postsScheduled}</strong>
                </span>
                <span>
                  <span className="cy-legend-dot" style={{ background: 'var(--cy-info)' }} />
                  {strings.kpiInReview}: <strong className="cy-mono">{stats!.postsInReview}</strong>
                </span>
                <span>
                  <span className="cy-legend-dot" style={{ background: 'var(--cy-primary)' }} />
                  {strings.kpiDrafts}: <strong className="cy-mono">{stats!.postsDraft}</strong>
                </span>
              </div>
            </div>
          )}
        </section>

        <section className="cy-card">
          <div className="cy-card-header">
            <div>
              <h3 className="cy-card-title">{strings.cloudinaryTitle}</h3>
              <p className="cy-card-sub">{strings.cloudinarySub}</p>
            </div>
            {isAdmin && usage && (
              <StatusBadge
                tone={
                  usage.alertLevel === 'critical'
                    ? 'danger'
                    : usage.alertLevel === 'warning'
                      ? 'warn'
                      : 'ok'
                }
              >
                {usage.alertLevel === 'critical'
                  ? strings.cloudinaryAlertCritical
                  : usage.alertLevel === 'warning'
                    ? strings.cloudinaryAlertWarn
                    : strings.cloudinaryAlertOk}
              </StatusBadge>
            )}
          </div>

          {!isAdmin ? (
            <EmptyState
              icon={Cloud}
              title={strings.kpiUsersRestricted}
              description={strings.adminOnlyNotice}
            />
          ) : loading && !usage && !usageError ? (
            <SkeletonCard height={110} />
          ) : usageError || !usage ? (
            <EmptyState
              icon={Cloud}
              title={strings.cloudinaryTitle}
              description={strings.cloudinaryUnavailable}
            />
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
                <strong className="cy-mono" style={{ fontSize: '1.15rem' }}>
                  {strings.cloudinaryCredits(usage.creditsUsed, usage.creditsLimit)}
                </strong>
                <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
                  {usage.cached ? strings.cloudinaryCached : strings.cloudinaryLive}
                </span>
              </div>
              <div className="cy-meter">
                <div
                  className="cy-meter-fill"
                  style={{
                    width: `${Math.min(100, usage.percentUsed)}%`,
                    background:
                      usage.alertLevel === 'critical'
                        ? 'var(--cy-advanced)'
                        : usage.alertLevel === 'warning'
                          ? 'var(--cy-optional)'
                          : 'var(--cy-brand-gradient)',
                  }}
                />
              </div>
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: 'repeat(3, minmax(0, 1fr))',
                  gap: '0.6rem',
                  fontSize: '0.8rem',
                }}
              >
                <div>
                  <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryStorage}</div>
                  <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>{formatBytes(usage.storageBytes)}</strong>
                </div>
                <div>
                  <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryBandwidth}</div>
                  <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>{formatBytes(usage.bandwidthBytes)}</strong>
                </div>
                <div>
                  <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryTransforms}</div>
                  <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>{usage.transformations.toLocaleString()}</strong>
                </div>
              </div>
            </div>
          )}
        </section>
      </div>

      {/* Recent Published Content */}
      <section className="cy-card">
        <div className="cy-card-header">
          <div>
            <h3 className="cy-card-title">{strings.recentPublishingTitle}</h3>
            <p className="cy-card-sub">{strings.recentPublishingSub}</p>
          </div>
        </div>

        {loading && recentPosts.length === 0 ? (
          <SkeletonTable rows={3} />
        ) : recentPosts.length === 0 ? (
          <EmptyState
            icon={Newspaper}
            title={strings.recentPublishingEmptyTitle}
            description={strings.recentPublishingEmptyDesc}
          />
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
            {recentPosts.map((post) => (
              <div
                key={post.id}
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  gap: '0.75rem',
                  padding: '0.75rem 0.9rem',
                  borderRadius: '12px',
                  background: 'var(--cy-elevated)',
                  border: '1px solid var(--cy-line)',
                }}
              >
                <div style={{ minInlineSize: 0 }}>
                  <div style={{ fontWeight: 700, fontSize: '0.92rem' }}>
                    {locale === 'ar' ? post.titleAr || post.titleEn : post.titleEn || post.titleAr}
                  </div>
                  <div className="cy-mono" style={{ fontSize: '0.75rem', color: 'var(--cy-sub)' }}>
                    {post.categoryId}
                  </div>
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', flexShrink: 0 }}>
                  {post.featured && (
                    <StatusBadge tone="brand">
                      {locale === 'ar' ? 'مميز' : 'Featured'}
                    </StatusBadge>
                  )}
                  <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
                    {formatDateTime(post.publishedAt, locale)}
                  </span>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* Recent Administrative Activity (Admin+ only) */}
      {isAdmin && (
        <section className="cy-card">
          <div className="cy-card-header">
            <div>
              <h3 className="cy-card-title">{strings.recentActivityTitle}</h3>
              <p className="cy-card-sub">{strings.recentActivitySub}</p>
            </div>
          </div>

          {loading && !stats ? (
            <SkeletonTable rows={4} />
          ) : !stats || stats.recentLogs.length === 0 ? (
            <EmptyState
              icon={Activity}
              title={strings.recentActivityEmptyTitle}
              description={strings.recentActivityEmptyDesc}
            />
          ) : (
            <DataTable
              caption={strings.recentActivityTitle}
              columns={logColumns}
              rows={stats.recentLogs}
              rowKey={(r) => r.id}
            />
          )}
        </section>
      )}
    </>
  );
}
