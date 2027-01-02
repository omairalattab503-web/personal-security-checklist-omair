import {
  AlertCircle,
  CheckCircle2,
  Lock,
  RotateCcw,
  ShieldCheck,
  UploadCloud,
  X,
} from 'lucide-react';
import { useEffect, useId, useRef, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { StatusBadge } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import { validateMediaFileBeforeUpload } from '../../services/mediaUpload';
import type { MediaVisibility } from '../../services/portalBackend';

interface UploadQueueItem {
  id: string;
  file: File;
  stage:
    | 'queued'
    | 'validating'
    | 'ticket'
    | 'uploading'
    | 'verifying'
    | 'done'
    | 'error'
    | 'cancelled';
  progress: number;
  error?: string;
  mediaId?: string;
  controller?: AbortController;
}

interface MediaUploadModalProps {
  open: boolean;
  onClose: () => void;
  onUploaded: () => void;
}

export function MediaUploadModal({
  open,
  onClose,
  onUploaded,
}: MediaUploadModalProps) {
  const { backend } = useAuth();
  const { strings } = useI18n();
  const m = strings.mediaLib.uploadModal;

  const dialogRef = useRef<HTMLDialogElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);
  const titleId = useId();

  const [dragging, setDragging] = useState(false);
  const [visibility, setVisibility] = useState<MediaVisibility>('public');
  const [altAr, setAltAr] = useState('');
  const [altEn, setAltEn] = useState('');
  const [queue, setQueue] = useState<UploadQueueItem[]>([]);
  const [uploadingAny, setUploadingAny] = useState(false);
  const [statusAnnouncement, setStatusAnnouncement] = useState('');

  useEffect(() => {
    const d = dialogRef.current;
    if (!d) return;
    if (open && !d.open) {
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
    } else if (!open && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [open]);

  function addFiles(files: FileList | null) {
    if (!files || files.length === 0) return;
    const next: UploadQueueItem[] = Array.from(files).map((file) => ({
      id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      file,
      stage: 'queued',
      progress: 0,
    }));
    setQueue((prev) => [...prev, ...next]);
  }

  function updateItem(id: string, patch: Partial<UploadQueueItem>) {
    setQueue((prev) => prev.map((it) => (it.id === id ? { ...it, ...patch } : it)));
  }

  async function processSingleItem(item: UploadQueueItem) {
    const controller = new AbortController();
    updateItem(item.id, {
      stage: 'validating',
      progress: 5,
      error: undefined,
      controller,
    });

    try {
      // 1) Client-side magic-byte & size pre-validation
      const check = await validateMediaFileBeforeUpload(item.file);
      if (!check.valid || !check.resourceType || !check.detectedMime) {
        const msg = check.errorCode ? m.errors[check.errorCode] : m.steps.error;
        updateItem(item.id, { stage: 'error', progress: 0, error: msg });
        return false;
      }

      // 2) Authenticated M3 signed upload ticket
      updateItem(item.id, { stage: 'ticket', progress: 15 });
      const ticket = await backend.createMediaUploadTicket({
        resourceType: check.resourceType,
        mimeType: check.detectedMime,
        declaredBytes: item.file.size,
        fileName: item.file.name,
        visibility,
        altAr: altAr.trim(),
        altEn: altEn.trim(),
      });

      // 3) Direct XHR upload to Cloudinary with real progress
      updateItem(item.id, { stage: 'uploading', progress: 20 });
      const uploaded = await backend.uploadBinaryToCloudinary(
        ticket,
        item.file,
        (pct) => {
          const scaled = 20 + Math.round(pct * 0.65);
          updateItem(item.id, { progress: scaled });
        },
        controller.signal,
      );

      // 4) Authoritative server-side metadata verification & persistence
      updateItem(item.id, { stage: 'verifying', progress: 92 });
      const finalized = await backend.finalizeMediaUpload({
        ticketId: ticket.ticketId,
        publicId: uploaded.publicId,
        version: uploaded.version,
        signature: uploaded.signature,
      });

      updateItem(item.id, {
        stage: 'done',
        progress: 100,
        mediaId: finalized.mediaId,
        controller: undefined,
      });
      setStatusAnnouncement(`${item.file.name}: ${m.steps.done}`);
      return true;
    } catch (err) {
      if (err instanceof DOMException && err.name === 'AbortError') {
        updateItem(item.id, { stage: 'cancelled', progress: 0, controller: undefined });
        return false;
      }
      const msg = err instanceof Error ? err.message : m.steps.error;
      updateItem(item.id, { stage: 'error', error: msg, controller: undefined });
      return false;
    }
  }

  async function runQueue(targetIds?: string[]) {
    const items = queue.filter((it) =>
      targetIds
        ? targetIds.includes(it.id)
        : it.stage === 'queued' || it.stage === 'error' || it.stage === 'cancelled',
    );
    if (items.length === 0) return;
    setUploadingAny(true);
    let anySucceeded = false;
    for (const item of items) {
      const ok = await processSingleItem(item);
      if (ok) anySucceeded = true;
    }
    setUploadingAny(false);
    if (anySucceeded) {
      onUploaded();
    }
  }

  const pendingCount = queue.filter(
    (q) => q.stage === 'queued' || q.stage === 'error' || q.stage === 'cancelled',
  ).length;

  return (
    <dialog
      ref={dialogRef}
      className="cy-dialog cy-dialog-lg"
      aria-labelledby={titleId}
      onClose={() => onClose()}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '0.75rem', marginBlockEnd: '1rem' }}>
        <div>
          <h2 id={titleId} style={{ fontSize: '1.15rem', fontWeight: 800 }}>
            {m.title}
          </h2>
          <p style={{ color: 'var(--cy-sub)', fontSize: '0.82rem', marginBlockStart: '0.2rem' }}>
            {m.sub}
          </p>
        </div>
        <button
          type="button"
          className="cy-icon-btn"
          aria-label={strings.close}
          onClick={() => dialogRef.current?.close('cancel')}
        >
          <X size={16} aria-hidden="true" />
        </button>
      </div>

      {/* Dropzone */}
      <div
        className={`cy-dropzone ${dragging ? 'dragging' : ''}`}
        onDragOver={(e) => {
          e.preventDefault();
          setDragging(true);
        }}
        onDragLeave={() => setDragging(false)}
        onDrop={(e) => {
          e.preventDefault();
          setDragging(false);
          addFiles(e.dataTransfer.files);
        }}
      >
        <UploadCloud size={32} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
        <strong style={{ fontSize: '0.94rem' }}>{m.dropTitle}</strong>
        <span style={{ color: 'var(--cy-sub)', fontSize: '0.78rem' }}>{m.dropHint}</span>
        <input
          ref={inputRef}
          type="file"
          multiple
          accept="image/jpeg,image/png,image/webp,image/avif,video/mp4,video/webm"
          className="cy-sr-only"
          aria-label={m.browseBtn}
          onChange={(e) => {
            addFiles(e.target.files);
            e.target.value = '';
          }}
        />
        <button
          type="button"
          className="cy-btn cy-btn-secondary"
          style={{ marginBlockStart: '0.35rem', minBlockSize: '36px' }}
          onClick={() => inputRef.current?.click()}
        >
          {m.browseBtn}
        </button>
      </div>

      {/* Visibility & Alt metadata */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', marginBlockStart: '1rem' }}>
        <div className="cy-field">
          <label htmlFor="upload-visibility" className="cy-label">
            {m.visibilityLabel}
          </label>
          <select
            id="upload-visibility"
            className="cy-select"
            value={visibility}
            disabled={uploadingAny}
            onChange={(e) => setVisibility(e.target.value as MediaVisibility)}
          >
            <option value="public">{strings.mediaLib.visPublic}</option>
            <option value="private">{strings.mediaLib.visPrivate}</option>
          </select>
          <span className="cy-field-hint" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem' }}>
            {visibility === 'private' ? (
              <Lock size={12} aria-hidden="true" />
            ) : (
              <ShieldCheck size={12} aria-hidden="true" />
            )}
            <span>
              {visibility === 'private' ? m.visibilityPrivateDesc : m.visibilityPublicDesc}
            </span>
          </span>
        </div>

        <div className="cy-form-grid-2">
          <div className="cy-field">
            <label htmlFor="upload-alt-ar" className="cy-label">
              {m.altArLabel}
            </label>
            <input
              id="upload-alt-ar"
              className="cy-input"
              value={altAr}
              disabled={uploadingAny}
              onChange={(e) => setAltAr(e.target.value)}
              maxLength={240}
            />
          </div>
          <div className="cy-field">
            <label htmlFor="upload-alt-en" className="cy-label">
              {m.altEnLabel}
            </label>
            <input
              id="upload-alt-en"
              dir="ltr"
              className="cy-input"
              value={altEn}
              disabled={uploadingAny}
              onChange={(e) => setAltEn(e.target.value)}
              maxLength={240}
            />
          </div>
        </div>
      </div>

      {/* Polite status region for upload progress announcements */}
      <div className="cy-sr-only" role="status" aria-live="polite">
        {statusAnnouncement}
      </div>

      {/* Upload Queue */}
      {queue.length > 0 && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.55rem', marginBlockStart: '1rem', maxBlockSize: '230px', overflowY: 'auto' }}>
          {queue.map((item) => (
            <div key={item.id} className="cy-upload-row">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.5rem' }}>
                <span className="cy-mono" style={{ fontSize: '0.8rem', fontWeight: 700, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                  {item.file.name}
                </span>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', flexShrink: 0 }}>
                  <StatusBadge
                    tone={
                      item.stage === 'done'
                        ? 'ok'
                        : item.stage === 'error'
                          ? 'danger'
                          : item.stage === 'cancelled'
                            ? 'muted'
                            : 'info'
                    }
                  >
                    {item.stage === 'done' && <CheckCircle2 size={11} aria-hidden="true" />}
                    {item.stage === 'error' && <AlertCircle size={11} aria-hidden="true" />}
                    <span>{m.steps[item.stage]}</span>
                  </StatusBadge>
                  {(item.stage === 'uploading' || item.stage === 'ticket') && (
                    <button
                      type="button"
                      className="cy-format-btn"
                      aria-label={m.cancelItem}
                      onClick={() => item.controller?.abort()}
                    >
                      <X size={13} aria-hidden="true" />
                    </button>
                  )}
                  {(item.stage === 'error' || item.stage === 'cancelled') && (
                    <button
                      type="button"
                      className="cy-format-btn"
                      aria-label={m.retryItem}
                      onClick={() => void runQueue([item.id])}
                    >
                      <RotateCcw size={13} aria-hidden="true" />
                    </button>
                  )}
                </div>
              </div>

              {(item.stage === 'validating' ||
                item.stage === 'ticket' ||
                item.stage === 'uploading' ||
                item.stage === 'verifying' ||
                item.stage === 'done') && (
                <progress
                  className="cy-progress"
                  max={100}
                  value={item.progress}
                  aria-label={item.file.name}
                />
              )}

              {item.error && (
                <span className="cy-field-error" role="alert">
                  {item.error}
                </span>
              )}
            </div>
          ))}
        </div>
      )}

      <div className="cy-dialog-actions">
        {queue.some((q) => q.stage === 'done') && (
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            style={{ marginInlineEnd: 'auto' }}
            onClick={() => setQueue((prev) => prev.filter((q) => q.stage !== 'done'))}
          >
            {m.clearDone}
          </button>
        )}
        <button
          type="button"
          autoFocus
          className="cy-btn cy-btn-secondary"
          onClick={() => dialogRef.current?.close('cancel')}
        >
          {strings.close}
        </button>
        <button
          type="button"
          className="cy-btn cy-btn-primary"
          disabled={uploadingAny || pendingCount === 0}
          onClick={() => void runQueue()}
        >
          <UploadCloud size={15} aria-hidden="true" />
          <span>{m.startUpload}</span>
        </button>
      </div>
    </dialog>
  );
}
