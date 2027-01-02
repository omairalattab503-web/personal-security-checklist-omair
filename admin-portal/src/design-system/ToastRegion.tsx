import { X } from 'lucide-react';
import { createContext, useCallback, useContext, useState, type ReactNode } from 'react';

export interface ToastItem {
  id: string;
  message: string;
  tone: 'info' | 'ok' | 'warn' | 'danger';
}

interface ToastContextValue {
  pushToast: (message: string, tone?: ToastItem['tone']) => void;
}

const ToastContext = createContext<ToastContextValue | null>(null);

export function ToastProvider({
  children,
  regionLabel = 'Notifications',
  closeLabel = 'Close notification',
}: {
  children: ReactNode;
  regionLabel?: string;
  closeLabel?: string;
}) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const pushToast = useCallback((message: string, tone: ToastItem['tone'] = 'info') => {
    const id = `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
    setToasts((prev) => [...prev.slice(-3), { id, message, tone }]);
    const nav = document as unknown as { ariaNotify?: (msg: string) => void };
    if (typeof nav.ariaNotify === 'function') {
      nav.ariaNotify(message);
    }
  }, []);

  const dismiss = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  return (
    <ToastContext.Provider value={{ pushToast }}>
      {children}
      <div
        role="region"
        aria-label={regionLabel}
        className="cy-toast-region"
      >
        <div className="cy-sr-only" aria-live="polite">
          {toasts[toasts.length - 1]?.message ?? ''}
        </div>
        {toasts.map((toast) => (
          <div key={toast.id} className="cy-toast">
            <span
              style={{
                borderInlineStart: `3px solid ${
                  toast.tone === 'ok'
                    ? 'var(--cy-essential)'
                    : toast.tone === 'warn'
                      ? 'var(--cy-optional)'
                      : toast.tone === 'danger'
                        ? 'var(--cy-advanced)'
                        : 'var(--cy-info)'
                }`,
                paddingInlineStart: '0.65rem',
              }}
            >
              {toast.message}
            </span>
            <button
              type="button"
              className="cy-btn-ghost"
              aria-label={closeLabel}
              onClick={() => dismiss(toast.id)}
              style={{
                padding: '0.25rem',
                borderRadius: '8px',
                display: 'inline-flex',
                border: 0,
                cursor: 'pointer',
              }}
            >
              <X size={16} aria-hidden="true" />
            </button>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}

export function useToast(): ToastContextValue {
  const ctx = useContext(ToastContext);
  if (!ctx) throw new Error('useToast must be used within ToastProvider');
  return ctx;
}
