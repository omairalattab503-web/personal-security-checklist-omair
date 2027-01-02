import { Cloud, RefreshCw } from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import {
  EmptyState,
  SkeletonCard,
  StatusBadge,
} from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type { CloudinaryUsageSummary } from '../../services/portalBackend';

function formatBytes(bytes: number): string {
  if (bytes >= 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024 * 1024)).toFixed(2)} GB`;
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  if (bytes >= 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${bytes} B`;
}

export function CloudinaryUsageCard({ refreshKey = 0 }: { refreshKey?: number }) {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [usage, setUsage] = useState<CloudinaryUsageSummary | null>(null);
  const [loading, setLoading] = useState(true);
  const [unavailable, setUnavailable] = useState(false);

  const load = useCallback(async () => {
    if (!isAdmin) return;
    setLoading(true);
    setUnavailable(false);
    try {
      setUsage(await backend.getCloudinaryUsage());
    } catch {
      setUsage(null);
      setUnavailable(true);
    } finally {
      setLoading(false);
    }
  }, [backend, isAdmin]);

  useEffect(() => {
    void load();
  }, [load, refreshKey]);

  if (!isAdmin) return null;

  const remaining = usage
    ? Math.max(0, usage.creditsLimit - usage.creditsUsed)
    : 0;
  const formattedTime = usage?.fetchedAtIso
    ? new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
        timeStyle: 'short',
        dateStyle: 'short',
      }).format(new Date(usage.fetchedAtIso))
    : '';

  return (
    <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
      <div className="cy-card-header" style={{ marginBlockEnd: 0 }}>
        <div>
          <h3 className="cy-card-title">{strings.cloudinaryTitle}</h3>
          <p className="cy-card-sub">{strings.cloudinarySub}</p>
        </div>
        <div style={{ display: 'flex', gap: '0.5rem', alignItems: 'center', flexWrap: 'wrap' }}>
          {usage && (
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
          <button
            type="button"
            className="cy-icon-btn"
            aria-label={strings.refresh}
            onClick={() => void load()}
            disabled={loading}
          >
            <RefreshCw size={15} aria-hidden="true" />
          </button>
        </div>
      </div>

      {loading && !usage ? (
        <SkeletonCard height={78} />
      ) : unavailable || !usage ? (
        <EmptyState
          icon={Cloud}
          title={strings.cloudinaryTitle}
          description={strings.cloudinaryUnavailable}
        />
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', flexWrap: 'wrap', gap: '0.5rem' }}>
            <div style={{ display: 'flex', alignItems: 'baseline', gap: '0.65rem', flexWrap: 'wrap' }}>
              <strong className="cy-mono" style={{ fontSize: '1.1rem' }}>
                {strings.cloudinaryCredits(usage.creditsUsed, usage.creditsLimit)}
              </strong>
              <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)' }}>
                {strings.mediaLib.remainingCredits(remaining)}
              </span>
            </div>
            <span style={{ fontSize: '0.75rem', color: 'var(--cy-sub)' }}>
              {usage.cached ? strings.cloudinaryCached : strings.cloudinaryLive}
              {formattedTime ? ` · ${formattedTime}` : ''}
            </span>
          </div>

          <progress
            className="cy-progress"
            max={100}
            value={Math.min(100, Math.max(0, usage.percentUsed))}
            aria-label={strings.cloudinaryTitle}
            style={
              usage.alertLevel === 'critical'
                ? ({ '--cy-progress-fill': 'var(--cy-advanced)' } as React.CSSProperties)
                : usage.alertLevel === 'warning'
                  ? ({ '--cy-progress-fill': 'var(--cy-optional)' } as React.CSSProperties)
                  : undefined
            }
          />

          <div
            style={{
              display: 'grid',
              gridTemplateColumns: 'repeat(3, minmax(0, 1fr))',
              gap: '0.75rem',
              fontSize: '0.8rem',
            }}
          >
            <div>
              <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryStorage}</div>
              <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
                {formatBytes(usage.storageBytes)}
              </strong>
            </div>
            <div>
              <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryBandwidth}</div>
              <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
                {formatBytes(usage.bandwidthBytes)}
              </strong>
            </div>
            <div>
              <div style={{ color: 'var(--cy-sub)' }}>{strings.cloudinaryTransforms}</div>
              <strong className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
                {usage.transformations.toLocaleString()}
              </strong>
            </div>
          </div>
        </div>
      )}
    </section>
  );
}
