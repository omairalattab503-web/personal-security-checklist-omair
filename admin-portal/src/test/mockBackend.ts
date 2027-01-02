import { vi } from 'vitest';
import type {
  AdminProfile,
  AdminRole,
  AuditLogFullEntry,
  AuthUserSnapshot,
  CategoryItem,
  CloudinaryUsageSummary,
  DashboardStats,
  MediaAssetItem,
  NotificationItem,
  NotificationTopic,
  PlatformSettingsResponse,
  PortalBackend,
  PostDetailResponse,
  PostFull,
  PostSavePayload,
  PostStatus,
  PostVersionEntry,
  RecentPostSummary,
  StaffMember,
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
  mediaAssets?: MediaAssetItem[];
  failUploadOnce?: boolean;
} = {}): PortalBackend & {
  emitAuth: (u: AuthUserSnapshot | null) => void;
  signInSpy: ReturnType<typeof vi.fn>;
  signOutSpy: ReturnType<typeof vi.fn>;
  statsSpy: ReturnType<typeof vi.fn>;
  createPostSpy: ReturnType<typeof vi.fn>;
  updatePostSpy: ReturnType<typeof vi.fn>;
  transitionSpy: ReturnType<typeof vi.fn>;
  ticketSpy: ReturnType<typeof vi.fn>;
  finalizeSpy: ReturnType<typeof vi.fn>;
  privateUrlSpy: ReturnType<typeof vi.fn>;
  deleteMediaSpy: ReturnType<typeof vi.fn>;
  bulkDeleteSpy: ReturnType<typeof vi.fn>;
  retryCleanupSpy: ReturnType<typeof vi.fn>;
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

  let shouldFailUpload = Boolean(overrides.failUploadOnce);
  const mockNotifications: NotificationItem[] = structuredClone(DEFAULT_MOCK_NOTIFICATIONS);
  const mockStaff: StaffMember[] = structuredClone(DEFAULT_MOCK_STAFF);
  const mockLogs: AuditLogFullEntry[] = structuredClone(DEFAULT_MOCK_LOGS);
  const mockSettings: PlatformSettingsResponse = structuredClone(DEFAULT_MOCK_SETTINGS);
  const mediaState: MediaAssetItem[] = overrides.mediaAssets
    ? structuredClone(overrides.mediaAssets)
    : [
        {
          id: 'med-img-1',
          fileName: 'hero-2fa-guide.webp',
          cloudinaryPublicId: 'cyberelle/public/images/hero_2fa_guide',
          resourceType: 'image',
          visibility: 'public',
          format: 'webp',
          mimeType: 'image/webp',
          bytes: 340_000,
          width: 1200,
          height: 675,
          durationSec: null,
          altAr: 'صورة غلاف دليل المصادقة الثنائية',
          altEn: 'Two-factor authentication guide cover',
          status: 'ready',
          deliveryUrls: {
            thumb400: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_400/cyberelle/public/images/hero_2fa_guide',
            card800: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/hero_2fa_guide',
            hero1200: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_1200/cyberelle/public/images/hero_2fa_guide',
          },
          referenceCount: 1,
          referencedByPostIds: ['post-1'],
          uploadedByUid: 'uid-staff',
          uploadedByDisplayName: 'Omair Admin',
          createdAt: '2027-01-02T01:00:00.000Z',
          updatedAt: '2027-01-02T01:00:00.000Z',
        },
        {
          id: 'med-vid-2',
          fileName: 'phishing-awareness.mp4',
          cloudinaryPublicId: 'cyberelle/public/videos/phishing_awareness',
          resourceType: 'video',
          visibility: 'public',
          format: 'mp4',
          mimeType: 'video/mp4',
          bytes: 9_400_000,
          width: 1280,
          height: 720,
          durationSec: 54,
          altAr: 'فيديو كشف التصيّد',
          altEn: 'Phishing defense clip',
          status: 'ready',
          deliveryUrls: {
            posterUrl: 'https://res.cloudinary.com/un4xuu8y/video/upload/so_0,f_auto,q_auto,c_limit,w_800/cyberelle/public/videos/phishing_awareness.jpg',
            streamUrl: 'https://res.cloudinary.com/un4xuu8y/video/upload/f_auto,q_auto:good,vc_auto,w_1280/cyberelle/public/videos/phishing_awareness',
          },
          referenceCount: 0,
          referencedByPostIds: [],
          uploadedByUid: 'uid-staff',
          uploadedByDisplayName: 'Sara Editor',
          createdAt: '2027-01-01T18:00:00.000Z',
          updatedAt: '2027-01-01T18:00:00.000Z',
        },
        {
          id: 'med-priv-3',
          fileName: 'internal-architecture.png',
          cloudinaryPublicId: 'cyberelle/private/images/internal_arch',
          resourceType: 'image',
          visibility: 'private',
          format: 'png',
          mimeType: 'image/png',
          bytes: 620_000,
          width: 1400,
          height: 900,
          durationSec: null,
          altAr: 'مخطط داخلي سري',
          altEn: 'Internal security diagram',
          status: 'ready',
          deliveryUrls: null,
          referenceCount: 0,
          referencedByPostIds: [],
          uploadedByUid: 'uid-staff',
          uploadedByDisplayName: 'Omair Admin',
          createdAt: '2027-01-01T12:00:00.000Z',
          updatedAt: '2027-01-01T12:00:00.000Z',
        },
        {
          id: 'med-clean-4',
          fileName: 'old-draft-banner.jpg',
          cloudinaryPublicId: 'cyberelle/public/images/old_draft_banner',
          resourceType: 'image',
          visibility: 'public',
          format: 'jpg',
          mimeType: 'image/jpeg',
          bytes: 410_000,
          width: 1000,
          height: 600,
          durationSec: null,
          altAr: 'بنر قديم',
          altEn: 'Old banner',
          status: 'cleanup_pending',
          deliveryUrls: null,
          referenceCount: 0,
          referencedByPostIds: [],
          uploadedByUid: 'uid-staff',
          uploadedByDisplayName: 'Omair Admin',
          createdAt: '2026-12-30T10:00:00.000Z',
          updatedAt: '2026-12-31T08:00:00.000Z',
        },
      ];

  const ticketSpy = vi.fn(async (input) => ({
    ticketId: `ticket-${Date.now()}`,
    cloudName: 'un4xuu8y',
    apiKey: 'mock-public-key',
    uploadUrl: `https://api.cloudinary.com/v1_1/un4xuu8y/${input.resourceType}/upload`,
    timestamp: 1700000000,
    signature: 'mock_ticket_sig',
    signedParams: {
      asset_folder: `cyberelle/${input.visibility}/${input.resourceType}s`,
      context: `ticket=t1|uid=uid-staff`,
      overwrite: 'false' as const,
      timestamp: 1700000000,
      type: input.visibility === 'private' ? ('authenticated' as const) : ('upload' as const),
      upload_preset: 'cyberelle_media',
    },
    expiresAtIso: new Date(Date.now() + 600_000).toISOString(),
  }));

  const finalizeSpy = vi.fn(async (input) => {
    const newId = `med-up-${mediaState.length + 1}`;
    const item: MediaAssetItem = {
      id: newId,
      fileName: 'uploaded-asset.webp',
      cloudinaryPublicId: input.publicId,
      resourceType: 'image',
      visibility: 'public',
      format: 'webp',
      mimeType: 'image/webp',
      bytes: 120_000,
      width: 1200,
      height: 675,
      durationSec: null,
      altAr: '',
      altEn: '',
      status: 'ready',
      deliveryUrls: {
        thumb400: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_400/mock',
        card800: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/mock',
        hero1200: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_1200/mock',
      },
      referenceCount: 0,
      referencedByPostIds: [],
      uploadedByUid: 'uid-staff',
      uploadedByDisplayName: 'Omair Admin',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    };
    mediaState.unshift(item);
    return {
      mediaId: newId,
      resourceType: 'image' as const,
      visibility: 'public' as const,
      deliveryUrls: item.deliveryUrls,
    };
  });

  const privateUrlSpy = vi.fn(async (mediaId: string, variant = 'hero1200') => ({
    mediaId,
    url: `https://res.cloudinary.com/un4xuu8y/image/authenticated/s--Ab12Cd34--/${variant}/${mediaId}`,
  }));

  const deleteMediaSpy = vi.fn(async (mediaId: string) => {
    const asset = mediaState.find((m) => m.id === mediaId);
    if (!asset) throw new Error('not-found');
    if (asset.referenceCount > 0) {
      throw Object.assign(
        new Error(`Cannot delete media asset: referenced by ${asset.referenceCount} post(s).`),
        { code: 'functions/failed-precondition' },
      );
    }
    asset.status = 'deleted';
    return { mediaId, status: 'deleted' as const };
  });

  const bulkDeleteSpy = vi.fn(async (mediaIds: string[]) => {
    const deleted: string[] = [];
    const cleanupPending: string[] = [];
    const blockedInUse: Array<{ mediaId: string; message: string }> = [];
    const failed: Array<{ mediaId: string; message: string }> = [];
    for (const id of mediaIds) {
      const a = mediaState.find((m) => m.id === id);
      if (!a) {
        failed.push({ mediaId: id, message: 'Not found' });
      } else if (a.referenceCount > 0) {
        blockedInUse.push({ mediaId: id, message: `Referenced by ${a.referenceCount} post(s)` });
      } else {
        a.status = 'deleted';
        deleted.push(id);
      }
    }
    return { deleted, cleanupPending, blockedInUse, failed };
  });

  const retryCleanupSpy = vi.fn(async () => {
    let completedJobs = 0;
    for (const m of mediaState) {
      if (m.status === 'cleanup_pending') {
        m.status = 'deleted';
        completedJobs++;
      }
    }
    return { completedJobs, failedJobs: 0, expiredTickets: 0 };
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
    ticketSpy,
    finalizeSpy,
    privateUrlSpy,
    deleteMediaSpy,
    bulkDeleteSpy,
    retryCleanupSpy,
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
      const base: VerifiedMediaItem[] = overrides.media
        ? overrides.media
        : mediaState
            .filter((m) => m.status === 'ready' && m.visibility === 'public')
            .map((m) => ({
              id: m.id,
              fileName: m.fileName,
              resourceType: m.resourceType,
              format: m.format,
              width: m.width,
              height: m.height,
              durationSec: m.durationSec,
              bytes: m.bytes,
              altAr: m.altAr,
              altEn: m.altEn,
              deliveryUrls: m.deliveryUrls,
              referenceCount: m.referenceCount,
            }));
      return resourceType ? base.filter((m) => m.resourceType === resourceType) : base;
    },

    // M6 mocks
    async listMediaLibrary(filters = {}) {
      const limit = filters.limit ?? 18;
      const term = filters.search?.trim().toLowerCase() ?? '';
      let list = [...mediaState].filter((m) => {
        if ((filters.status ?? 'active') === 'active' && m.status === 'deleted') return false;
        if (filters.status && filters.status !== 'active' && m.status !== filters.status) return false;
        if (filters.resourceType && m.resourceType !== filters.resourceType) return false;
        if (filters.visibility && m.visibility !== filters.visibility) return false;
        if (term) {
          const hay = `${m.fileName} ${m.cloudinaryPublicId} ${m.id} ${m.altAr} ${m.altEn}`.toLowerCase();
          if (!hay.includes(term)) return false;
        }
        return true;
      });
      if (filters.sortBy === 'largest') list.sort((a, b) => b.bytes - a.bytes);
      else if (filters.sortBy === 'most_used') list.sort((a, b) => b.referenceCount - a.referenceCount);
      else if (filters.sortBy === 'oldest') list.sort((a, b) => (a.createdAt ?? '').localeCompare(b.createdAt ?? ''));
      else list.sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));

      let startIdx = 0;
      if (filters.cursorId) {
        const cIdx = list.findIndex((m) => m.id === filters.cursorId);
        if (cIdx >= 0) startIdx = cIdx + 1;
      }
      const slice = list.slice(startIdx, startIdx + limit).map((m) => ({
        ...m,
        deliveryUrls: m.visibility === 'private' ? null : m.deliveryUrls,
      }));
      const hasMore = startIdx + limit < list.length;
      return {
        items: slice,
        hasMore,
        nextCursor: hasMore ? slice[slice.length - 1]?.id ?? null : null,
        summaryCounts: {
          totalReady: mediaState.filter((m) => m.status === 'ready').length,
          imagesReady: mediaState.filter((m) => m.status === 'ready' && m.resourceType === 'image').length,
          videosReady: mediaState.filter((m) => m.status === 'ready' && m.resourceType === 'video').length,
          privateReady: mediaState.filter((m) => m.status === 'ready' && m.visibility === 'private').length,
          cleanupPending: mediaState.filter((m) => m.status === 'cleanup_pending').length,
        },
      };
    },
    async getMediaAssetDetail(mediaId) {
      const asset = mediaState.find((m) => m.id === mediaId);
      if (!asset) throw new Error('not-found');
      const referencingPosts = postsState
        .filter((p) => asset.referencedByPostIds.includes(p.id) || p.coverMediaId === mediaId || p.galleryMediaIds.includes(mediaId) || p.videoMediaId === mediaId)
        .map((p) => ({
          id: p.id,
          slug: p.slug,
          titleAr: p.titleAr,
          titleEn: p.titleEn,
          status: p.status,
          contentType: p.contentType,
        }));
      return {
        asset: { ...asset, deliveryUrls: asset.visibility === 'private' ? null : asset.deliveryUrls },
        referencingPosts,
      };
    },
    async updateMediaMetadata(input) {
      const asset = mediaState.find((m) => m.id === input.mediaId);
      if (!asset) throw new Error('not-found');
      const updatedKeys: string[] = [];
      if (input.fileName !== undefined) { asset.fileName = input.fileName; updatedKeys.push('fileName'); }
      if (input.altAr !== undefined) { asset.altAr = input.altAr; updatedKeys.push('altAr'); }
      if (input.altEn !== undefined) { asset.altEn = input.altEn; updatedKeys.push('altEn'); }
      return { mediaId: asset.id, updatedKeys };
    },
    createMediaUploadTicket: ticketSpy,
    async uploadBinaryToCloudinary(_ticket, _file, onProgress) {
      onProgress?.(40);
      if (shouldFailUpload) {
        shouldFailUpload = false;
        throw new Error('Simulated transient network error');
      }
      onProgress?.(100);
      return {
        publicId: `cyberelle/public/images/mock_${Date.now()}`,
        version: 5001,
        signature: 'mock_sig_verified',
      };
    },
    finalizeMediaUpload: finalizeSpy,
    getPrivateMediaUrl: privateUrlSpy,
    deleteMediaAsset: deleteMediaSpy,
    bulkDeleteMediaAssets: bulkDeleteSpy,
    retryPendingMediaCleanup: retryCleanupSpy,

    // Phase 04 M8 — Governance Mock Implementations
    async listNotifications(filters = {}) {
      if (!mockNotifications.length) {
        mockNotifications.push(...DEFAULT_MOCK_NOTIFICATIONS);
      }
      let items = [...mockNotifications];
      if (filters.status) items = items.filter((n) => n.status === filters.status);
      if (filters.type) items = items.filter((n) => n.type === filters.type);
      if (filters.search?.trim()) {
        const q = filters.search.trim().toLowerCase();
        items = items.filter((n) =>
          `${n.titleAr} ${n.titleEn} ${n.bodyAr} ${n.bodyEn}`.toLowerCase().includes(q),
        );
      }
      return {
        notifications: items.slice(0, filters.limit ?? 20),
        nextCursorId: null,
        summary: {
          draft: mockNotifications.filter((n) => n.status === 'draft').length,
          queued: mockNotifications.filter((n) => n.status === 'queued').length,
          accepted: mockNotifications.filter((n) => n.status === 'accepted').length,
          partialFailure: mockNotifications.filter((n) => n.status === 'partial_failure').length,
          failed: mockNotifications.filter((n) => n.status === 'failed').length,
        },
      };
    },
    async saveNotificationDraft(input) {
      if (!mockNotifications.length) mockNotifications.push(...DEFAULT_MOCK_NOTIFICATIONS);
      const topics = resolveMockTopics(input.type, input.audience);
      const route = input.targetPostId
        ? input.type === 'security_alert'
          ? `cyberelle://alerts/${input.targetPostId}`
          : input.type === 'announcement'
            ? `cyberelle://announcements/${input.targetPostId}`
            : `cyberelle://posts/${input.targetPostId}`
        : 'cyberelle://inbox';
      const id = input.notificationId ?? `notif-${Date.now()}`;
      const existing = mockNotifications.find((n) => n.id === id);
      if (existing) {
        Object.assign(existing, {
          ...input,
          route,
          topics,
          status: 'draft',
          updatedAt: new Date().toISOString(),
        });
      } else {
        mockNotifications.unshift({
          id,
          type: input.type,
          audience: input.audience,
          titleAr: input.titleAr,
          titleEn: input.titleEn,
          bodyAr: input.bodyAr,
          bodyEn: input.bodyEn,
          targetPostId: input.targetPostId,
          route,
          topics,
          status: 'draft',
          deliveryResults: [],
          failedTopics: [],
          acceptedCount: 0,
          failedCount: 0,
          attemptCount: 0,
          createdByRole: 'super_admin',
          dispatchedAt: null,
          createdAt: new Date().toISOString(),
          updatedAt: new Date().toISOString(),
        });
      }
      return { notificationId: id, status: 'draft', topics, route };
    },
    async dispatchNotification(input) {
      if (!mockNotifications.length) mockNotifications.push(...DEFAULT_MOCK_NOTIFICATIONS);
      if (!mockSettings.adminSettings.notificationsEnabled) {
        throw new Error('Notifications are currently paused in platform settings.');
      }
      const topics = resolveMockTopics(input.type, input.audience);
      const route = input.targetPostId
        ? `cyberelle://posts/${input.targetPostId}`
        : 'cyberelle://inbox';
      const id = input.notificationId ?? `notif-${Date.now()}`;
      const deliveryResults = topics.map((topic) => ({
        topic,
        outcome: 'accepted' as const,
        messageId: `mock-${id}-${topic}`,
        errorCode: null,
        errorMessage: null,
      }));
      const item: NotificationItem = {
        id,
        type: input.type,
        audience: input.audience,
        titleAr: input.titleAr,
        titleEn: input.titleEn,
        bodyAr: input.bodyAr,
        bodyEn: input.bodyEn,
        targetPostId: input.targetPostId,
        route,
        topics,
        status: 'accepted',
        deliveryResults,
        failedTopics: [],
        acceptedCount: topics.length,
        failedCount: 0,
        attemptCount: 1,
        createdByRole: 'super_admin',
        dispatchedAt: new Date().toISOString(),
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString(),
      };
      const idx = mockNotifications.findIndex((n) => n.id === id);
      if (idx >= 0) mockNotifications[idx] = item;
      else mockNotifications.unshift(item);
      return {
        duplicate: false,
        notificationId: id,
        status: 'accepted',
        topics,
        route,
        acceptedCount: topics.length,
        failedCount: 0,
        deliveryResults,
      };
    },
    async retryNotificationDispatch(notificationId) {
      const target = mockNotifications.find((n) => n.id === notificationId);
      if (!target) throw new Error('Notification not found.');
      const deliveryResults = target.topics.map((topic) => ({
        topic,
        outcome: 'accepted' as const,
        messageId: `retry-${topic}`,
        errorCode: null,
        errorMessage: null,
      }));
      target.status = 'accepted';
      target.failedTopics = [];
      target.failedCount = 0;
      target.acceptedCount = target.topics.length;
      target.attemptCount += 1;
      target.deliveryResults = deliveryResults;
      return {
        notificationId,
        status: 'accepted',
        acceptedCount: target.topics.length,
        failedCount: 0,
        deliveryResults,
      };
    },
    async listStaffDirectory(filters = {}) {
      let list = [...mockStaff];
      if (filters.role) list = list.filter((s) => s.role === filters.role);
      if (filters.status === 'active') list = list.filter((s) => s.active);
      if (filters.status === 'revoked') list = list.filter((s) => !s.active);
      if (filters.search?.trim()) {
        const q = filters.search.trim().toLowerCase();
        list = list.filter((s) => `${s.displayName} ${s.uid} ${s.role}`.toLowerCase().includes(q));
      }
      return {
        roles: list,
        summary: {
          total: mockStaff.length,
          active: mockStaff.filter((s) => s.active).length,
          revoked: mockStaff.filter((s) => !s.active).length,
          superAdmins: mockStaff.filter((s) => s.active && s.role === 'super_admin').length,
        },
      };
    },
    async setAdminRole(input) {
      const existing = mockStaff.find((s) => s.uid === input.targetUid);
      if (existing) {
        existing.role = input.role;
        existing.displayName = input.displayName;
        existing.active = true;
        existing.revokedAt = null;
        existing.updatedAt = new Date().toISOString();
      } else {
        mockStaff.unshift({
          uid: input.targetUid,
          role: input.role,
          active: true,
          displayName: input.displayName,
          assignedByUid: currentUser?.uid ?? 'uid-super',
          createdAt: new Date().toISOString(),
          updatedAt: new Date().toISOString(),
          revokedAt: null,
          lastActivityAt: null,
        });
      }
      return { uid: input.targetUid, role: input.role, active: true };
    },
    async revokeAdminRole(input) {
      const actorUid = currentUser?.uid ?? 'uid-super';
      if (input.targetUid === actorUid) {
        throw new Error('Administrators cannot revoke their own access.');
      }
      const existing = mockStaff.find((s) => s.uid === input.targetUid);
      if (!existing) throw new Error('Staff role not found.');
      if (existing.role === 'super_admin') {
        const activeSupers = mockStaff.filter((s) => s.active && s.role === 'super_admin').length;
        if (activeSupers <= 1) {
          throw new Error('Cannot revoke the last active super_admin.');
        }
      }
      existing.active = false;
      existing.revokedAt = new Date().toISOString();
      return { uid: input.targetUid, active: false };
    },
    async listActivityLogs(filters = {}) {
      let items = [...mockLogs];
      if (filters.category) {
        const prefixMap: Record<string, string[]> = {
          posts: ['post.', 'category.', 'tag.', 'scheduler.'],
          media: ['media.'],
          notifications: ['notifications.'],
          roles: ['role.'],
          settings: ['settings.'],
          platform: ['platform.'],
        };
        const prefixes = prefixMap[filters.category] ?? [];
        items = items.filter((l) => prefixes.some((p) => l.action.startsWith(p)));
      }
      if (filters.search?.trim()) {
        const q = filters.search.trim().toLowerCase();
        items = items.filter((l) => `${l.action} ${l.summary} ${l.targetId}`.toLowerCase().includes(q));
      }
      return { logs: items.slice(0, filters.limit ?? 25), nextCursorId: null };
    },
    async getPlatformSettings() {
      return structuredClone(mockSettings);
    },
    async updatePlatformSettings(input) {
      const updatedKeys = Object.keys(input);
      if (input.publishingEnabled !== undefined) mockSettings.publicSettings.publishingEnabled = input.publishingEnabled;
      if (input.schedulingEnabled !== undefined) mockSettings.publicSettings.schedulingEnabled = input.schedulingEnabled;
      if (input.featuredPostLimit !== undefined) mockSettings.publicSettings.featuredPostLimit = input.featuredPostLimit;
      if (input.maintenanceBannerAr !== undefined) mockSettings.publicSettings.maintenanceBannerAr = input.maintenanceBannerAr;
      if (input.maintenanceBannerEn !== undefined) mockSettings.publicSettings.maintenanceBannerEn = input.maintenanceBannerEn;
      if (input.notificationsEnabled !== undefined) mockSettings.adminSettings.notificationsEnabled = input.notificationsEnabled;
      if (input.enabledNotificationCategories !== undefined) mockSettings.adminSettings.enabledNotificationCategories = input.enabledNotificationCategories;
      if (input.maxNotificationsPerHour !== undefined) mockSettings.adminSettings.maxNotificationsPerHour = input.maxNotificationsPerHour;
      if (input.maxImageBytes !== undefined) mockSettings.adminSettings.maxImageBytes = input.maxImageBytes;
      if (input.maxImageMegapixels !== undefined) mockSettings.adminSettings.maxImageMegapixels = input.maxImageMegapixels;
      if (input.maxVideoBytes !== undefined) mockSettings.adminSettings.maxVideoBytes = input.maxVideoBytes;
      if (input.maxVideoDurationSec !== undefined) mockSettings.adminSettings.maxVideoDurationSec = input.maxVideoDurationSec;
      if (input.cloudinaryWarnPercent !== undefined) mockSettings.adminSettings.cloudinaryWarnPercent = input.cloudinaryWarnPercent;
      mockSettings.updatedAt = new Date().toISOString();
      return { updatedKeys };
    },
  };
}

