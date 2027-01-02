import { vi } from 'vitest';
import type {
  AdminProfile,
  AuthUserSnapshot,
  CategoryItem,
  CloudinaryUsageSummary,
  DashboardStats,
  PortalBackend,
  PostDetailResponse,
  PostFull,
  PostSavePayload,
  PostStatus,
  PostVersionEntry,
  RecentPostSummary,
  TagItem,
  VerifiedMediaItem,
} from '../services/portalBackend';

export function createMockBackend(overrides: {
  initialUser?: AuthUserSnapshot | null;
  profile?: AdminProfile | Error;
  stats?: DashboardStats | Error;
  recentPosts?: RecentPostSummary[];
  usage?: CloudinaryUsageSummary | Error;
  signInError?: Error;
  posts?: PostFull[];
  categories?: CategoryItem[];
  tags?: TagItem[];
  media?: VerifiedMediaItem[];
} = {}): PortalBackend & {
  emitAuth: (u: AuthUserSnapshot | null) => void;
  signInSpy: ReturnType<typeof vi.fn>;
  signOutSpy: ReturnType<typeof vi.fn>;
  statsSpy: ReturnType<typeof vi.fn>;
  createPostSpy: ReturnType<typeof vi.fn>;
  updatePostSpy: ReturnType<typeof vi.fn>;
  transitionSpy: ReturnType<typeof vi.fn>;
} {
  let listener: ((u: AuthUserSnapshot | null) => void) | null = null;
  let currentUser = overrides.initialUser ?? null;

  const categoriesState: CategoryItem[] = overrides.categories
    ? structuredClone(overrides.categories)
    : [
        {
          id: 'account-protection',
          slug: 'account-protection',
          nameAr: 'حماية الحسابات',
          nameEn: 'Account Protection',
          descriptionAr: 'كلمات المرور القوية والمصادقة الثنائية.',
          descriptionEn: 'Strong passwords and two-factor authentication.',
          iconKey: 'verified_user',
          accentColorKey: 'essential',
          sortOrder: 1,
          active: true,
          postCount: 1,
          createdAt: '2027-01-01T00:00:00.000Z',
          updatedAt: '2027-01-01T00:00:00.000Z',
        },
        {
          id: 'security-alerts',
          slug: 'security-alerts',
          nameAr: 'تنبيهات أمنية مهمة',
          nameEn: 'Important Security Alerts',
          descriptionAr: 'تحذيرات عاجلة وثغرات مؤثرة.',
          descriptionEn: 'Timely warnings and verified protection advisories.',
          iconKey: 'notifications_active',
          accentColorKey: 'advanced',
          sortOrder: 2,
          active: true,
          postCount: 1,
          createdAt: '2027-01-01T00:00:00.000Z',
          updatedAt: '2027-01-01T00:00:00.000Z',
        },
      ];

  const tagsState: TagItem[] = overrides.tags
    ? structuredClone(overrides.tags)
    : [
        {
          id: 'two-factor',
          slug: 'two-factor',
          nameAr: 'المصادقة الثنائية',
          nameEn: 'Two-Factor Auth',
          active: true,
          postCount: 1,
          createdAt: '2027-01-01T00:00:00.000Z',
          updatedAt: '2027-01-01T00:00:00.000Z',
        },
        {
          id: 'phishing',
          slug: 'phishing',
          nameAr: 'التصيّد',
          nameEn: 'Phishing',
          active: true,
          postCount: 0,
          createdAt: '2027-01-01T00:00:00.000Z',
          updatedAt: '2027-01-01T00:00:00.000Z',
        },
      ];

  const postsState: PostFull[] = overrides.posts
    ? structuredClone(overrides.posts)
    : [
        {
          id: 'post-1',
          slug: 'protect-accounts-2fa',
          contentType: 'article',
          alertSeverity: null,
          titleAr: 'كيف تحمين حساباتك بخطوتين',
          titleEn: 'Protect Your Accounts With 2FA',
          summaryAr: 'دليل عملي لتفعيل المصادقة الثنائية.',
          summaryEn: 'Practical guide to enabling two-factor authentication.',
          blocksAr: [
            { type: 'heading', level: 2, text: 'لماذا المصادقة الثنائية مهمة؟' },
            { type: 'paragraph', text: 'تضيف طبقة حماية قوية فوق كلمة المرور.' },
            { type: 'callout_warning', title: 'تنبيه', text: 'لا تشاركي رمز التحقق أبدًا.' },
          ],
          blocksEn: [
            { type: 'heading', level: 2, text: 'Why 2FA Matters' },
            { type: 'paragraph', text: 'Adds a strong protection layer beyond passwords.' },
            { type: 'callout_warning', title: 'Warning', text: 'Never share your OTP code.' },
          ],
          markdownAr: '',
          markdownEn: '',
          coverMediaId: null,
          coverUrls: null,
          galleryMediaIds: [],
          videoMediaId: null,
          videoDelivery: null,
          categoryId: 'account-protection',
          tagIds: ['two-factor'],
          authorUid: 'uid-staff',
          authorDisplayName: 'CYBERELLE Editorial',
          status: 'draft',
          visibility: 'public',
          featured: true,
          readingTimeMin: 2,
          seo: {},
          currentVersion: 2,
          lastReviewNote: null,
          scheduledAt: null,
          publishedAt: null,
          createdAt: '2027-01-01T10:00:00.000Z',
          updatedAt: '2027-01-01T18:00:00.000Z',
          updatedByUid: 'uid-staff',
        },
      ];

  const versionsByPost = new Map<string, PostVersionEntry[]>();
  for (const p of postsState) {
    versionsByPost.set(p.id, [
      {
        id: 'v0002',
        versionNumber: 2,
        changeType: 'edit',
        changeSummary: 'Expanded 2FA warning callout',
        actorUid: 'uid-staff',
        actorRole: 'super_admin',
        actorDisplayName: 'Omair Admin',
        status: p.status,
        createdAt: p.updatedAt,
        titleAr: p.titleAr,
        titleEn: p.titleEn,
      },
      {
        id: 'v0001',
        versionNumber: 1,
        changeType: 'create',
        changeSummary: 'Initial draft created',
        actorUid: 'uid-staff',
        actorRole: 'editor',
        actorDisplayName: 'Sara Editor',
        status: 'draft',
        createdAt: p.createdAt,
        titleAr: p.titleAr,
        titleEn: p.titleEn,
      },
    ]);
  }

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

  const createPostSpy = vi.fn(async (payload: PostSavePayload) => {
    const id = `post-${postsState.length + 1}`;
    const now = new Date().toISOString();
    const created: PostFull = {
      id,
      ...payload,
      markdownAr: '',
      markdownEn: '',
      coverUrls: null,
      videoDelivery: null,
      authorUid: 'uid-staff',
      status: 'draft',
      readingTimeMin: 1,
      currentVersion: 1,
      lastReviewNote: null,
      scheduledAt: null,
      publishedAt: null,
      createdAt: now,
      updatedAt: now,
      updatedByUid: 'uid-staff',
    };
    postsState.unshift(created);
    versionsByPost.set(id, [
      {
        id: 'v0001',
        versionNumber: 1,
        changeType: 'create',
        changeSummary: 'Initial draft created',
        actorUid: 'uid-staff',
        actorRole: 'super_admin',
        actorDisplayName: 'Omair Admin',
        status: 'draft',
        createdAt: now,
        titleAr: created.titleAr,
        titleEn: created.titleEn,
      },
    ]);
    return { postId: id, status: 'draft' as PostStatus, currentVersion: 1, readingTimeMin: 1 };
  });

  const updatePostSpy = vi.fn(
    async (
      postId: string,
      payload: PostSavePayload,
      opts?: { autosave?: boolean; changeSummary?: string },
    ) => {
      const idx = postsState.findIndex((p) => p.id === postId);
      if (idx === -1) throw new Error('not-found');
      const prev = postsState[idx];
      const nextVersion = opts?.autosave ? prev.currentVersion : prev.currentVersion + 1;
      const now = new Date().toISOString();
      postsState[idx] = {
        ...prev,
        ...payload,
        currentVersion: nextVersion,
        updatedAt: now,
      };
      if (!opts?.autosave) {
        const list = versionsByPost.get(postId) ?? [];
        list.unshift({
          id: `v${String(nextVersion).padStart(4, '0')}`,
          versionNumber: nextVersion,
          changeType: 'edit',
          changeSummary: opts?.changeSummary ?? 'Saved revision',
          actorUid: 'uid-staff',
          actorRole: 'super_admin',
          actorDisplayName: 'Omair Admin',
          status: prev.status,
          createdAt: now,
          titleAr: payload.titleAr,
          titleEn: payload.titleEn,
        });
        versionsByPost.set(postId, list);
      }
      return {
        postId,
        autosaved: Boolean(opts?.autosave),
        currentVersion: nextVersion,
        readingTimeMin: prev.readingTimeMin,
        updatedAtIso: now,
      };
    },
  );

  const transitionSpy = vi.fn(
    async (input: {
      postId: string;
      targetStatus: PostStatus;
      scheduledAtIso?: string;
      reviewNote?: string;
    }) => {
      const idx = postsState.findIndex((p) => p.id === input.postId);
      if (idx === -1) throw new Error('not-found');
      const prev = postsState[idx];
      const nextVersion = prev.currentVersion + 1;
      const now = new Date().toISOString();
      postsState[idx] = {
        ...prev,
        status: input.targetStatus,
        currentVersion: nextVersion,
        lastReviewNote: input.reviewNote ?? prev.lastReviewNote,
        scheduledAt: input.targetStatus === 'scheduled' ? input.scheduledAtIso ?? null : null,
        publishedAt: input.targetStatus === 'published' ? now : prev.publishedAt,
        updatedAt: now,
      };
      const list = versionsByPost.get(input.postId) ?? [];
      list.unshift({
        id: `v${String(nextVersion).padStart(4, '0')}`,
        versionNumber: nextVersion,
        changeType: 'transition',
        changeSummary: `${prev.status} -> ${input.targetStatus}`,
        actorUid: 'uid-staff',
        actorRole: 'super_admin',
        actorDisplayName: 'Omair Admin',
        status: input.targetStatus,
        createdAt: now,
        titleAr: prev.titleAr,
        titleEn: prev.titleEn,
      });
      versionsByPost.set(input.postId, list);
      return {
        postId: input.postId,
        fromStatus: prev.status,
        status: input.targetStatus,
        currentVersion: nextVersion,
        scheduledAtIso: input.scheduledAtIso ?? null,
      };
    },
  );

  return {
    emitAuth(u) {
      currentUser = u;
      listener?.(u);
    },
    signInSpy,
    signOutSpy,
    statsSpy,
    createPostSpy,
    updatePostSpy,
    transitionSpy,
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

    // M5 mocks
    async listPosts(filters = {}) {
      const term = filters.search?.trim().toLowerCase() ?? '';
      return postsState.filter((p) => {
        if (filters.status && p.status !== filters.status) return false;
        if (filters.contentType && p.contentType !== filters.contentType) return false;
        if (filters.categoryId && p.categoryId !== filters.categoryId) return false;
        if (filters.tagId && !p.tagIds.includes(filters.tagId)) return false;
        if (term) {
          const hay = `${p.titleAr} ${p.titleEn} ${p.slug}`.toLowerCase();
          if (!hay.includes(term)) return false;
        }
        return true;
      });
    },
    async getPostDetail(postId: string): Promise<PostDetailResponse> {
      const post = postsState.find((p) => p.id === postId);
      if (!post) throw new Error('not-found');
      return {
        post,
        versions: versionsByPost.get(postId) ?? [],
        auditLogs: [
          {
            id: 'audit-1',
            actorRole: 'super_admin',
            action: 'post.update',
            targetType: 'posts',
            targetId: postId,
            summary: `Updated post '${post.titleEn || post.titleAr}'`,
            createdAt: post.updatedAt,
          },
        ],
      };
    },
    createPost: createPostSpy,
    updatePost: updatePostSpy,
    transitionPostStatus: transitionSpy,
    async restorePostVersion(postId: string, versionNumber: number) {
      const p = postsState.find((x) => x.id === postId);
      if (!p) throw new Error('not-found');
      p.currentVersion += 1;
      const list = versionsByPost.get(postId) ?? [];
      list.unshift({
        id: `v${String(p.currentVersion).padStart(4, '0')}`,
        versionNumber: p.currentVersion,
        changeType: 'restore',
        changeSummary: `Restored content from v${versionNumber}`,
        actorUid: 'uid-staff',
        actorRole: 'super_admin',
        actorDisplayName: 'Omair Admin',
        status: p.status,
        createdAt: new Date().toISOString(),
        titleAr: p.titleAr,
        titleEn: p.titleEn,
      });
      versionsByPost.set(postId, list);
      return { postId, restoredFromVersion: versionNumber, currentVersion: p.currentVersion };
    },
    async deletePost(postId: string) {
      const idx = postsState.findIndex((x) => x.id === postId);
      if (idx >= 0) postsState.splice(idx, 1);
      return { postId, deleted: true };
    },
    async listCategories() {
      return [...categoriesState].sort((a, b) => a.sortOrder - b.sortOrder);
    },
    async seedInitialCategories() {
      return { createdCategories: 0, seededSettings: false };
    },
    async upsertCategory(input) {
      const id = input.categoryId ?? input.slug;
      const idx = categoriesState.findIndex((c) => c.id === id);
      const now = new Date().toISOString();
      if (idx >= 0) {
        categoriesState[idx] = { ...categoriesState[idx], ...input, id, updatedAt: now };
        return { categoryId: id, created: false };
      }
      categoriesState.push({
        ...input,
        id,
        postCount: 0,
        createdAt: now,
        updatedAt: now,
      });
      return { categoryId: id, created: true };
    },
    async toggleCategoryActive(categoryId, active) {
      const cat = categoriesState.find((c) => c.id === categoryId);
      if (cat) cat.active = active;
      return { categoryId, active };
    },
    async listTags() {
      return [...tagsState];
    },
    async upsertTag(input) {
      const id = input.tagId ?? input.slug;
      const idx = tagsState.findIndex((t) => t.id === id);
      const now = new Date().toISOString();
      if (idx >= 0) {
        tagsState[idx] = { ...tagsState[idx], ...input, id, updatedAt: now };
        return { tagId: id, created: false };
      }
      tagsState.push({ ...input, id, postCount: 0, createdAt: now, updatedAt: now });
      return { tagId: id, created: true };
    },
    async deleteTag(tagId) {
      const tag = tagsState.find((t) => t.id === tagId);
      if (tag && tag.postCount > 0) {
        throw Object.assign(
          new Error(`Cannot delete tag '${tagId}': still referenced by ${tag.postCount} post(s).`),
          { code: 'functions/failed-precondition' },
        );
      }
      const idx = tagsState.findIndex((t) => t.id === tagId);
      if (idx >= 0) tagsState.splice(idx, 1);
      return { tagId, deleted: true };
    },
    async listVerifiedMedia(resourceType) {
      const base = overrides.media ?? [];
      return resourceType ? base.filter((m) => m.resourceType === resourceType) : base;
    },
  };
}
