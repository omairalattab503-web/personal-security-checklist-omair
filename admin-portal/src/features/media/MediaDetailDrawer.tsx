import {
  AlertTriangle,
  Copy,
  Eye,
  Film,
  Image as ImageIcon,
  Lock,
  RefreshCw,
  Save,
  Trash2,
  X,
} from 'lucide-react';
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { ErrorBanner, StatusBadge } from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type {
  MediaAssetDetailResponse,
  MediaAssetItem,
} from '../../services/portalBackend';

function formatBytes(bytes: number): string {
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  if (bytes >= 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${bytes} B`;
}

function gcd(a: number, b: number): number {
  return b === 0 ? a : gcd(b, a % b);
}

function aspectRatioLabel(w: number, h: number): string {
  if (w <= 0 || h <= 0) return '—';
  const d = gcd(w, h);
  return `${Math.round(w / d)}:${Math.round(h / d)}`;
}

interface MediaDetailDrawerProps {
  mediaId: string;
  onClose: () => void;
  onPreview: (asset: MediaAssetItem) => void;
  onChanged: () => void;
}

export function MediaDetailDrawer({
  mediaId,
  onClose,
  onPreview,
  onChanged,
}: MediaDetailDrawerProps) {
  const { backend, hasRole } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const isAdmin = hasRole(['admin', 'super_admin']);

  const [detail, setDetail] = useState<MediaAssetDetailResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [fileName, setFileName] = useState('');
  const [altAr, setAltAr] = useState('');
  const [altEn, setAltEn] = useState('');
  const [saving, setSaving] = useState(false);
  const [deleteOpen, setDeleteOpen] = useState(false);

  useEffect(() => {
    let active = true;
    setLoading(true);
    setError(null);
    backend
      .getMediaAssetDetail(mediaId)
      .then((res) => {
        if (!active) return;
        setDetail(res);
        setFileName(res.asset.fileName);
        setAltAr(res.asset.altAr);
        setAltEn(res.asset.altEn);
      })
      .catch(() => {
        if (active) setError(strings.cms.toasts.genericError);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [backend, mediaId, strings.cms.toasts.genericError]);

  async function handleSaveMeta() {
    if (!detail) return;
    setSaving(true);
    setError(null);
    try {
      await backend.updateMediaMetadata({
        mediaId: detail.asset.id,
        fileName: fileName.trim() || detail.asset.id,
        altAr: altAr.trim(),
        altEn: altEn.trim(),
      });
      pushToast(strings.mediaLib.metaSavedToast, 'ok');
      onChanged();
      const refreshed = await backend.getMediaAssetDetail(detail.asset.id);
      setDetail(refreshed);
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    } finally {
      setSaving(false);
    }
  }

  async function handleDelete() {
    if (!detail) return;
    setError(null);
    try {
      const res = await backend.deleteMediaAsset(detail.asset.id);
      pushToast(
        res.status === 'deleted'
          ? strings.mediaLib.deletedToast
          : strings.mediaLib.deferredToast,
        res.status === 'deleted' ? 'ok' : 'warn',
      );
      onChanged();
      onClose();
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
      onChanged();
    } catch (err) {
      setError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    }
  }

  async function handleCopyPublicUrl() {
    const url =
      detail?.asset.deliveryUrls?.hero1200 ??
      detail?.asset.deliveryUrls?.streamUrl ??
      detail?.asset.deliveryUrls?.card800;
    if (!url) return;
    try {
      await navigator.clipboard.writeText(url);
      pushToast(strings.mediaLib.copiedToast, 'ok');
    } catch {
      pushToast(url, 'info');
    }
  }

  const asset = detail?.asset;
  const isPrivate = asset?.visibility === 'private';
  const isInUse = (detail?.referencingPosts.length ?? 0) > 0 || (asset?.referenceCount ?? 0) > 0;
  const thumb =
    !isPrivate && asset
      ? asset.deliveryUrls?.card800 ?? asset.deliveryUrls?.posterUrl ?? asset.deliveryUrls?.thumb400
      : null;

  return (
    <aside className="cy-media-drawer" aria-label={strings.mediaLib.detailTitle}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem' }}>
        <h3 className="cy-card-title">{strings.mediaLib.detailTitle}</h3>
        <button
          type="button"
          className="cy-icon-btn"
          aria-label={strings.close}
          onClick={onClose}
        >
          <X size={16} aria-hidden="true" />
        </button>
      </div>

      {error && <ErrorBanner message={error} />}

      {loading || !asset ? (
        <p style={{ color: 'var(--cy-sub)', fontSize: '0.86rem' }}>{strings.loading}</p>
      ) : (
        <>
          {/* Preview Box */}
          <button
            type="button"
            className="cy-media-thumb"
            style={{ borderRadius: '14px', border: '1px solid var(--cy-line)' }}
            onClick={() => onPreview(asset)}
          >
            {isPrivate ? (
              <div className="cy-media-private-veil">
                <Lock size={24} style={{ color: 'var(--cy-optional)' }} aria-hidden="true" />
                <span>{strings.mediaLib.privateLockedLabel}</span>
              </div>
            ) : thumb ? (
              <img
                src={thumb}
                loading="lazy"
                alt={asset.altAr || asset.altEn || asset.fileName}
              />
            ) : asset.resourceType === 'video' ? (
              <Film size={32} aria-hidden="true" />
            ) : (
              <ImageIcon size={32} aria-hidden="true" />
            )}
          </button>

          <div style={{ display: 'flex', gap: '0.45rem', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              style={{ flex: 1, minBlockSize: '36px', fontSize: '0.8rem' }}
              onClick={() => onPreview(asset)}
            >
              <Eye size={14} aria-hidden="true" />
              <span>{strings.mediaLib.previewBtn}</span>
            </button>

            {!isPrivate && asset.deliveryUrls && asset.status === 'ready' && (
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                style={{ flex: 1, minBlockSize: '36px', fontSize: '0.8rem' }}
                onClick={() => void handleCopyPublicUrl()}
              >
                <Copy size={14} aria-hidden="true" />
                <span>{strings.mediaLib.copyPublicUrl}</span>
              </button>
            )}
          </div>

          <div style={{ display: 'flex', gap: '0.4rem', flexWrap: 'wrap' }}>
            <StatusBadge tone={isPrivate ? 'warn' : 'ok'}>
              {isPrivate && <Lock size={11} aria-hidden="true" />}
              <span>{isPrivate ? strings.mediaLib.visPrivate : strings.mediaLib.visPublic}</span>
            </StatusBadge>
            <StatusBadge
              tone={
                asset.status === 'ready'
                  ? 'info'
                  : asset.status === 'cleanup_pending'
                    ? 'warn'
                    : 'muted'
              }
            >
              {asset.status === 'ready'
                ? strings.mediaLib.statusReady
                : asset.status === 'cleanup_pending'
                  ? strings.mediaLib.statusCleanup
                  : asset.status === 'deleting'
                    ? strings.mediaLib.statusDeleting
                    : strings.mediaLib.statusDeleted}
            </StatusBadge>
          </div>

          {/* Authoritative Metadata Key-Value Grid */}
          <dl className="cy-meta-kv">
            <dt>{strings.mediaLib.mediaId}</dt>
            <dd className="cy-mono">{asset.id}</dd>
            <dt>{strings.mediaLib.publicId}</dt>
            <dd className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
              {asset.cloudinaryPublicId}
            </dd>
            <dt>{strings.mediaLib.formatLabel}</dt>
            <dd className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
              {asset.format.toUpperCase()} / {asset.mimeType}
            </dd>
            <dt>{strings.mediaLib.sizeLabel}</dt>
            <dd className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
              {formatBytes(asset.bytes)}
            </dd>
            <dt>{strings.mediaLib.dimensionsLabel}</dt>
            <dd className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
              {asset.width}×{asset.height} ({aspectRatioLabel(asset.width, asset.height)})
            </dd>
            {asset.durationSec !== null && (
              <>
                <dt>{strings.mediaLib.durationLabel}</dt>
                <dd className="cy-mono" dir="ltr" style={{ unicodeBidi: 'isolate' }}>
                  {Math.round(asset.durationSec)}s
                </dd>
              </>
            )}
            <dt>{strings.mediaLib.ownerLabel}</dt>
            <dd>{asset.uploadedByDisplayName || asset.uploadedByUid || '—'}</dd>
            <dt>{strings.mediaLib.createdLabel}</dt>
            <dd>
              {asset.createdAt
                ? new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
                    dateStyle: 'medium',
                    timeStyle: 'short',
                  }).format(new Date(asset.createdAt))
                : '—'}
            </dd>
          </dl>

          {/* Safe Descriptive Metadata Editor */}
          {asset.status !== 'deleted' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.6rem', borderBlockStart: '1px solid var(--cy-line)', paddingBlockStart: '0.8rem' }}>
              <div className="cy-field">
                <label htmlFor="meta-filename" className="cy-label">
                  {strings.mediaLib.fileName}
                </label>
                <input
                  id="meta-filename"
                  className="cy-input"
                  value={fileName}
                  onChange={(e) => setFileName(e.target.value)}
                />
              </div>
              <div className="cy-field">
                <label htmlFor="meta-alt-ar" className="cy-label">
                  {strings.mediaLib.altArLabel}
                </label>
                <input
                  id="meta-alt-ar"
                  className="cy-input"
                  value={altAr}
                  onChange={(e) => setAltAr(e.target.value)}
                />
              </div>
              <div className="cy-field">
                <label htmlFor="meta-alt-en" className="cy-label">
                  {strings.mediaLib.altEnLabel}
                </label>
                <input
                  id="meta-alt-en"
                  dir="ltr"
                  className="cy-input"
                  value={altEn}
                  onChange={(e) => setAltEn(e.target.value)}
                />
              </div>
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                disabled={saving}
                onClick={() => void handleSaveMeta()}
              >
                <Save size={14} aria-hidden="true" />
                <span>{strings.mediaLib.saveMeta}</span>
              </button>
            </div>
          )}

          {/* Referencing Posts */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem', borderBlockStart: '1px solid var(--cy-line)', paddingBlockStart: '0.8rem' }}>
            <h4 style={{ fontSize: '0.84rem', fontWeight: 800 }}>
              {strings.mediaLib.referencingPosts} ({detail.referencingPosts.length})
            </h4>
            {detail.referencingPosts.length === 0 ? (
              <p style={{ fontSize: '0.8rem', color: 'var(--cy-sub)' }}>
                {strings.mediaLib.noReferences}
              </p>
            ) : (
              detail.referencingPosts.map((p) => (
                <Link
                  key={p.id}
                  to={`/posts/${p.id}`}
                  style={{
                    padding: '0.55rem 0.7rem',
                    borderRadius: '10px',
                    background: 'var(--cy-elevated)',
                    border: '1px solid var(--cy-line)',
                    textDecoration: 'none',
                    color: 'var(--cy-text)',
                    fontSize: '0.8rem',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '0.15rem',
                  }}
                >
                  <strong>{locale === 'ar' ? p.titleAr || p.titleEn : p.titleEn || p.titleAr}</strong>
                  <span className="cy-mono" style={{ fontSize: '0.7rem', color: 'var(--cy-sub)' }}>
                    {p.slug} · {p.status}
                  </span>
                </Link>
              ))
            )}
          </div>

          {/* Admin+ Actions: Retry Cleanup & Safe Two-Phase Delete */}
          {isAdmin && asset.status !== 'deleted' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '0.55rem', borderBlockStart: '1px solid var(--cy-line)', paddingBlockStart: '0.8rem' }}>
              {asset.status === 'cleanup_pending' && (
                <button
                  type="button"
                  className="cy-btn cy-btn-secondary"
                  onClick={() => void handleRetryCleanup()}
                >
                  <RefreshCw size={14} aria-hidden="true" />
                  <span>{strings.mediaLib.retryCleanup}</span>
                </button>
              )}

              {isInUse && (
                <div className="cy-banner cy-banner-warn" style={{ fontSize: '0.78rem' }}>
                  <AlertTriangle size={15} style={{ flexShrink: 0 }} aria-hidden="true" />
                  <span>{strings.mediaLib.deleteBlockedNote}</span>
                </div>
              )}

              <button
                type="button"
                className="cy-btn cy-btn-danger"
                disabled={isInUse}
                onClick={() => setDeleteOpen(true)}
              >
                <Trash2 size={14} aria-hidden="true" />
                <span>{strings.mediaLib.deleteAsset}</span>
              </button>
            </div>
          )}

          <ConfirmDialog
            open={deleteOpen}
            title={strings.mediaLib.deleteConfirmTitle}
            description={strings.mediaLib.deleteConfirmDesc}
            confirmLabel={strings.mediaLib.deleteAsset}
            cancelLabel={strings.cancel}
            destructive
            onCancel={() => setDeleteOpen(false)}
            onConfirm={() => {
              setDeleteOpen(false);
              void handleDelete();
            }}
          />
        </>
      )}
    </aside>
  );
}
