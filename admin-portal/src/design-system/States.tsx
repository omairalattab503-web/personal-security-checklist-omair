import { AlertTriangle, RefreshCw, type LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';

export function SkeletonCard({ height = 112 }: { height?: number }) {
  return (
    <div
      className="cy-skeleton"
      style={{ blockSize: `${height}px`, inlineSize: '100%', borderRadius: 'var(--cy-radius-lg)' }}
      aria-hidden="true"
    />
  );
}

export function SkeletonTable({ rows = 4 }: { rows?: number }) {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '0.65rem' }} aria-hidden="true">
      {Array.from({ length: rows }).map((_, i) => (
        <div key={i} className="cy-skeleton" style={{ blockSize: '42px', inlineSize: '100%' }} />
      ))}
    </div>
  );
}

export function EmptyState({
  icon: Icon,
  title,
  description,
  action,
}: {
  icon: LucideIcon;
  title: string;
  description: string;
  action?: ReactNode;
}) {
  return (
    <div
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        textAlign: 'center',
        padding: '2.25rem 1.25rem',
        gap: '0.65rem',
      }}
    >
      <span
        style={{
          inlineSize: '52px',
          blockSize: '52px',
          borderRadius: '16px',
          background: 'var(--cy-tint)',
          border: '1px solid var(--cy-stroke)',
          color: 'var(--cy-primary)',
          display: 'inline-flex',
          alignItems: 'center',
          justifyContent: 'center',
        }}
      >
        <Icon size={24} aria-hidden="true" />
      </span>
      <h3 style={{ fontSize: '1rem', fontWeight: 700, color: 'var(--cy-text)' }}>{title}</h3>
      <p style={{ maxWidth: '42ch', color: 'var(--cy-sub)', fontSize: '0.875rem' }}>
        {description}
      </p>
      {action && <div style={{ marginBlockStart: '0.4rem' }}>{action}</div>}
    </div>
  );
}

export function ErrorBanner({
  message,
  retryLabel,
  onRetry,
}: {
  message: string;
  retryLabel?: string;
  onRetry?: () => void;
}) {
  return (
    <div className="cy-banner cy-banner-danger" role="alert">
      <AlertTriangle size={18} style={{ color: 'var(--cy-advanced)', flexShrink: 0, marginBlockStart: '2px' }} aria-hidden="true" />
      <div style={{ flex: 1, minInlineSize: 0 }}>{message}</div>
      {onRetry && retryLabel && (
        <button type="button" className="cy-btn cy-btn-secondary" onClick={onRetry} style={{ minBlockSize: '34px', paddingInline: '0.75rem' }}>
          <RefreshCw size={14} aria-hidden="true" />
          <span>{retryLabel}</span>
        </button>
      )}
    </div>
  );
}

export function StatusBadge({
  tone,
  children,
}: {
  tone: 'brand' | 'ok' | 'warn' | 'danger' | 'info' | 'muted';
  children: ReactNode;
}) {
  return <span className={`cy-badge cy-badge-${tone}`}>{children}</span>;
}