function resolveMockTopics(
  type: string,
  audience: 'ar' | 'en' | 'both',
): NotificationTopic[] {
  const pair: [NotificationTopic, NotificationTopic] =
    type === 'security_alert'
      ? ['security_alerts_ar', 'security_alerts_en']
      : type === 'announcement'
        ? ['announcements_ar', 'announcements_en']
        : ['posts_ar', 'posts_en'];
  if (audience === 'ar') return [pair[0]];
  if (audience === 'en') return [pair[1]];
  return pair;
}

const DEFAULT_MOCK_NOTIFICATIONS: NotificationItem[] = [
  {
    id: 'notif-alert-1',
    type: 'security_alert',
    audience: 'both',
    titleAr: 'تنبيه أمني: روابط تصيّد عبر واتساب',
    titleEn: 'Security Alert: WhatsApp Phishing Links',
    bodyAr: 'تجنّبي الضغط على روابط تفعيل الحساب أو مشاركة رمز التحقق مع أي جهة.',
    bodyEn: 'Avoid clicking account-verification links or sharing OTP codes with anyone.',
    targetPostId: 'post-1',
    route: 'cyberelle://alerts/post-1',
    topics: ['security_alerts_ar', 'security_alerts_en'],
    status: 'accepted',
    deliveryResults: [
      { topic: 'security_alerts_ar', outcome: 'accepted', messageId: 'm-1', errorCode: null, errorMessage: null },
      { topic: 'security_alerts_en', outcome: 'accepted', messageId: 'm-2', errorCode: null, errorMessage: null },
    ],
    failedTopics: [],
    acceptedCount: 2,
    failedCount: 0,
    attemptCount: 1,
    createdByRole: 'super_admin',
    dispatchedAt: '2027-01-02T14:20:00.000Z',
    createdAt: '2027-01-02T14:15:00.000Z',
    updatedAt: '2027-01-02T14:20:00.000Z',
  },
  {
    id: 'notif-partial-1',
    type: 'new_post',
    audience: 'both',
    titleAr: 'دليل جديد: المصادقة الثنائية بخطوات بسيطة',
    titleEn: 'New Guide: Simple Two-Factor Setup',
    bodyAr: 'تعرّفي على أسرع طريقة لتأمين حساباتك ضد الاختراق.',
    bodyEn: 'Learn the fastest way to protect your accounts from takeover.',
    targetPostId: 'post-1',
    route: 'cyberelle://posts/post-1',
    topics: ['posts_ar', 'posts_en'],
    status: 'partial_failure',
    deliveryResults: [
      { topic: 'posts_ar', outcome: 'accepted', messageId: 'm-3', errorCode: null, errorMessage: null },
      { topic: 'posts_en', outcome: 'transient_failure', messageId: null, errorCode: 'messaging/server-unavailable', errorMessage: 'Simulated outage' },
    ],
    failedTopics: ['posts_en'],
    acceptedCount: 1,
    failedCount: 1,
    attemptCount: 1,
    createdByRole: 'admin',
    dispatchedAt: '2027-01-02T10:00:00.000Z',
    createdAt: '2027-01-02T09:50:00.000Z',
    updatedAt: '2027-01-02T10:00:00.000Z',
  },
  {
    id: 'notif-draft-1',
    type: 'educational_update',
    audience: 'ar',
    titleAr: 'مسودة: تحديث مكتبة الوعي الرقمي',
    titleEn: 'Draft: Awareness Library Update',
    bodyAr: 'إضافة نصائح عملية لحماية الخصوصية على منصات التواصل.',
    bodyEn: 'Practical tips added for social media privacy protection.',
    targetPostId: null,
    route: 'cyberelle://inbox',
    topics: ['posts_ar'],
    status: 'draft',
    deliveryResults: [],
    failedTopics: [],
    acceptedCount: 0,
    failedCount: 0,
    attemptCount: 0,
    createdByRole: 'admin',
    dispatchedAt: null,
    createdAt: '2027-01-02T08:00:00.000Z',
    updatedAt: '2027-01-02T08:15:00.000Z',
  },
];

