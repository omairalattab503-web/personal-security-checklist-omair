import {
  Info,
  RefreshCw,
  Search,
  ShieldAlert,
  ShieldCheck,
  UserPlus,
} from 'lucide-react';
import { useCallback, useEffect, useState } from 'react';
import { useAuth } from '../../app/AuthContext';
import { ConfirmDialog } from '../../design-system/ConfirmDialog';
import { DataTable, type TableColumn } from '../../design-system/DataTable';
import {
  EmptyState,
  ErrorBanner,
  SkeletonTable,
  StatusBadge,
} from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import type { AdminRole, StaffMember } from '../../services/portalBackend';
import { RoleManagementDialog } from './RoleManagementDialog';

function formatDate(iso: string | null, locale: 'ar' | 'en'): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat(locale === 'ar' ? 'ar-YE' : 'en-US', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(d);
}

export function UsersRolesPage() {
  const { backend, profile } = useAuth();
  const { strings, locale } = useI18n();
  const { pushToast } = useToast();
  const uStrings = strings.governance.usersRoles;

  const [roles, setRoles] = useState<StaffMember[]>([]);
  const [summary, setSummary] = useState({
    total: 0,
    active: 0,
    revoked: 0,
    superAdmins: 0,
  });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState<AdminRole | ''>('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'revoked'>('all');

  const [dialogOpen, setDialogOpen] = useState(false);
  const [editingMember, setEditingMember] = useState<StaffMember | null>(null);
  const [revokeTarget, setRevokeTarget] = useState<StaffMember | null>(null);

  const loadDirectory = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await backend.listStaffDirectory({
        ...(roleFilter ? { role: roleFilter } : {}),
        status: statusFilter,
        ...(search.trim() ? { search: search.trim() } : {}),
      });
      setRoles(res.roles);
      setSummary(res.summary);
    } catch {
      setError(uStrings.loadError);
    } finally {
      setLoading(false);
    }
  }, [backend, roleFilter, statusFilter, search, uStrings.loadError]);

  useEffect(() => {
    const t = window.setTimeout(() => void loadDirectory(), 160);
    return () => window.clearTimeout(t);
  }, [loadDirectory]);

  const columns: TableColumn<StaffMember>[] = [
    {
      key: 'member',
      header: uStrings.cols.member,
      isRowHeader: true,
      render: (m) => {
        const isSelf = m.uid === profile?.uid;
        return (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', flexWrap: 'wrap' }}>
              <strong style={{ fontSize: '0.88rem' }}>{m.displayName || m.uid}</strong>
              {isSelf && (
                <StatusBadge tone="brand">{uStrings.selfGuardBadge}</StatusBadge>
              )}
            </div>
            <code className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }} dir="ltr">
              {m.uid}
            </code>
          </div>
        );
      },
    },
    {
      key: 'role',
      header: uStrings.cols.role,
      render: (m) => (
        <StatusBadge
          tone={
            m.role === 'super_admin'
              ? 'brand'
              : m.role === 'admin'
                ? 'info'
                : 'muted'
          }
        >
          {strings.roleLabels[m.role]}
        </StatusBadge>
      ),
    },
    {
      key: 'status',
      header: uStrings.cols.status,
      render: (m) => (
        <StatusBadge tone={m.active ? 'ok' : 'danger'}>
          {m.active ? uStrings.filters.active : uStrings.filters.revoked}
        </StatusBadge>
      ),
    },
    {
      key: 'lastActivity',
      header: uStrings.cols.lastActivity,
      render: (m) => (
        <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {formatDate(m.lastActivityAt, locale)}
        </span>
      ),
    },
    {
      key: 'assigned',
      header: uStrings.cols.assigned,
      render: (m) => (
        <span style={{ fontSize: '0.78rem', color: 'var(--cy-sub)', whiteSpace: 'nowrap' }}>
          {formatDate(m.createdAt, locale)}
        </span>
      ),
    },
    {
      key: 'actions',
      header: uStrings.cols.actions,
      render: (m) => {
        const isSelf = m.uid === profile?.uid;
        const isLastSuper =
          m.active && m.role === 'super_admin' && summary.superAdmins <= 1;
        const revokeDisabled = !m.active || isSelf || isLastSuper;
        const revokeReason = isSelf
          ? uStrings.selfRevokeHint
          : isLastSuper
            ? uStrings.lastSuperHint
            : undefined;
        return (
          <div style={{ display: 'inline-flex', gap: '0.4rem', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
              onClick={() => {
                setEditingMember(m);
                setDialogOpen(true);
              }}
            >
              {uStrings.changeRoleBtn}
            </button>
            {m.active && (
              <button
                type="button"
                className="cy-btn cy-btn-danger"
                style={{ minBlockSize: '32px', paddingInline: '0.65rem', fontSize: '0.78rem' }}
                disabled={revokeDisabled}
                title={revokeReason}
                onClick={() => setRevokeTarget(m)}
              >
                <ShieldAlert size={13} aria-hidden="true" />
                <span>{uStrings.revokeBtn}</span>
              </button>
            )}
          </div>
        );
      },
    },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
      <div className="cy-settings-banner">
        <Info size={16} aria-hidden="true" style={{ color: 'var(--cy-info)', flexShrink: 0 }} />
        <span>{uStrings.securityNote}</span>
      </div>

      <section className="cy-gov-stats" aria-label={uStrings.title}>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{uStrings.stats.total}</span>
          <span className="cy-gov-stat-val">{summary.total}</span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{uStrings.stats.active}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-essential)' }}>
            {summary.active}
          </span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{uStrings.stats.superAdmins}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-primary)' }}>
            {summary.superAdmins}
          </span>
        </div>
        <div className="cy-gov-stat">
          <span className="cy-gov-stat-label">{uStrings.stats.revoked}</span>
          <span className="cy-gov-stat-val" style={{ color: 'var(--cy-advanced)' }}>
            {summary.revoked}
          </span>
        </div>
      </section>

      <section className="cy-card" style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        <div className="cy-toolbar">
          <div className="cy-filters-row">
            <div className="cy-input-wrap" style={{ flex: '1 1 190px', maxInlineSize: '240px' }}>
              <input
                type="search"
                className="cy-input"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={uStrings.filters.search}
                aria-label={uStrings.filters.search}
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
              value={roleFilter}
              onChange={(e) => setRoleFilter(e.target.value as AdminRole | '')}
              aria-label={uStrings.filters.allRoles}
            >
              <option value="">{uStrings.filters.allRoles}</option>
              {(['super_admin', 'admin', 'editor'] as const).map((r) => (
                <option key={r} value={r}>
                  {strings.roleLabels[r]}
                </option>
              ))}
            </select>

            <select
              className="cy-select"
              value={statusFilter}
              onChange={(e) =>
                setStatusFilter(e.target.value as 'all' | 'active' | 'revoked')
              }
              aria-label={uStrings.filters.allStatuses}
            >
              <option value="all">{uStrings.filters.allStatuses}</option>
              <option value="active">{uStrings.filters.active}</option>
              <option value="revoked">{uStrings.filters.revoked}</option>
            </select>
          </div>

          <div style={{ display: 'flex', gap: '0.5rem' }}>
            <button
              type="button"
              className="cy-icon-btn"
              aria-label={strings.refresh}
              onClick={() => void loadDirectory()}
            >
              <RefreshCw size={15} aria-hidden="true" />
            </button>
            <button
              type="button"
              className="cy-btn cy-btn-primary"
              onClick={() => {
                setEditingMember(null);
                setDialogOpen(true);
              }}
            >
              <UserPlus size={16} aria-hidden="true" />
              <span>{uStrings.addStaffBtn}</span>
            </button>
          </div>
        </div>

        {error && (
          <ErrorBanner
            message={error}
            retryLabel={strings.retry}
            onRetry={() => void loadDirectory()}
          />
        )}

        {loading ? (
          <SkeletonTable rows={4} />
        ) : roles.length === 0 ? (
          <EmptyState
            icon={ShieldCheck}
            title={uStrings.emptyTitle}
            description={uStrings.emptyDesc}
          />
        ) : (
          <DataTable
            caption={uStrings.title}
            columns={columns}
            rows={roles}
            rowKey={(m) => m.uid}
          />
        )}
      </section>

      <RoleManagementDialog
        open={dialogOpen}
        editingMember={editingMember}
        onClose={() => setDialogOpen(false)}
        onSave={async (input) => {
          await backend.setAdminRole(input);
          pushToast(uStrings.roleSavedToast, 'ok');
          await loadDirectory();
        }}
      />

      <ConfirmDialog
        open={Boolean(revokeTarget)}
        destructive
        title={uStrings.revokeConfirmTitle}
        description={uStrings.revokeConfirmDesc(
          revokeTarget?.displayName || revokeTarget?.uid || '',
        )}
        confirmLabel={uStrings.revokeBtn}
        cancelLabel={strings.cancel}
        onCancel={() => setRevokeTarget(null)}
        onConfirm={() => {
          const target = revokeTarget;
          setRevokeTarget(null);
          if (!target) return;
          void backend
            .revokeAdminRole({ targetUid: target.uid })
            .then(() => {
              pushToast(uStrings.revokedToast, 'ok');
              return loadDirectory();
            })
            .catch((err) => {
              setError(err instanceof Error ? err.message : uStrings.loadError);
            });
        }}
      />
    </div>
  );
}
