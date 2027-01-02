import { Lock } from 'lucide-react';
import { Suspense, lazy } from 'react';
import { BrowserRouter, Link, Route, Routes } from 'react-router-dom';
import { AdminLayout } from './app/AdminLayout';
import { AuthProvider, useAuth } from './app/AuthContext';
import { ThemeProvider } from './app/ThemeContext';
import { EmptyState, SkeletonCard } from './design-system/States';
import { ToastProvider } from './design-system/ToastRegion';
import { LoginPage } from './features/auth/LoginPage';
import { AccessStatePage } from './features/auth/UnauthorizedPage';
import { I18nProvider, useI18n } from './i18n/I18nContext';
import type { AdminRole, PortalBackend } from './services/portalBackend';

// Route-level code splitting for faster initial Admin Portal load.
const DashboardPage = lazy(() =>
  import('./features/dashboard/DashboardPage').then((m) => ({ default: m.DashboardPage })),
);
const PostsPage = lazy(() =>
  import('./features/posts/PostsPage').then((m) => ({ default: m.PostsPage })),
);
const PostEditorPage = lazy(() =>
  import('./features/posts/PostEditorPage').then((m) => ({ default: m.PostEditorPage })),
);
const CategoriesPage = lazy(() =>
  import('./features/categories/CategoriesPage').then((m) => ({ default: m.CategoriesPage })),
);
const TagsPage = lazy(() =>
  import('./features/tags/TagsPage').then((m) => ({ default: m.TagsPage })),
);
const MediaLibraryPage = lazy(() =>
  import('./features/media/MediaLibraryPage').then((m) => ({ default: m.MediaLibraryPage })),
);
const NotificationsPage = lazy(() =>
  import('./features/notifications/NotificationsPage').then((m) => ({ default: m.NotificationsPage })),
);
const UsersRolesPage = lazy(() =>
  import('./features/users-roles/UsersRolesPage').then((m) => ({ default: m.UsersRolesPage })),
);
const ActivityLogsPage = lazy(() =>
  import('./features/activity-logs/ActivityLogsPage').then((m) => ({ default: m.ActivityLogsPage })),
);
const SettingsPage = lazy(() =>
  import('./features/settings/SettingsPage').then((m) => ({ default: m.SettingsPage })),
);

function RouteFallback() {
  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
      <SkeletonCard height={72} />
      <SkeletonCard height={200} />
    </div>
  );
}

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
  if (status === 'backend_unavailable') return <AccessStatePage mode="backend_unavailable" />;
  if (status === 'unauthorized') return <AccessStatePage mode="unauthorized" />;
  if (status === 'session_expired') return <AccessStatePage mode="session_expired" />;

  return (
    <AdminLayout>
      <Suspense fallback={<RouteFallback />}>
        <Routes>
          <Route path="/" element={<DashboardPage />} />
          <Route path="/posts" element={<PostsPage />} />
          <Route path="/posts/new" element={<PostEditorPage />} />
          <Route path="/posts/:postId" element={<PostEditorPage />} />
          <Route path="/categories" element={<CategoriesPage />} />
          <Route path="/tags" element={<TagsPage />} />
          <Route path="/media" element={<MediaLibraryPage />} />
          <Route
            path="/notifications"
            element={
              <RoleGate allowed={['admin', 'super_admin']}>
                <NotificationsPage />
              </RoleGate>
            }
          />
          <Route
            path="/users-roles"
            element={
              <RoleGate allowed={['super_admin']}>
                <UsersRolesPage />
              </RoleGate>
            }
          />
          <Route
            path="/activity-logs"
            element={
              <RoleGate allowed={['admin', 'super_admin']}>
                <ActivityLogsPage />
              </RoleGate>
            }
          />
          <Route
            path="/settings"
            element={
              <RoleGate allowed={['super_admin']}>
                <SettingsPage />
              </RoleGate>
            }
          />
          <Route path="*" element={<DashboardPage />} />
        </Routes>
      </Suspense>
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