const DEFAULT_MOCK_STAFF: StaffMember[] = [
  {
    uid: 'uid-staff',
    role: 'super_admin' as AdminRole,
    active: true,
    displayName: 'م. عمير العطاب',
    assignedByUid: 'bootstrap-cli',
    createdAt: '2026-12-01T08:00:00.000Z',
    updatedAt: '2027-01-02T12:00:00.000Z',
    revokedAt: null,
    lastActivityAt: '2027-01-02T14:20:00.000Z',
  },
  {
    uid: 'uid-admin-noura',
    role: 'admin' as AdminRole,
    active: true,
    displayName: 'Noura Editorial Admin',
    assignedByUid: 'uid-staff',
    createdAt: '2026-12-10T10:00:00.000Z',
    updatedAt: '2027-01-01T18:30:00.000Z',
    revokedAt: null,
    lastActivityAt: '2027-01-02T10:00:00.000Z',
  },
  {
    uid: 'uid-editor-sara',
    role: 'editor' as AdminRole,
    active: true,
    displayName: 'Sara Awareness Editor',
    assignedByUid: 'uid-staff',
    createdAt: '2026-12-15T11:00:00.000Z',
    updatedAt: '2026-12-28T09:15:00.000Z',
    revokedAt: null,
    lastActivityAt: '2027-01-01T16:45:00.000Z',
  },
  {
    uid: 'uid-editor-old',
    role: 'editor' as AdminRole,
    active: false,
    displayName: 'Former Contributor',
    assignedByUid: 'uid-staff',
    createdAt: '2026-11-20T08:00:00.000Z',
    updatedAt: '2026-12-20T17:00:00.000Z',
    revokedAt: '2026-12-20T17:00:00.000Z',
    lastActivityAt: '2026-12-19T13:10:00.000Z',
  },
];

