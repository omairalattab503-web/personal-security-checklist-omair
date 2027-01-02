import { Clock, Languages, LogOut, Menu, Moon, Sun, X } from 'lucide-react';
import { useEffect, useState, type ReactNode } from 'react';
import { NavLink, useLocation } from 'react-router-dom';
import { ConfirmDialog } from '../design-system/ConfirmDialog';
import { CyberelleLogo } from '../design-system/CyberelleLogo';
import { StatusBadge } from '../design-system/States';
import { useI18n } from '../i18n/I18nContext';
import { useAuth } from './AuthContext';
import { NAV_ITEMS, type NavGroupKey } from './navigation';
import { useTheme } from './ThemeContext';

export function AdminLayout({ children }: { children: ReactNode }) {
  const { strings, toggleLocale } = useI18n();
  const { theme, toggleTheme } = useTheme();
  const { profile, hasRole, signOut, idleWarning, resetIdleTimer } = useAuth();
  const location = useLocation();
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [confirmLogoutOpen, setConfirmLogoutOpen] = useState(false);

  useEffect(() => {
    setDrawerOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    if (!drawerOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setDrawerOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [drawerOpen]);

  const activeItem =
    NAV_ITEMS.find((i) =>
      i.path === '/' ? location.pathname === '/' : location.pathname.startsWith(i.path),
    ) ?? NAV_ITEMS[0];

  const groups: NavGroupKey[] = ['overview', 'content', 'governance'];
  const cleanParts = (profile?.displayName || 'CY')
    .replace(/^(م\.|د\.|Eng\.|Dr\.)\s*/i, '')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  const initials =
    cleanParts.length >= 2
      ? `${cleanParts[0][0]}${cleanParts[1][0]}`.toUpperCase()
      : (cleanParts[0] || 'CY').slice(0, 2).toUpperCase();

  return (
    <div className="cy-shell">
      <a href="#main-content" className="cy-sr-only">
        {strings.skipToContent}
      </a>

      <div
        className={`cy-sidebar-backdrop ${drawerOpen ? 'open' : ''}`}
        onClick={() => setDrawerOpen(false)}
        aria-hidden="true"
      />

      <aside
        className={`cy-sidebar ${drawerOpen ? 'open' : ''}`}
        aria-label={strings.portalTitle}
      >
        <div className="cy-sidebar-brand">
          <CyberelleLogo size={30} adminLabel={strings.adminLabel} />
          <button
            type="button"
            className="cy-icon-btn cy-mobile-menu-btn"
            aria-label={strings.closeMenu}
            onClick={() => setDrawerOpen(false)}
          >
            <X size={18} aria-hidden="true" />
          </button>
        </div>

        <nav aria-label={strings.portalTitle}>
          {groups.map((groupKey) => {
            const visibleItems = NAV_ITEMS.filter(
              (item) => item.group === groupKey && hasRole(item.allowedRoles),
            );
            if (visibleItems.length === 0) return null;
            return (
              <div key={groupKey}>
                <div className="cy-nav-group-label">{strings.navGroups[groupKey]}</div>
                {visibleItems.map((item) => {
                  const Icon = item.icon;
                  return (
                    <NavLink
                      key={item.id}
                      to={item.path}
                      end={item.path === '/'}
                      className={({ isActive }) =>
                        `cy-nav-item ${isActive ? 'active' : ''}`
                      }
                    >
                      <span className="cy-nav-item-main">
                        <Icon size={18} aria-hidden="true" />
                        <span className="cy-nav-item-label">
                          {strings.nav[item.id]}
                        </span>
                      </span>
                      {item.milestoneBadge && (
                        <span
                          className="cy-badge cy-badge-muted"
                          style={{ fontSize: '0.65rem', paddingInline: '0.45rem' }}
                        >
                          {item.milestoneBadge}
                        </span>
                      )}
                    </NavLink>
                  );
                })}
              </div>
            );
          })}
        </nav>

        <div className="cy-sidebar-footer">
          {profile && (
            <div className="cy-user-chip">
              <div className="cy-user-avatar" aria-hidden="true">
                {initials}
              </div>
              <div style={{ minInlineSize: 0, flex: 1 }}>
                <div
                  style={{
                    fontWeight: 700,
                    fontSize: '0.84rem',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                    whiteSpace: 'nowrap',
                  }}
                >
                  {profile.displayName}
                </div>
                <div style={{ marginBlockStart: '0.15rem' }}>
                  <StatusBadge
                    tone={
                      profile.role === 'super_admin'
                        ? 'brand'
                        : profile.role === 'admin'
                          ? 'info'
                          : 'muted'
                    }
                  >
                    {strings.roleLabels[profile.role]}
                  </StatusBadge>
                </div>
              </div>
            </div>
          )}
          <button
            type="button"
            className="cy-btn cy-btn-danger"
            onClick={() => setConfirmLogoutOpen(true)}
            style={{ inlineSize: '100%' }}
          >
            <LogOut size={16} aria-hidden="true" />
            <span>{strings.signOutBtn}</span>
          </button>
        </div>
      </aside>

      <div className="cy-main-col">
        <header className="cy-topbar">
          <div className="cy-topbar-start">
            <button
              type="button"
              className="cy-icon-btn cy-mobile-menu-btn"
              aria-label={strings.openMenu}
              aria-expanded={drawerOpen}
              onClick={() => setDrawerOpen(true)}
            >
              <Menu size={18} aria-hidden="true" />
            </button>
            <h1 style={{ fontSize: '1.15rem', fontWeight: 800, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
              {strings.nav[activeItem.id]}
            </h1>
          </div>

          <div className="cy-topbar-actions">
            <button
              type="button"
              className="cy-btn cy-btn-secondary"
              onClick={toggleLocale}
              aria-label={strings.switchLanguage}
              style={{ minBlockSize: '38px', paddingInline: '0.75rem' }}
            >
              <Languages size={16} aria-hidden="true" />
              <span>{strings.otherLangShort}</span>
            </button>
            <button
              type="button"
              className="cy-icon-btn"
              onClick={toggleTheme}
              aria-label={theme === 'dark' ? strings.toggleThemeLight : strings.toggleThemeDark}
            >
              {theme === 'dark' ? (
                <Sun size={18} aria-hidden="true" />
              ) : (
                <Moon size={18} aria-hidden="true" />
              )}
            </button>
          </div>
        </header>

        <main id="main-content" className="cy-content">
          {idleWarning && (
            <div className="cy-banner cy-banner-warn" role="alert">
              <Clock size={18} style={{ color: 'var(--cy-optional)', flexShrink: 0 }} aria-hidden="true" />
              <span style={{ flex: 1 }}>{strings.sessionWarning}</span>
              <button
                type="button"
                className="cy-btn cy-btn-secondary"
                onClick={resetIdleTimer}
                style={{ minBlockSize: '34px' }}
              >
                {strings.staySignedIn}
              </button>
            </div>
          )}
          {children}
        </main>
      </div>

      <ConfirmDialog
        open={confirmLogoutOpen}
        title={strings.signOutConfirmTitle}
        description={strings.signOutConfirmDesc}
        confirmLabel={strings.signOutBtn}
        cancelLabel={strings.cancel}
        destructive
        onCancel={() => setConfirmLogoutOpen(false)}
        onConfirm={() => {
          setConfirmLogoutOpen(false);
          void signOut();
        }}
      />
    </div>
  );
}
