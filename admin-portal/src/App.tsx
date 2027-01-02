import {
  Activity,
  Bell,
  Image as ImageIcon,
  Lock,
  Settings,
  ShieldCheck,
} from 'lucide-react';
import { BrowserRouter, Link, Route, Routes } from 'react-router-dom';
import { AdminLayout } from './app/AdminLayout';
import { AuthProvider, useAuth } from './app/AuthContext';
import { ThemeProvider } from './app/ThemeContext';
import { EmptyState, SkeletonCard } from './design-system/States';
import { ToastProvider } from './design-system/ToastRegion';
import { LoginPage } from './features/auth/LoginPage';
import { AccessStatePage } from './features/auth/UnauthorizedPage';
import { CategoriesPage } from './features/categories/CategoriesPage';
import { DashboardPage } from './features/dashboard/DashboardPage';
import { MilestonePlaceholderPage } from './features/placeholders/MilestonePlaceholderPage';
import { PostEditorPage } from './features/posts/PostEditorPage';
import { PostsPage } from './features/posts/PostsPage';
import { TagsPage } from './features/tags/TagsPage';
import { I18nProvider, useI18n } from './i18n/I18nContext';
import type { AdminRole, PortalBackend } from './services/portalBackend';

function RoleGate({
  allowed,
  children,
}: {
  allowed: readonly AdminRole[];
  children: React.ReactNode;
}) {
  const { hasRole } = useAuth();
  const { strings } = useI18n();
  if (!hasRole(allowed)) {
    return (
      <section className="cy-card">
        <EmptyState
          icon={Lock}
          title={strings.forbiddenSectionTitle}
          description={strings.forbiddenSectionDesc}
          action={
            <Link to="/" className="cy-btn cy-btn-primary">
              {strings.backToDashboard}
            </Link>
          }
        />
      </section>
    );
  }
  return <>{children}</>;
}

function PortalRouter() {
  const { status } = useAuth();
  const { strings } = useI18n();

  if (status === 'loading') {
    return (
      <main
        style={{
          minBlockSize: '100vh',
          display: 'grid',
          placeItems: 'center',
          padding: '2rem',
        }}
      >
        <div style={{ inlineSize: 'min(420px, 100%)', display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
          <SkeletonCard height={64} />
          <SkeletonCard height={140} />
          <p style={{ textAlign: 'center', color: 'var(--cy-sub)', fontSize: '0.85rem' }}>
            {strings.loading}
          </p>
        </div>
      </main>
    );
  }

  if (status === 'unauthenticated') return <LoginPage />;
  if (status === 'email_unverified') return <AccessStatePage mode="email_unverified" />;
  if (status === 'unauthorized') return <AccessStatePage mode="unauthorized" />;
  if (status === 'session_expired') return <AccessStatePage mode="session_expired" />;

  return (
    <AdminLayout>
      <Routes>
        <Route path="/" element={<DashboardPage />} />
        <Route path="/posts" element={<PostsPage />} />
        <Route path="/posts/new" element={<PostEditorPage />} />
        <Route path="/posts/:postId" element={<PostEditorPage />} />
        <Route path="/categories" element={<CategoriesPage />} />
        <Route path="/tags" element={<TagsPage />} />
        <Route
          path="/media"
          element={<MilestonePlaceholderPage sectionKey="media" icon={ImageIcon} />}
        />
        <Route
          path="/notifications"
          element={
            <RoleGate allowed={['admin', 'super_admin']}>
              <MilestonePlaceholderPage sectionKey="notifications" icon={Bell} />
            </RoleGate>
          }
        />
        <Route
          path="/users-roles"
          element={
            <RoleGate allowed={['super_admin']}>
              <MilestonePlaceholderPage sectionKey="usersRoles" icon={ShieldCheck} />
            </RoleGate>
          }
        />
        <Route
          path="/activity-logs"
          element={
            <RoleGate allowed={['admin', 'super_admin']}>
              <MilestonePlaceholderPage sectionKey="activityLogs" icon={Activity} />
            </RoleGate>
          }
        />
        <Route
          path="/settings"
          element={
            <RoleGate allowed={['super_admin']}>
              <MilestonePlaceholderPage sectionKey="settings" icon={Settings} />
            </RoleGate>
          }
        />
        <Route path="*" element={<DashboardPage />} />
      </Routes>
    </AdminLayout>
  );
}

function ThemedShell({ backend }: { backend: PortalBackend }) {
  const { strings } = useI18n();
  return (
    <ToastProvider
      regionLabel={strings.notificationsRegion}
      closeLabel={strings.close}
    >
      <AuthProvider backend={backend}>
        <BrowserRouter>
          <PortalRouter />
        </BrowserRouter>
      </AuthProvider>
    </ToastProvider>
  );
}

export function App({ backend }: { backend: PortalBackend }) {
  return (
    <ThemeProvider>
      <I18nProvider>
        <ThemedShell backend={backend} />
      </I18nProvider>
    </ThemeProvider>
  );
}
