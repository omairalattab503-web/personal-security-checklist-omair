export type AdminRole = 'editor' | 'admin' | 'super_admin';

export interface AuthUserSnapshot {
  uid: string;
  email: string | null;
  emailVerified: boolean;
  displayName: string | null;
}

export interface AdminProfile {
  uid: string;
  role: AdminRole;
  displayName: string;
}

export interface ActivityLogEntry {
  id: string;
  actorRole: string;
  action: string;
  targetType: string;
  targetId: string;
  summary: string;
  createdAt: string | null;
}

export interface DashboardStats {
  usersCount: number;
  postsPublished: number;
  postsDraft: number;
  postsInReview: number;
  postsScheduled: number;
  postsArchived: number;
  mediaReadyCount: number;
  categoriesCount: number;
  tagsCount: number;
  recentLogs: ActivityLogEntry[];
}

export interface RecentPostSummary {
  id: string;
  titleAr: string;
  titleEn: string;
  categoryId: string;
  publishedAt: string | null;
  featured: boolean;
}

export interface CloudinaryUsageSummary {
  creditsUsed: number;
  creditsLimit: number;
  percentUsed: number;
  alertLevel: 'ok' | 'warning' | 'critical';
  storageBytes: number;
  bandwidthBytes: number;
  transformations: number;
  planName: string;
  cached: boolean;
  fetchedAtIso: string;
}

/**
 * Decoupled backend contract so React UI never duplicates RBAC/business logic
 * and stays 100% testable with deterministic mocks or live Firebase Emulators.
 */
export interface PortalBackend {
  subscribeAuthState(cb: (user: AuthUserSnapshot | null) => void): () => void;
  signInWithEmail(email: string, password: string): Promise<AuthUserSnapshot>;
  sendPasswordReset(email: string): Promise<void>;
  refreshIdToken(): Promise<void>;
  signOut(): Promise<void>;
  getAdminProfile(): Promise<AdminProfile>;
  getDashboardStats(): Promise<DashboardStats>;
  getRecentPublishedPosts(): Promise<RecentPostSummary[]>;
  getCloudinaryUsage(): Promise<CloudinaryUsageSummary>;
}

export function normalizeAuthErrorCode(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'code' in err) {
    return String((err as { code?: unknown }).code ?? '');
  }
  return '';
}
