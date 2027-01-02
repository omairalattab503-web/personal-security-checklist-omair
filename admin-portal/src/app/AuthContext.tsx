import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import type {
  AdminProfile,
  AdminRole,
  AuthUserSnapshot,
  PortalBackend,
} from '../services/portalBackend';

export type AuthStatus =
  | 'loading'
  | 'unauthenticated'
  | 'email_unverified'
  | 'unauthorized'
  | 'backend_unavailable'
  | 'session_expired'
  | 'authenticated';

function isBackendUnavailableError(err: unknown): boolean {
  if (!err || typeof err !== 'object') return false;
  const maybe = err as { code?: unknown; message?: unknown; name?: unknown };
  const code = typeof maybe.code === 'string' ? maybe.code.toLowerCase() : '';
  const msg = typeof maybe.message === 'string' ? maybe.message.toLowerCase() : '';
  if (
    code.includes('permission-denied') ||
    code.includes('unauthenticated') ||
    msg.includes('permission-denied') ||
    msg.includes('unauthorized') ||
    msg.includes('revoked') ||
    msg.includes('inactive')
  ) {
    return false;
  }
  return (
    code.includes('unavailable') ||
    code.includes('not-found') ||
    code.includes('deadline-exceeded') ||
    code.includes('internal') ||
    code.includes('network') ||
    maybe.name === 'TypeError' ||
    msg.includes('failed to fetch') ||
    msg.includes('unavailable') ||
    msg.includes('network')
  );
}

const DEFAULT_IDLE_TIMEOUT_MS = 30 * 60 * 1000; // 30 minutes
const DEFAULT_WARNING_BEFORE_MS = 2 * 60 * 1000; // 2 minutes warning

interface AuthContextValue {
  status: AuthStatus;
  user: AuthUserSnapshot | null;
  profile: AdminProfile | null;
  idleWarning: boolean;
  backend: PortalBackend;
  signIn: (email: string, password: string) => Promise<void>;
  sendPasswordReset: (email: string) => Promise<void>;
  signOut: () => Promise<void>;
  retryVerification: () => Promise<void>;
  dismissSessionExpired: () => void;
  resetIdleTimer: () => void;
  hasRole: (allowed: readonly AdminRole[]) => boolean;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({
  backend,
  children,
  idleTimeoutMs = DEFAULT_IDLE_TIMEOUT_MS,
  warningBeforeMs = DEFAULT_WARNING_BEFORE_MS,
}: {
  backend: PortalBackend;
  children: ReactNode;
  idleTimeoutMs?: number;
  warningBeforeMs?: number;
}) {
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [user, setUser] = useState<AuthUserSnapshot | null>(null);
  const [profile, setProfile] = useState<AdminProfile | null>(null);
  const [idleWarning, setIdleWarning] = useState(false);

  const expiredFlagRef = useRef(false);
  const warnTimerRef = useRef<number | null>(null);
  const expireTimerRef = useRef<number | null>(null);

  const clearTimers = useCallback(() => {
    if (warnTimerRef.current !== null) {
      window.clearTimeout(warnTimerRef.current);
      warnTimerRef.current = null;
    }
    if (expireTimerRef.current !== null) {
      window.clearTimeout(expireTimerRef.current);
      expireTimerRef.current = null;
    }
  }, []);

  const verifyStaffSession = useCallback(
    async (nextUser: AuthUserSnapshot | null) => {
      if (!nextUser) {
        setUser(null);
        setProfile(null);
        setIdleWarning(false);
        clearTimers();
        if (expiredFlagRef.current) {
          setStatus('session_expired');
        } else {
          setStatus('unauthenticated');
        }
        return;
      }

      setUser(nextUser);
      if (!nextUser.emailVerified) {
        setProfile(null);
        setStatus('email_unverified');
        return;
      }

      // Always verify role SERVER-SIDE via Cloud Functions v2 (never trust client state).
      try {
        await backend.refreshIdToken();
        const verified = await backend.getAdminProfile();
        setProfile(verified);
        expiredFlagRef.current = false;
        setStatus('authenticated');
      } catch (err) {
        setProfile(null);
        setStatus(
          isBackendUnavailableError(err) ? 'backend_unavailable' : 'unauthorized',
        );
      }
    },
    [backend, clearTimers],
  );

  useEffect(() => {
    const unsub = backend.subscribeAuthState((nextUser) => {
      void verifyStaffSession(nextUser);
    });
    return () => {
      unsub();
      clearTimers();
    };
  }, [backend, verifyStaffSession, clearTimers]);

  const expireSession = useCallback(async () => {
    clearTimers();
    setIdleWarning(false);
    expiredFlagRef.current = true;
    try {
      await backend.signOut();
    } catch {
      // Force UI lock regardless
    }
    setUser(null);
    setProfile(null);
    setStatus('session_expired');
  }, [backend, clearTimers]);

  const resetIdleTimer = useCallback(() => {
    if (status !== 'authenticated') return;
    clearTimers();
    setIdleWarning(false);
    const warnDelay = Math.max(0, idleTimeoutMs - warningBeforeMs);
    warnTimerRef.current = window.setTimeout(() => {
      setIdleWarning(true);
    }, warnDelay);
    expireTimerRef.current = window.setTimeout(() => {
      void expireSession();
    }, idleTimeoutMs);
  }, [status, idleTimeoutMs, warningBeforeMs, clearTimers, expireSession]);

  useEffect(() => {
    if (status !== 'authenticated') {
      clearTimers();
      setIdleWarning(false);
      return;
    }
    resetIdleTimer();
    const events: Array<keyof WindowEventMap> = [
      'pointerdown',
      'keydown',
      'focus',
      'scroll',
    ];
    const onActivity = () => resetIdleTimer();
    for (const ev of events) window.addEventListener(ev, onActivity, { passive: true });
    return () => {
      clearTimers();
      for (const ev of events) window.removeEventListener(ev, onActivity);
    };
  }, [status, resetIdleTimer, clearTimers]);

  const signIn = useCallback(
    async (email: string, password: string) => {
      expiredFlagRef.current = false;
      const signed = await backend.signInWithEmail(email, password);
      await verifyStaffSession(signed);
    },
    [backend, verifyStaffSession],
  );

  const sendPasswordReset = useCallback(
    async (email: string) => {
      await backend.sendPasswordReset(email);
    },
    [backend],
  );

  const signOut = useCallback(async () => {
    expiredFlagRef.current = false;
    clearTimers();
    setIdleWarning(false);
    await backend.signOut();
    setUser(null);
    setProfile(null);
    setStatus('unauthenticated');
  }, [backend, clearTimers]);

  const dismissSessionExpired = useCallback(() => {
    expiredFlagRef.current = false;
    setStatus('unauthenticated');
  }, []);

  const retryVerification = useCallback(async () => {
    setStatus('loading');
    await verifyStaffSession(user);
  }, [user, verifyStaffSession]);

  const hasRole = useCallback(
    (allowed: readonly AdminRole[]) => {
      if (status !== 'authenticated' || !profile) return false;
      return allowed.includes(profile.role);
    },
    [status, profile],
  );

  return (
    <AuthContext.Provider
      value={{
        status,
        user,
        profile,
        idleWarning,
        backend,
        signIn,
        sendPasswordReset,
        signOut,
        retryVerification,
        dismissSessionExpired,
        resetIdleTimer,
        hasRole,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