const DEFAULT_MOCK_LOGS: AuditLogFullEntry[] = [
  {
    id: 'log-1',
    actorUid: 'uid-staff',
    actorRole: 'super_admin',
    action: 'notifications.dispatch',
    severity: 'info',
    targetType: 'notifications',
    targetId: 'notif-alert-1',
    summary: 'Dispatched security_alert (accepted: 2/2 topics accepted)',
    diffKeys: ['status', 'topics', 'acceptedCount'],
    createdAt: '2027-01-02T14:20:00.000Z',
  },
  {
    id: 'log-2',
    actorUid: 'uid-staff',
    actorRole: 'super_admin',
    action: 'settings.update',
    severity: 'warning',
    targetType: 'platform_settings',
    targetId: 'global',
    summary: 'Updated platform settings: maxNotificationsPerHour, schedulingEnabled',
    diffKeys: ['maxNotificationsPerHour', 'schedulingEnabled'],
    createdAt: '2027-01-02T11:30:00.000Z',
  },
  {
    id: 'log-3',
    actorUid: 'uid-staff',
    actorRole: 'super_admin',
    action: 'role.revoke',
    severity: 'critical',
    targetType: 'admin_roles',
    targetId: 'uid-editor-old',
    summary: 'Revoked role for Former Contributor (rotation)',
    diffKeys: ['active', 'revokedAt'],
    createdAt: '2026-12-20T17:00:00.000Z',
  },
  {
    id: 'log-4',
    actorUid: 'uid-editor-sara',
    actorRole: 'editor',
    action: 'post.create',
    severity: 'info',
    targetType: 'posts',
    targetId: 'post-1',
    summary: 'Created article draft: Protect Your Accounts With 2FA',
    diffKeys: ['titleAr', 'titleEn', 'categoryId'],
    createdAt: '2027-01-01T10:00:00.000Z',
  },
  {
    id: 'log-5',
    actorUid: 'uid-admin-noura',
    actorRole: 'admin',
    action: 'media.upload_rejected',
    severity: 'critical',
    targetType: 'media_upload_tickets',
    targetId: 'ticket-99',
    summary: 'Rejected upload: invalid Cloudinary signature',
    diffKeys: ['status'],
    createdAt: '2026-12-30T15:10:00.000Z',
  },
];

const DEFAULT_MOCK_SETTINGS: PlatformSettingsResponse = {
  publicSettings: {
    publishingEnabled: true,
    schedulingEnabled: true,
    featuredPostLimit: 5,
    maintenanceBannerAr: null,
    maintenanceBannerEn: null,
  },
  adminSettings: {
    maxImageBytes: 8 * 1024 * 1024,
    maxImageMegapixels: 25,
    maxVideoBytes: 50 * 1024 * 1024,
    maxVideoDurationSec: 180,
    cloudinaryWarnPercent: 70,
    notificationsEnabled: true,
    enabledNotificationCategories: [
      'new_post',
      'security_alert',
      'featured_content',
      'educational_update',
      'announcement',
    ],
    maxNotificationsPerHour: 5,
  },
  environment: {
    projectId: 'cyberelle-security',
    region: 'me-central1',
    plan: 'Spark (Free) — Local/Emulator mode',
    appCheckMode: 'monitoring',
    cloudinaryCloudName: 'un4xuu8y',
    cloudinaryUploadPreset: 'cyberelle_media',
    canEdit: true,
  },
  updatedAt: '2027-01-02T11:30:00.000Z',
};
