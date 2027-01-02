import {
  CheckCircle2,
  Eye,
  EyeOff,
  Languages,
  Lock,
  Moon,
  Shield,
  Sun,
} from 'lucide-react';
import { useState, type FormEvent } from 'react';
import { useAuth } from '../../app/AuthContext';
import { useTheme } from '../../app/ThemeContext';
import { CyberelleLogo } from '../../design-system/CyberelleLogo';
import { ErrorBanner } from '../../design-system/States';
import { useToast } from '../../design-system/ToastRegion';
import { useI18n } from '../../i18n/I18nContext';
import { normalizeAuthErrorCode } from '../../services/portalBackend';

export function LoginPage() {
  const { strings, toggleLocale } = useI18n();
  const { theme, toggleTheme } = useTheme();
  const { signIn, sendPasswordReset } = useAuth();
  const { pushToast } = useToast();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [resetMode, setResetMode] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      if (resetMode) {
        await sendPasswordReset(email);
        pushToast(strings.resetSentToast, 'ok');
        setResetMode(false);
      } else {
        await signIn(email, password);
      }
    } catch (err) {
      const code = normalizeAuthErrorCode(err);
      if (code.includes('network')) {
        setError(strings.networkAuthError);
      } else {
        setError(strings.invalidCredentials);
      }
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="cy-auth-page">
      {/* Signature Brand Panel (Desktop) */}
      <section className="cy-auth-brand-panel" aria-label={strings.appName}>
        <div>
          <CyberelleLogo size={38} adminLabel={strings.adminLabel} />
        </div>

        <div style={{ maxWidth: '480px', display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
          <span
            className="cy-badge cy-badge-brand"
            style={{ alignSelf: 'flex-start' }}
          >
            <Shield size={13} aria-hidden="true" />
            <span>{strings.tagline}</span>
          </span>
          <h1
            style={{
              fontSize: 'clamp(1.8rem, 2.7vw, 2.45rem)',
              fontWeight: 800,
              lineHeight: 1.22,
              color: 'var(--cy-text)',
            }}
          >
            {strings.brandPanelHeading}
          </h1>
          <p style={{ color: 'var(--cy-sub)', fontSize: '0.98rem', lineHeight: 1.7 }}>
            {strings.brandPanelBody}
          </p>
          <ul
            style={{
              listStyle: 'none',
              padding: 0,
              margin: '0.5rem 0 0',
              display: 'flex',
              flexDirection: 'column',
              gap: '0.65rem',
            }}
          >
            {strings.brandHighlights.map((item) => (
              <li
                key={item}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: '0.6rem',
                  fontSize: '0.9rem',
                  fontWeight: 600,
                  color: 'var(--cy-text)',
                }}
              >
                <CheckCircle2
                  size={18}
                  style={{ color: 'var(--cy-essential)', flexShrink: 0 }}
                  aria-hidden="true"
                />
                <span>{item}</span>
              </li>
            ))}
          </ul>
        </div>

        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: '0.5rem',
            color: 'var(--cy-sub)',
            fontSize: '0.8rem',
          }}
        >
          <Lock size={14} aria-hidden="true" />
          <span className="cy-mono">cyberelle-security · me-central1</span>
        </div>
      </section>

      {/* Sign-In Form Panel */}
      <main className="cy-auth-form-panel">
        <div className="cy-auth-controls">
          <button
            type="button"
            className="cy-btn cy-btn-secondary"
            onClick={toggleLocale}
            aria-label={strings.switchLanguage}
            style={{ minBlockSize: '36px', paddingInline: '0.7rem' }}
          >
            <Languages size={15} aria-hidden="true" />
            <span>{strings.otherLangShort}</span>
          </button>
          <button
            type="button"
            className="cy-icon-btn"
            onClick={toggleTheme}
            aria-label={theme === 'dark' ? strings.toggleThemeLight : strings.toggleThemeDark}
          >
            {theme === 'dark' ? <Sun size={17} aria-hidden="true" /> : <Moon size={17} aria-hidden="true" />}
          </button>
        </div>

        <div className="cy-card cy-auth-card" style={{ padding: '2rem' }}>
          <div style={{ marginBlockEnd: '1.5rem' }}>
            <div style={{ marginBlockEnd: '1rem' }}>
              <CyberelleLogo size={32} adminLabel={strings.adminLabel} />
            </div>
            <h2 style={{ fontSize: '1.35rem', fontWeight: 800, marginBlockEnd: '0.35rem' }}>
              {resetMode ? strings.forgotPasswordTitle : strings.loginTitle}
            </h2>
            <p style={{ color: 'var(--cy-sub)', fontSize: '0.875rem' }}>
              {resetMode ? strings.forgotPasswordDesc : strings.loginSubtitle}
            </p>
          </div>

          {error && (
            <div style={{ marginBlockEnd: '1rem' }}>
              <ErrorBanner message={error} />
            </div>
          )}

          <form
            onSubmit={handleSubmit}
            style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}
          >
            <div className="cy-field">
              <label htmlFor="admin-email" className="cy-label">
                {strings.emailLabel}
              </label>
              <input
                id="admin-email"
                name="email"
                type="email"
                autoComplete="username"
                spellCheck={false}
                enterKeyHint={resetMode ? 'done' : 'next'}
                required
                dir="ltr"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder={strings.emailPlaceholder}
                className="cy-input"
              />
            </div>

            {!resetMode && (
              <div className="cy-field">
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <label htmlFor="admin-password" className="cy-label">
                    {strings.passwordLabel}
                  </label>
                  <button
                    type="button"
                    className="cy-btn-ghost"
                    onClick={() => {
                      setError(null);
                      setResetMode(true);
                    }}
                    style={{
                      border: 0,
                      padding: '0.15rem 0.4rem',
                      fontSize: '0.78rem',
                      color: 'var(--cy-primary)',
                      fontWeight: 700,
                      cursor: 'pointer',
                      borderRadius: '6px',
                    }}
                  >
                    {strings.forgotPassword}
                  </button>
                </div>
                <div className="cy-input-wrap cy-input-wrap-ltr" dir="ltr">
                  <input
                    id="admin-password"
                    name="password"
                    type={showPassword ? 'text' : 'password'}
                    autoComplete="current-password"
                    enterKeyHint="done"
                    required
                    dir="ltr"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder={strings.passwordPlaceholder}
                    className="cy-input cy-input-with-end-btn"
                  />
                  <button
                    type="button"
                    className="cy-input-end-btn"
                    onClick={() => setShowPassword((s) => !s)}
                    aria-label={showPassword ? strings.hidePassword : strings.showPassword}
                    aria-pressed={showPassword}
                  >
                    {showPassword ? <EyeOff size={18} aria-hidden="true" /> : <Eye size={18} aria-hidden="true" />}
                  </button>
                </div>
              </div>
            )}

            <button
              type="submit"
              className="cy-btn cy-btn-primary"
              disabled={submitting}
              style={{ marginBlockStart: '0.35rem', minBlockSize: '46px' }}
            >
              {submitting
                ? strings.signingInBtn
                : resetMode
                  ? strings.sendResetLink
                  : strings.signInBtn}
            </button>

            {resetMode && (
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                onClick={() => {
                  setError(null);
                  setResetMode(false);
                }}
              >
                {strings.returnToLogin}
              </button>
            )}
          </form>

          <div
            className="cy-banner cy-banner-info"
            style={{ marginBlockStart: '1.25rem', fontSize: '0.8rem' }}
          >
            <Shield size={16} style={{ color: 'var(--cy-info)', flexShrink: 0, marginBlockStart: '2px' }} aria-hidden="true" />
            <span>{strings.noPublicSignupNotice}</span>
          </div>
        </div>
      </main>
    </div>
  );
}
