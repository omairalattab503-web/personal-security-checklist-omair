import { act, render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { BrowserRouter } from 'react-router-dom';
import { describe, expect, it, vi } from 'vitest';
import { App } from '../App';
import { AuthProvider } from '../app/AuthContext';
import { ThemeProvider } from '../app/ThemeContext';
import { ToastProvider } from '../design-system/ToastRegion';
import { I18nProvider } from '../i18n/I18nContext';
import { AccessStatePage } from '../features/auth/UnauthorizedPage';
import { createMockBackend } from './mockBackend';

describe('Phase 04 M4 — Authentication, Protected Routes & RBAC', () => {
  it('renders login page for unauthenticated users with proper autofill semantics and zero signup links', async () => {
    const backend = createMockBackend({ initialUser: null });
    render(<App backend={backend} />);

    const emailInput = await screen.findByLabelText(/البريد الإلكتروني|Email address/i);
    const passwordInput = screen.getByLabelText(/^كلمة المرور$|^Password$/i);

    expect(emailInput).toHaveAttribute('type', 'email');
    expect(emailInput).toHaveAttribute('autocomplete', 'username');
    expect(passwordInput).toHaveAttribute('type', 'password');
    expect(passwordInput).toHaveAttribute('autocomplete', 'current-password');
    expect(screen.queryByRole('link', { name: /sign up|register|إنشاء حساب/i })).not.toBeInTheDocument();
  });

  it('shows error on invalid credentials and toggles password visibility', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: null,
      signInError: Object.assign(new Error('bad'), { code: 'auth/invalid-credential' }),
    });
    render(<App backend={backend} />);

    const emailInput = await screen.findByLabelText(/البريد الإلكتروني/i);
    const passwordInput = screen.getByLabelText(/^كلمة المرور$/i);
    await user.type(emailInput, 'staff@cyberelle.org');
    await user.type(passwordInput, 'wrongpass123');

    const toggleBtn = screen.getByRole('button', { name: /إظهار كلمة المرور/i });
    await user.click(toggleBtn);
    expect(passwordInput).toHaveAttribute('type', 'text');

    await user.click(screen.getByRole('button', { name: /^تسجيل الدخول$/i }));
    expect(await screen.findByRole('alert')).toHaveTextContent(/غير صحيحة/i);
  });

  it('blocks users whose email is not verified', async () => {
    const backend = createMockBackend({
      initialUser: {
        uid: 'u1',
        email: 'unverified@cyberelle.org',
        emailVerified: false,
        displayName: 'New User',
      },
    });
    render(<App backend={backend} />);
    expect(await screen.findByText(/تأكيد البريد الإلكتروني مطلوب/i)).toBeInTheDocument();
    expect(screen.queryByText(/لوحة التحكم/i)).not.toBeInTheDocument();
  });

  it('blocks authenticated users rejected by backend getAdminProfile RBAC check', async () => {
    const backend = createMockBackend({
      initialUser: {
        uid: 'u2',
        email: 'regular@cyberelle.org',
        emailVerified: true,
        displayName: 'Regular User',
      },
      profile: new Error('permission-denied'),
    });
    render(<App backend={backend} />);
    expect(await screen.findByText(/وصول غير مصرّح به/i)).toBeInTheDocument();
    expect(backend.statsSpy).not.toHaveBeenCalled();
  });

  it('filters sidebar navigation strictly by verified backend role and blocks direct URL escalation', async () => {
    window.history.replaceState({}, '', '/users-roles');
    const editorBackend = createMockBackend({
      initialUser: {
        uid: 'ed1',
        email: 'editor@cyberelle.org',
        emailVerified: true,
        displayName: 'Sara Editor',
      },
      profile: { uid: 'ed1', role: 'editor', displayName: 'Sara Editor' },
    });
    render(<App backend={editorBackend} />);

    // Direct URL access to /users-roles MUST render 403 block
    expect(await screen.findByText(/صلاحيات غير كافية \(403\)/i)).toBeInTheDocument();
    // Governance items hidden from editor sidebar
    expect(screen.queryByRole('link', { name: /المستخدمون والصلاحيات/i })).not.toBeInTheDocument();
    expect(screen.queryByRole('link', { name: /الإعدادات/i })).not.toBeInTheDocument();
    expect(screen.queryByRole('link', { name: /الإشعارات/i })).not.toBeInTheDocument();
    // Editorial items remain visible
    expect(screen.getByRole('link', { name: /المنشورات/i })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: /مكتبة الوسائط/i })).toBeInTheDocument();
  });

  it('shows all 9 navigation sections for super_admin and confirms sign out via dialog', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'sa1',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      profile: { uid: 'sa1', role: 'super_admin', displayName: 'Omair' },
    });
    render(<App backend={backend} />);

    await screen.findByText(/مرحبًا بعودتك/i);
    expect(screen.getAllByRole('link').length).toBe(10); // skip link + 9 nav items

    await user.click(screen.getByRole('button', { name: /تسجيل الخروج/i }));
    const dialog = screen.getByText(/تسجيل الخروج من بوابة الإدارة؟/i);
    expect(dialog).toBeInTheDocument();

    const confirmButtons = screen.getAllByRole('button', { name: /تسجيل الخروج/i });
    await user.click(confirmButtons[confirmButtons.length - 1]);
    await waitFor(() => expect(backend.signOutSpy).toHaveBeenCalledTimes(1));
  });

  it('warns before inactivity timeout and automatically signs out on expiration', async () => {
    vi.useFakeTimers();
    try {
      const backend = createMockBackend({
        initialUser: {
          uid: 'sa1',
          email: 'owner@cyberelle.org',
          emailVerified: true,
          displayName: 'Omair',
        },
        profile: { uid: 'sa1', role: 'super_admin', displayName: 'Omair' },
      });

      render(
        <ThemeProvider>
          <I18nProvider initialLocale="en">
            <ToastProvider>
              <AuthProvider backend={backend} idleTimeoutMs={5000} warningBeforeMs={2000}>
                <BrowserRouter>
                  <AccessStatePage mode="session_expired" />
                </BrowserRouter>
              </AuthProvider>
            </ToastProvider>
          </I18nProvider>
        </ThemeProvider>,
      );

      expect(screen.getByText(/Session Expired/i)).toBeInTheDocument();
      // Now mount real AuthProvider timer test cleanly
      vi.clearAllTimers();
      render(
        <ThemeProvider>
          <I18nProvider initialLocale="en">
            <ToastProvider>
              <AuthProvider backend={backend} idleTimeoutMs={4000} warningBeforeMs={1500}>
                <IdleProbe />
              </AuthProvider>
            </ToastProvider>
          </I18nProvider>
        </ThemeProvider>,
      );

      await act(async () => {
        await Promise.resolve();
        await Promise.resolve();
      });
      await act(async () => {
        vi.advanceTimersByTime(2600);
      });
      expect(screen.getByTestId('idle-warn')).toHaveTextContent('warn');

      await act(async () => {
        vi.advanceTimersByTime(2000);
      });
      expect(backend.signOutSpy).toHaveBeenCalledTimes(1);
      expect(screen.getByTestId('idle-status')).toHaveTextContent('session_expired');
    } finally {
      vi.useRealTimers();
    }
  });

  it('renders honest backend_unavailable state when Cloud Functions are undeployed or offline', async () => {
    const user = userEvent.setup();
    const backend = createMockBackend({
      initialUser: {
        uid: 'u3',
        email: 'owner@cyberelle.org',
        emailVerified: true,
        displayName: 'Omair',
      },
      profile: Object.assign(new Error('Service unavailable'), {
        code: 'functions/unavailable',
      }),
    });
    render(<App backend={backend} />);

    expect(
      await screen.findByText(/الخدمات الإدارية غير متاحة حاليًا|Administrative Services Unavailable/i),
    ).toBeInTheDocument();
    expect(screen.queryByText(/لوحة التحكم/i)).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: /إعادة المحاولة|Retry/i })).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: /تسجيل الخروج|Sign Out/i }));
    await waitFor(() => expect(backend.signOutSpy).toHaveBeenCalledTimes(1));
  });
});

import { useAuth } from '../app/AuthContext';
function IdleProbe() {
  const { status, idleWarning } = useAuth();
  return (
    <div>
      <span data-testid="idle-status">{status}</span>
      <span data-testid="idle-warn">{idleWarning ? 'warn' : 'ok'}</span>
    </div>
  );
}
