import { Clock, CloudOff, Languages, MailWarning, Moon, ShieldAlert, Sun } from 'lucide-react';
import { useAuth } from '../../app/AuthContext';
import { useTheme } from '../../app/ThemeContext';
import { CyberelleLogo } from '../../design-system/CyberelleLogo';
import { useI18n } from '../../i18n/I18nContext';

interface AccessStatePageProps {
  mode: 'unauthorized' | 'email_unverified' | 'session_expired' | 'backend_unavailable';
}

export function AccessStatePage({ mode }: AccessStatePageProps) {
  const { strings, toggleLocale } = useI18n();
  const { theme, toggleTheme } = useTheme();
  const { signOut, retryVerification, dismissSessionExpired, user } = useAuth();

  const config =
    mode === 'email_unverified'
      ? {
          icon: MailWarning,
          color: 'var(--cy-optional)',
          title: strings.emailUnverifiedTitle,
          desc: strings.emailUnverifiedDesc,
          cta: strings.signOutBtn,
          onAction: () => void signOut(),
          secondaryCta: null as string | null,
          onSecondary: null as (() => void) | null,
        }
      : mode === 'backend_unavailable'
        ? {
            icon: CloudOff,
            color: 'var(--cy-info)',
            title: strings.backendUnavailableTitle,
            desc: strings.backendUnavailableDesc,
            cta: strings.retry,
            onAction: () => void retryVerification(),
            secondaryCta: strings.signOutBtn,
            onSecondary: () => void signOut(),
          }
      : mode === 'session_expired'
        ? {
            icon: Clock,
            color: 'var(--cy-info)',
            title: strings.sessionExpiredTitle,
            desc: strings.sessionExpiredDesc,
            cta: strings.returnToLogin,
            onAction: dismissSessionExpired,
            secondaryCta: null as string | null,
            onSecondary: null as (() => void) | null,
          }
        : {
            icon: ShieldAlert,
            color: 'var(--cy-advanced)',
            title: strings.unauthorizedTitle,
            desc: strings.unauthorizedDesc,
            cta: strings.signOutBtn,
            onAction: () => void signOut(),
            secondaryCta: null as string | null,
            onSecondary: null as (() => void) | null,
          };

  const Icon = config.icon;

  return (
    <main className="cy-auth-form-panel" style={{ minBlockSize: '100vh' }}>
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

      <div className="cy-card cy-auth-card" style={{ textAlign: 'center', padding: '2.25rem 2rem' }}>
        <div style={{ display: 'flex', justifyContent: 'center', marginBlockEnd: '1.25rem' }}>
          <CyberelleLogo size={32} adminLabel={strings.adminLabel} />
        </div>
        <span
          style={{
            inlineSize: '60px',
            blockSize: '60px',
            borderRadius: '18px',
            background: `color-mix(in srgb, ${config.color} 15%, transparent)`,
            border: `1px solid color-mix(in srgb, ${config.color} 35%, transparent)`,
            color: config.color,
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            marginBlockEnd: '1rem',
          }}
        >
          <Icon size={28} aria-hidden="true" />
        </span>
        <h1 style={{ fontSize: '1.35rem', fontWeight: 800, marginBlockEnd: '0.5rem' }}>
          {config.title}
        </h1>
        <p style={{ color: 'var(--cy-sub)', fontSize: '0.9rem', lineHeight: 1.65 }}>
          {config.desc}
        </p>
        {user?.email && mode !== 'session_expired' && (
          <p className="cy-mono" style={{ marginBlockStart: '0.75rem', fontSize: '0.8rem', color: 'var(--cy-sub)' }}>
            {user.email}
          </p>
        )}
        <div style={{ marginBlockStart: '1.5rem', display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
          <button
            type="button"
            className="cy-btn cy-btn-primary"
            onClick={config.onAction}
            style={{ inlineSize: '100%' }}
          >
            {config.cta}
          </button>
          {config.secondaryCta && config.onSecondary && (
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={config.onSecondary}
              style={{ inlineSize: '100%' }}
            >
              {config.secondaryCta}
            </button>
          )}
        </div>
      </div>
    </main>
  );
}
