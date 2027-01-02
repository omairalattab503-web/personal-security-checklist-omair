import { ShieldCheck, X } from 'lucide-react';
import { useEffect, useId, useRef, useState } from 'react';
import { ErrorBanner } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type { AdminRole, StaffMember } from '../../services/portalBackend';

interface RoleManagementDialogProps {
  open: boolean;
  editingMember: StaffMember | null;
  onClose: () => void;
  onSave: (input: {
    targetUid: string;
    displayName: string;
    role: AdminRole;
  }) => Promise<void>;
}

export function RoleManagementDialog({
  open,
  editingMember,
  onClose,
  onSave,
}: RoleManagementDialogProps) {
  const { strings } = useI18n();
  const uStrings = strings.governance.usersRoles;
  const dialogRef = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  const [targetUid, setTargetUid] = useState('');
  const [displayName, setDisplayName] = useState('');
  const [role, setRole] = useState<AdminRole>('editor');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog) return;
    if (open && !dialog.open) {
      if (typeof dialog.showModal === 'function') dialog.showModal();
      else dialog.setAttribute('open', '');
    } else if (!open && dialog.open) {
      if (typeof dialog.close === 'function') dialog.close('');
      else dialog.removeAttribute('open');
    }
  }, [open]);

  useEffect(() => {
    if (!open) return;
    setError(null);
    if (editingMember) {
      setTargetUid(editingMember.uid);
      setDisplayName(editingMember.displayName);
      setRole(editingMember.role);
    } else {
      setTargetUid('');
      setDisplayName('');
      setRole('editor');
    }
  }, [open, editingMember]);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (!targetUid.trim() || !displayName.trim()) {
      setError(uStrings.emptyDesc);
      return;
    }
    setSaving(true);
    setError(null);
    try {
      await onSave({
        targetUid: targetUid.trim(),
        displayName: displayName.trim(),
        role,
      });
      onClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : uStrings.loadError);
    } finally {
      setSaving(false);
    }
  }

  return (
    <dialog
      ref={dialogRef}
      className="cy-dialog"
      aria-labelledby={titleId}
      onCancel={(e) => {
        e.preventDefault();
        onClose();
      }}
    >
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: '0.5rem',
          marginBlockEnd: '0.65rem',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
          <ShieldCheck size={20} style={{ color: 'var(--cy-primary)' }} aria-hidden="true" />
          <h2 id={titleId} style={{ fontSize: '1.1rem', fontWeight: 800 }}>
            {uStrings.dialogAssignTitle}
          </h2>
        </div>
        <button
          type="button"
          className="cy-icon-btn"
          aria-label={strings.close}
          onClick={onClose}
        >
          <X size={16} aria-hidden="true" />
        </button>
      </div>

      <p style={{ fontSize: '0.84rem', color: 'var(--cy-sub)', marginBlockEnd: '1rem' }}>
        {uStrings.dialogDesc}
      </p>

      {error && (
        <div style={{ marginBlockEnd: '0.85rem' }}>
          <ErrorBanner message={error} />
        </div>
      )}

      <form onSubmit={(e) => void handleSubmit(e)} style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
        <div className="cy-field">
          <label htmlFor="staff-uid" className="cy-label">
            {uStrings.uidLabel}
          </label>
          <input
            id="staff-uid"
            className="cy-input cy-mono"
            dir="ltr"
            required
            disabled={Boolean(editingMember)}
            value={targetUid}
            onChange={(e) => setTargetUid(e.target.value)}
          />
        </div>

        <div className="cy-field">
          <label htmlFor="staff-name" className="cy-label">
            {uStrings.displayNameLabel}
          </label>
          <input
            id="staff-name"
            className="cy-input"
            required
            maxLength={60}
            value={displayName}
            onChange={(e) => setDisplayName(e.target.value)}
          />
        </div>

        <div className="cy-field">
          <label htmlFor="staff-role" className="cy-label">
            {uStrings.roleLabel}
          </label>
          <select
            id="staff-role"
            className="cy-select"
            value={role}
            onChange={(e) => setRole(e.target.value as AdminRole)}
          >
            {(['editor', 'admin', 'super_admin'] as const).map((r) => (
              <option key={r} value={r}>
                {strings.roleLabels[r]}
              </option>
            ))}
          </select>
        </div>

        <div className="cy-dialog-actions">
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            disabled={saving}
            onClick={onClose}
          >
            {strings.cancel}
          </button>
          <button
            type="submit"
            className="cy-btn cy-btn-primary"
            disabled={saving}
          >
            {uStrings.saveRoleBtn}
          </button>
        </div>
      </form>
    </dialog>
  );
}
