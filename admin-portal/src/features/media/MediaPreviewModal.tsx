import { AlertTriangle, ExternalLink, Lock, RefreshCw, X } from 'lucide-react';
import { useCallback, useEffect, useId, useRef, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { ErrorBanner, StatusBadge } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type { MediaAssetItem } from '../../services/portalBackend';

interface MediaPreviewModalProps {
  asset: MediaAssetItem | null;
  onClose: () => void;
}

export function MediaPreviewModal({ asset, onClose }: MediaPreviewModalProps) {
  const { backend } = useAuth();
  const { strings } = useI18n();
  const dialogRef = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  const [signedUrl, setSignedUrl] = useState<string | null>(null);
  const [signedPoster, setSignedPoster] = useState<string | null>(null);
  const [loadingSigned, setLoadingSigned] = useState(false);
  const [signError, setSignError] = useState<string | null>(null);
  const [videoFailed, setVideoFailed] = useState(false);

  const loadSignedPreview = useCallback(async (target: MediaAssetItem) => {
    setLoadingSigned(true);
    setSignError(null);
    setVideoFailed(false);
    try {
      if (target.resourceType === 'video') {
        const [streamRes, posterRes] = await Promise.all([
          backend.getPrivateMediaUrl(target.id, 'videoStream'),
          backend.getPrivateMediaUrl(target.id, 'videoPoster').catch(() => null),
        ]);
        setSignedUrl(streamRes.url);
        setSignedPoster(posterRes?.url ?? null);
      } else {
        const res = await backend.getPrivateMediaUrl(target.id, 'hero1200');
        setSignedUrl(res.url);
        setSignedPoster(null);
      }
    } catch (err) {
      setSignedUrl(null);
      setSignedPoster(null);
      setSignError(err instanceof Error ? err.message : strings.cms.toasts.genericError);
    } finally {
      setLoadingSigned(false);
    }
  }, [backend, strings.cms.toasts.genericError]);

  useEffect(() => {
    const d = dialogRef.current;
    if (!d) return;
    if (asset && !d.open) {
      setVideoFailed(false);
      setSignedUrl(null);
      setSignedPoster(null);
      setSignError(null);
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
      if (asset.visibility === 'private' && asset.status === 'ready') {
        void loadSignedPreview(asset);
      }
    } else if (!asset && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [asset, loadSignedPreview]);

  if (!asset) {
    return <dialog ref={dialogRef} className="cy-dialog cy-dialog-xl" />;
  }

  const isPrivate = asset.visibility === 'private';
  const imgSrc = isPrivate
    ? signedUrl
    : asset.deliveryUrls?.hero1200 ?? asset.deliveryUrls?.card800 ?? null;
  const videoSrc = isPrivate
    ? signedUrl
    : asset.deliveryUrls?.streamUrl ?? null;
  const posterSrc = isPrivate
    ? signedPoster
    : asset.deliveryUrls?.posterUrl ?? null;

  return (
    <dialog
      ref={dialogRef}
      className="cy-dialog cy-dialog-xl"
      aria-labelledby={titleId}
      onClose={onClose}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem', marginBlockEnd: '0.85rem' }}>
        <div style={{ minInlineSize: 0 }}>
          <h2 id={titleId} style={{ fontSize: '1.05rem', fontWeight: 800, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
            {asset.fileName || asset.id}
          </h2>
          <div style={{ display: 'flex', gap: '0.45rem', alignItems: 'center', flexWrap: 'wrap', marginBlockStart: '0.2rem' }}>
            <StatusBadge tone={isPrivate ? 'warn' : 'ok'}>
              {isPrivate && <Lock size={11} aria-hidden="true" />}
              <span>{isPrivate ? strings.mediaLib.visPrivate : strings.mediaLib.visPublic}</span>
            </StatusBadge>
            <span className="cy-mono" style={{ fontSize: '0.74rem', color: 'var(--cy-sub)' }}>
              {asset.format.toUpperCase()} · {asset.width}×{asset.height}
              {asset.durationSec ? ` · ${Math.round(asset.durationSec)}s` : ''}
            </span>
          </div>
        </div>

        <div style={{ display: 'flex', gap: '0.45rem', flexShrink: 0 }}>
          {isPrivate && asset.status === 'ready' && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              style={{ minBlockSize: '34px', fontSize: '0.78rem' }}
              onClick={() => void loadSignedPreview(asset)}
              disabled={loadingSigned}
            >
              <RefreshCw size={14} aria-hidden="true" />
              <span>{strings.mediaLib.refreshSignedUrl}</span>
            </button>
          )}
          <button
            type="button"
            className="cy-icon-btn"
            aria-label={strings.close}
            onClick={() => dialogRef.current?.close('cancel')}
          >
            <X size={16} aria-hidden="true" />
          </button>
        </div>
      </div>

      {isPrivate && (
        <div className="cy-banner cy-banner-info" style={{ marginBlockEnd: '0.85rem', fontSize: '0.8rem' }}>
          <Lock size={15} aria-hidden="true" />
          <span>{strings.mediaLib.privatePreviewNote}</span>
        </div>
      )}

      {signError && <ErrorBanner message={signError} />}

      <div
        style={{
          borderRadius: '16px',
          background: 'var(--cy-surface)',
          border: '1px solid var(--cy-line)',
          minBlockSize: '260px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          overflow: 'hidden',
          padding: '0.5rem',
        }}
      >
        {loadingSigned ? (
          <span style={{ color: 'var(--cy-sub)', fontSize: '0.88rem' }}>{strings.loading}</span>
        ) : asset.resourceType === 'video' ? (
          videoFailed || !videoSrc ? (
            <div style={{ padding: '2rem', textAlign: 'center', display: 'flex', flexDirection: 'column', gap: '0.75rem', alignItems: 'center' }}>
              <AlertTriangle size={28} style={{ color: 'var(--cy-optional)' }} aria-hidden="true" />
              <p style={{ color: 'var(--cy-sub)', fontSize: '0.86rem', maxWidth: '460px' }}>
                {strings.mediaLib.videoCodecError}
              </p>
              {videoSrc && (
                <a
                  href={videoSrc}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="cy-btn cy-btn-secondary"
                >
                  <ExternalLink size={14} aria-hidden="true" />
                  <span>{strings.mediaLib.previewBtn}</span>
                </a>
              )}
            </div>
          ) : (
            <video
              controls
              preload="metadata"
              width={asset.width > 0 ? Math.min(asset.width, 1280) : 800}
              height={asset.height > 0 ? Math.min(asset.height, 720) : 450}
              poster={posterSrc ?? undefined}
              src={videoSrc}
              onError={() => setVideoFailed(true)}
              style={{ maxInlineSize: '100%', maxBlockSize: '60vh', borderRadius: '12px', background: '#000' }}
            />
          )
        ) : imgSrc ? (
          <img
            src={imgSrc}
            alt={asset.altAr || asset.altEn || asset.fileName || asset.id}
            style={{ maxInlineSize: '100%', maxBlockSize: '62vh', borderRadius: '12px', objectFit: 'contain' }}
          />
        ) : (
          <span style={{ color: 'var(--cy-sub)', fontSize: '0.86rem' }}>
            {strings.mediaLib.emptyTitle}
          </span>
        )}
      </div>

      <div className="cy-dialog-actions">
        <button
          type="button"
          autoFocus
          className="cy-btn cy-btn-secondary"
          onClick={() => dialogRef.current?.close('cancel')}
        >
          {strings.close}
        </button>
      </div>
    </dialog>
  );
}
