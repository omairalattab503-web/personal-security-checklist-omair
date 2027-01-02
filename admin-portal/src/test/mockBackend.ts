import { vi } from 'vitest';
import type {
  AdminProfile,
  AuthUserSnapshot,
  CloudinaryUsageSummary,
  DashboardStats,
  PortalBackend,
  RecentPostSummary,
} from '../services/portalBackend';

export function createMockBackend(overrides: {
  initialUser?: AuthUserSnapshot | null;
  profile?: AdminProfile | Error;
  stats?: DashboardStats | Error;
  recentPosts?: RecentPostSummary[];
  usage?: CloudinaryUsageSummary | Error;
  signInError?: Error;
} = {}): PortalBackend & {
  emitAuth: (u: AuthUserSnapshot | null) => void;
  signInSpy: ReturnType<typeof vi.fn>;
  signOutSpy: ReturnType<typeof vi.fn>;
  statsSpy: ReturnType<typeof vi.fn>;
} {
  let listener: ((u: AuthUserSnapshot | null) => void) | null = null;
  let currentUser = overrides.initialUser ?? null;

  const defaultStats: DashboardStats = {
    usersCount: 42,
    postsPublished: 6,
    postsDraft: 3,
    postsInReview: 1,
    postsScheduled: 2,
    postsArchived: 1,
    mediaReadyCount: 14,
    categoriesCount: 10,
    tagsCount: 8,
    recentLogs: [
      {
        id: 'log-1',
        actorRole: 'super_admin',
        action: 'platform.seed',
        targetType: 'categories',
        targetId: 'defaults',
        summary: 'Seeded 10 categories (settings=true)',
        createdAt: '2027-01-02T01:00:00.000Z',
      },
    ],
  };

  const defaultUsage: CloudinaryUsageSummary = {
    creditsUsed: 4.2,
    creditsLimit: 25,
    percentUsed: 16.8,
    alertLevel: 'ok',
    storageBytes: 145 * 1024 * 1024,
    bandwidthBytes: 380 * 1024 * 1024,
    transformations: 640,
    planName: 'Free',
    cached: true,
    fetchedAtIso: '2027-01-02T01:00:00.000Z',
  };

  const signInSpy = vi.fn(async (email: string, _password: string) => {
    if (overrides.signInError) throw overrides.signInError;
    currentUser = overrides.initialUser ?? {
      uid: 'uid-staff',
      email,
      emailVerified: true,
      displayName: 'Staff User',
    };
    return currentUser;
  });

  const signOutSpy = vi.fn(async () => {
    currentUser = null;
    listener?.(null);
  });

  const statsSpy = vi.fn(async () => {
    if (overrides.stats instanceof Error) throw overrides.stats;
    return overrides.stats ?? defaultStats;
  });

  return {
    emitAuth(u) {
      currentUser = u;
      listener?.(u);
    },
    signInSpy,
    signOutSpy,
    statsSpy,
    subscribeAuthState(cb) {
      listener = cb;
      cb(currentUser);
      return () => {
        listener = null;
      };
    },
    signInWithEmail: signInSpy,
    sendPasswordReset: vi.fn(async () => {}),
    refreshIdToken: vi.fn(async () => {}),
    signOut: signOutSpy,
    async getAdminProfile() {
      if (overrides.profile instanceof Error) throw overrides.profile;
      return (
        overrides.profile ?? {
          uid: 'uid-staff',
          role: 'super_admin',
          displayName: 'Omair Admin',
        }
      );
    },
    getDashboardStats: statsSpy,
    async getRecentPublishedPosts() {
      return (
        overrides.recentPosts ?? [
          {
            id: 'post-1',
            titleAr: 'كيف تحمين حساباتك بخطوتين',
            titleEn: 'Protect Your Accounts With 2FA',
            categoryId: 'account-protection',
            publishedAt: '2027-01-01T18:00:00.000Z',
            featured: true,
          },
        ]
      );
    },
    async getCloudinaryUsage() {
      if (overrides.usage instanceof Error) throw overrides.usage;
      return overrides.usage ?? defaultUsage;
    },
  };
}
