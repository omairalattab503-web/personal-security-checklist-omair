import { useEffect, useId, useRef } from 'react';

interface ConfirmDialogProps {
  open: boolean;
  title: string;
  description: string;
  confirmLabel: string;
  cancelLabel: string;
  destructive?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
}

/**
 * Accessible confirmation modal using the native `<dialog>` element
 * (per Modern Web Guidance: `showModal()`, no redundant `role="dialog"` /
 * `aria-modal`, `autofocus` on safe Cancel button, `returnValue` reset).
 */
export function ConfirmDialog({
  open,
  title,
  description,
  confirmLabel,
  cancelLabel,
  destructive = false,
  onConfirm,
  onCancel,
}: ConfirmDialogProps) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  useEffect(() => {
    const dialog = ref.current;
    if (!dialog) return;

    if (open && !dialog.open) {
      if (typeof dialog.showModal === 'function') {
        dialog.showModal();
      } else {
        dialog.setAttribute('open', '');
      }
    } else if (!open && dialog.open) {
      if (typeof dialog.close === 'function') {
        dialog.close('');
      } else {
        dialog.removeAttribute('open');
      }
    }
  }, [open]);

  return (
    <dialog
      ref={ref}
      className="cy-dialog"
      aria-labelledby={titleId}
      onClose={() => {
        const dialog = ref.current;
        if (!dialog) return;
        const val = dialog.returnValue;
        dialog.returnValue = '';
        if (val === 'confirm') {
          onConfirm();
        } else {
          onCancel();
        }
      }}
      onCancel={(e) => {
        e.preventDefault();
        onCancel();
      }}
    >
      <h1
        id={titleId}
        style={{ fontSize: '1.15rem', fontWeight: 800, marginBlockEnd: '0.5rem' }}
      >
        {title}
      </h1>
      <p style={{ color: 'var(--cy-sub)', fontSize: '0.9rem', lineHeight: 1.6 }}>
        {description}
      </p>
      <form method="dialog" className="cy-dialog-actions">
        <button
          type="button"
          autoFocus
          className="cy-btn cy-btn-secondary"
          onClick={() => ref.current?.close('cancel')}
        >
          {cancelLabel}
        </button>
        <button
          type="button"
          className={`cy-btn ${destructive ? 'cy-btn-danger-solid' : 'cy-btn-primary'}`}
          onClick={() => ref.current?.close('confirm')}
        >
          {confirmLabel}
        </button>
      </form>
    </dialog>
  );
}
