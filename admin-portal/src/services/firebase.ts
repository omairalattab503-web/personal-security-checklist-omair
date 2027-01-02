import { getApps, initializeApp, type FirebaseApp } from 'firebase/app';
import {
  connectAuthEmulator,
  getAuth,
  onAuthStateChanged,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type Auth,
} from 'firebase/auth';
import {
  collection,
  connectFirestoreEmulator,
  getDocs,
  getFirestore,
  limit,
  orderBy,
  query,
  where,
  type Firestore,
} from 'firebase/firestore';
import {
  connectFunctionsEmulator,
  getFunctions,
  httpsCallable,
  type Functions,
} from 'firebase/functions';
import { uploadToCloudinaryWithTicket } from './mediaUpload';
import type {
  AdminProfile,
  AdminRole,
  AuditCategory,
  AuditLogsResponse,
  AuthUserSnapshot,
  BulkDeleteMediaResponse,
  CategoryItem,
  CloudinaryDirectUploadResult,
  CloudinaryUsageSummary,
  DashboardStats,
  MediaAssetDetailResponse,
  MediaLibraryFilters,
  MediaLibraryListResponse,
  MediaVisibility,
  NotificationDeliveryResult,
  NotificationDispatchInput,
  NotificationDraftInput,
  NotificationListResponse,
  NotificationStatus,
  NotificationTopic,
  NotificationType,
  PlatformSettingsResponse,
  PlatformSettingsUpdateInput,
  PortalBackend,
  PostDetailResponse,
  PostFilterParams,
  PostListItem,
  PostSavePayload,
  PostStatus,
  RecentPostSummary,
  StaffDirectoryResponse,
  TagItem,
  UploadTicketRequest,
  UploadTicketResponse,
  VerifiedMediaItem,
} from './portalBackend';

const USE_EMULATOR = import.meta.env.VITE_USE_FIREBASE_EMULATOR === 'true';
const FUNCTIONS_REGION = import.meta.env.VITE_FUNCTIONS_REGION || 'me-central1';

// Public Firebase Web SDK config ONLY — never admin secrets or Cloudinary API secrets.
const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || (USE_EMULATOR ? 'demo-emulator-api-key' : ''),
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'cyberelle-security.firebaseapp.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'cyberelle-security',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || (USE_EMULATOR ? '1:573531028027:web:emulator' : ''),
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '573531028027',
};

let cachedApp: FirebaseApp | null = null;
let emulatorsConnected = false;

function ensureFirebase(): { auth: Auth; db: Firestore; functions: Functions } {
  if (!cachedApp) {
    cachedApp = getApps().length > 0 ? getApps()[0] : initializeApp(firebaseConfig);
  }
  const auth = getAuth(cachedApp);
  const db = getFirestore(cachedApp);
  const functions = getFunctions(cachedApp, FUNCTIONS_REGION);

  if (USE_EMULATOR && !emulatorsConnected) {
    connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
    connectFirestoreEmulator(db, '127.0.0.1', 8080);
    connectFunctionsEmulator(functions, '127.0.0.1', 5001);
    emulatorsConnected = true;
  }

  return { auth, db, functions };
}

export class FirebasePortalBackend implements PortalBackend {
  private readonly auth: Auth;
  private readonly db: Firestore;
  private readonly functions: Functions;

  constructor() {
    const services = ensureFirebase();
    this.auth = services.auth;
    this.db = services.db;
    this.functions = services.functions;
  }

  subscribeAuthState(cb: (user: AuthUserSnapshot | null) => void): () => void {
    return onAuthStateChanged(this.auth, (user) => {
      if (!user) {
        cb(null);
        return;
      }
      cb({
        uid: user.uid,
        email: user.email,
        emailVerified: user.emailVerified,
        displayName: user.displayName,
      });
    });
  }

  async signInWithEmail(email: string, password: string): Promise<AuthUserSnapshot> {
    const cred = await signInWithEmailAndPassword(this.auth, email.trim(), password);
    return {
      uid: cred.user.uid,
      email: cred.user.email,
      emailVerified: cred.user.emailVerified,
      displayName: cred.user.displayName,
    };
  }

  async sendPasswordReset(email: string): Promise<void> {
    await sendPasswordResetEmail(this.auth, email.trim());
  }

  async refreshIdToken(): Promise<void> {
    if (this.auth.currentUser) {
      await this.auth.currentUser.getIdToken(true);
    }
  }

  async signOut(): Promise<void> {
    await firebaseSignOut(this.auth);
  }

  async getAdminProfile(): Promise<AdminProfile> {
    const fn = httpsCallable<undefined, AdminProfile>(this.functions, 'getAdminProfile');
    const res = await fn();
    return res.data;
  }

  async getDashboardStats(): Promise<DashboardStats> {
    const fn = httpsCallable<undefined, DashboardStats>(this.functions, 'getDashboardStats');
    const res = await fn();
    return res.data;
  }

  /**
   * Read-only query matching Firestore Rules on `/posts`:
   * `status == 'published' && visibility == 'public'`.
   */
  async getRecentPublishedPosts(): Promise<RecentPostSummary[]> {
    const q = query(
      collection(this.db, 'posts'),
      where('status', '==', 'published'),
      where('visibility', '==', 'public'),
      orderBy('publishedAt', 'desc'),
      limit(5),
    );
    const snap = await getDocs(q);
    return snap.docs.map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        titleAr: String(d.titleAr ?? ''),
        titleEn: String(d.titleEn ?? ''),
        categoryId: String(d.categoryId ?? ''),
        publishedAt: d.publishedAt?.toDate?.()?.toISOString?.() ?? null,
        featured: d.featured === true,
      };
    });
  }

  async getCloudinaryUsage(): Promise<CloudinaryUsageSummary> {
    const fn = httpsCallable<undefined, CloudinaryUsageSummary>(
      this.functions,
      'getCloudinaryUsage',
    );
    const res = await fn();
    return res.data;
  }

  // ---------------------------------------------------------------------------
  // Phase 04 M5 — All publishing writes go through authorized Cloud Functions
  // ---------------------------------------------------------------------------

  async listPosts(filters: PostFilterParams = {}): Promise<PostListItem[]> {
    const fn = httpsCallable<PostFilterParams, { posts: PostListItem[] }>(
      this.functions,
      'listPosts',
    );
    const res = await fn(filters);
    return res.data.posts;
  }

  async getPostDetail(postId: string): Promise<PostDetailResponse> {
    const fn = httpsCallable<{ postId: string }, PostDetailResponse>(
      this.functions,
      'getPostDetail',
    );
    const res = await fn({ postId });
    return res.data;
  }

  async createPost(payload: PostSavePayload) {
    const fn = httpsCallable<
      PostSavePayload,
      {
        postId: string;
        status: PostStatus;
        currentVersion: number;
        readingTimeMin: number;
      }
    >(this.functions, 'createPost');
    const res = await fn(payload);
    return res.data;
  }

  async updatePost(
    postId: string,
    payload: PostSavePayload,
    opts?: { autosave?: boolean; changeSummary?: string },
  ) {
    const fn = httpsCallable<
      PostSavePayload & { postId: string; autosave?: boolean; changeSummary?: string },
      {
        postId: string;
        autosaved: boolean;
        currentVersion: number;
        readingTimeMin: number;
        updatedAtIso: string;
      }
    >(this.functions, 'updatePost');
    const res = await fn({
      postId,
      ...payload,
      autosave: opts?.autosave ?? false,
      ...(opts?.changeSummary ? { changeSummary: opts.changeSummary } : {}),
    });
    return res.data;
  }

  async transitionPostStatus(input: {
    postId: string;
    targetStatus: PostStatus;
    scheduledAtIso?: string;
    reviewNote?: string;
  }) {
    const fn = httpsCallable<
      typeof input,
      {
        postId: string;
        fromStatus: PostStatus;
        status: PostStatus;
        currentVersion: number;
        scheduledAtIso: string | null;
      }
    >(this.functions, 'transitionPostStatus');
    const res = await fn(input);
    return res.data;
  }

  async restorePostVersion(postId: string, versionNumber: number) {
    const fn = httpsCallable<
      { postId: string; versionNumber: number },
      {
        postId: string;
        restoredFromVersion: number;
        currentVersion: number;
      }
    >(this.functions, 'restorePostVersion');
    const res = await fn({ postId, versionNumber });
    return res.data;
  }

  async deletePost(postId: string) {
    const fn = httpsCallable<{ postId: string }, { postId: string; deleted: true }>(
      this.functions,
      'deletePost',
    );
    const res = await fn({ postId });
    return res.data;
  }

  async listCategories(): Promise<CategoryItem[]> {
    const fn = httpsCallable<undefined, { categories: CategoryItem[] }>(
      this.functions,
      'listCategories',
    );
    const res = await fn();
    return res.data.categories;
  }

  async seedInitialCategories() {
    const fn = httpsCallable<
      undefined,
      { createdCategories: number; seededSettings: boolean }
    >(this.functions, 'seedInitialCategories');
    const res = await fn();
    return res.data;
  }

  async upsertCategory(input: {
    categoryId?: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    descriptionAr: string;
    descriptionEn: string;
    iconKey: string;
    accentColorKey: string;
    sortOrder: number;
    active: boolean;
  }) {
    const fn = httpsCallable<typeof input, { categoryId: string; created: boolean }>(
      this.functions,
      'upsertCategory',
    );
    const res = await fn(input);
    return res.data;
  }

  async toggleCategoryActive(categoryId: string, active: boolean) {
    const fn = httpsCallable<
      { categoryId: string; active: boolean },
      { categoryId: string; active: boolean }
    >(this.functions, 'toggleCategoryActive');
    const res = await fn({ categoryId, active });
    return res.data;
  }

  async listTags(): Promise<TagItem[]> {
    const fn = httpsCallable<undefined, { tags: TagItem[] }>(
      this.functions,
      'listTags',
    );
    const res = await fn();
    return res.data.tags;
  }

  async upsertTag(input: {
    tagId?: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    active: boolean;
  }) {
    const fn = httpsCallable<typeof input, { tagId: string; created: boolean }>(
      this.functions,
      'upsertTag',
    );
    const res = await fn(input);
    return res.data;
  }

  async deleteTag(tagId: string) {
    const fn = httpsCallable<{ tagId: string }, { tagId: string; deleted: true }>(
      this.functions,
      'deleteTag',
    );
    const res = await fn({ tagId });
    return res.data;
  }

  async listVerifiedMedia(resourceType?: 'image' | 'video'): Promise<VerifiedMediaItem[]> {
    const fn = httpsCallable<
      { resourceType?: 'image' | 'video'; limit?: number },
      { items: VerifiedMediaItem[] }
    >(this.functions, 'listVerifiedMedia');
    const res = await fn(resourceType ? { resourceType, limit: 30 } : { limit: 30 });
    return res.data.items;
  }

  // ---------------------------------------------------------------------------
  // Phase 04 M6 — Media Library reusing M3 Cloud Functions v2
  // ---------------------------------------------------------------------------

  async listMediaLibrary(
    filters: MediaLibraryFilters = {},
  ): Promise<MediaLibraryListResponse> {
    const fn = httpsCallable<MediaLibraryFilters, MediaLibraryListResponse>(
      this.functions,
      'listMediaLibrary',
    );
    const res = await fn(filters);
    return res.data;
  }

  async getMediaAssetDetail(mediaId: string): Promise<MediaAssetDetailResponse> {
    const fn = httpsCallable<{ mediaId: string }, MediaAssetDetailResponse>(
      this.functions,
      'getMediaAssetDetail',
    );
    const res = await fn({ mediaId });
    return res.data;
  }

  async updateMediaMetadata(input: {
    mediaId: string;
    fileName?: string;
    altAr?: string;
    altEn?: string;
  }) {
    const fn = httpsCallable<
      typeof input,
      { mediaId: string; updatedKeys: string[] }
    >(this.functions, 'updateMediaMetadata');
    const res = await fn(input);
    return res.data;
  }

  async createMediaUploadTicket(
    input: UploadTicketRequest,
  ): Promise<UploadTicketResponse> {
    const fn = httpsCallable<UploadTicketRequest, UploadTicketResponse>(
      this.functions,
      'createMediaUploadTicket',
    );
    const res = await fn(input);
    return res.data;
  }

  uploadBinaryToCloudinary(
    ticket: UploadTicketResponse,
    file: File,
    onProgress?: (percent: number) => void,
    signal?: AbortSignal,
  ): Promise<CloudinaryDirectUploadResult> {
    return uploadToCloudinaryWithTicket(ticket, file, onProgress, signal);
  }

  async finalizeMediaUpload(input: {
    ticketId: string;
    publicId: string;
    version: number | string;
    signature: string;
  }) {
    const fn = httpsCallable<
      typeof input,
      {
        mediaId: string;
        resourceType: 'image' | 'video';
        visibility: MediaVisibility;
        deliveryUrls: Record<string, string> | null;
      }
    >(this.functions, 'finalizeMediaUpload');
    const res = await fn(input);
    return res.data;
  }

  async getPrivateMediaUrl(
    mediaId: string,
    variant:
      | 'thumb400'
      | 'card800'
      | 'hero1200'
      | 'videoStream'
      | 'videoPoster' = 'hero1200',
  ) {
    const fn = httpsCallable<
      { mediaId: string; variant: typeof variant },
      { mediaId: string; url: string }
    >(this.functions, 'getPrivateMediaUrl');
    const res = await fn({ mediaId, variant });
    return res.data;
  }

  async deleteMediaAsset(mediaId: string) {
    const fn = httpsCallable<
      { mediaId: string },
      {
        mediaId: string;
        status: 'deleted' | 'cleanup_pending';
        retryJobId?: string;
      }
    >(this.functions, 'deleteMediaAsset');
    const res = await fn({ mediaId });
    return res.data;
  }

  async bulkDeleteMediaAssets(
    mediaIds: string[],
  ): Promise<BulkDeleteMediaResponse> {
    const fn = httpsCallable<{ mediaIds: string[] }, BulkDeleteMediaResponse>(
      this.functions,
      'bulkDeleteMediaAssets',
    );
    const res = await fn({ mediaIds });
    return res.data;
  }

  async retryPendingMediaCleanup() {
    const fn = httpsCallable<
      undefined,
      { completedJobs: number; failedJobs: number; expiredTickets: number }
    >(this.functions, 'retryPendingMediaCleanup');
    const res = await fn();
    return res.data;
  }

  // ---------------------------------------------------------------------------
  // Phase 04 M8 — Smart Notifications, Staff RBAC, Audit Logs & Settings
  // ---------------------------------------------------------------------------

  async listNotifications(
    filters: {
      limit?: number;
      cursorId?: string;
      status?: NotificationStatus;
      type?: NotificationType;
      search?: string;
    } = {},
  ): Promise<NotificationListResponse> {
    const fn = httpsCallable<typeof filters, NotificationListResponse>(
      this.functions,
      'listNotifications',
    );
    const res = await fn(filters);
    return res.data;
  }

  async saveNotificationDraft(input: NotificationDraftInput) {
    const fn = httpsCallable<
      NotificationDraftInput,
      {
        notificationId: string;
        status: 'draft';
        topics: NotificationTopic[];
        route: string;
      }
    >(this.functions, 'saveNotificationDraft');
    const res = await fn(input);
    return res.data;
  }

  async dispatchNotification(input: NotificationDispatchInput) {
    const fn = httpsCallable<
      NotificationDispatchInput,
      {
        duplicate: boolean;
        notificationId: string;
        status: NotificationStatus;
        topics: NotificationTopic[];
        route: string;
        acceptedCount?: number;
        failedCount?: number;
        deliveryResults: NotificationDeliveryResult[];
      }
    >(this.functions, 'dispatchNotification');
    const res = await fn(input);
    return res.data;
  }

  async retryNotificationDispatch(notificationId: string) {
    const fn = httpsCallable<
      { notificationId: string },
      {
        notificationId: string;
        status: NotificationStatus;
        acceptedCount: number;
        failedCount: number;
        deliveryResults: NotificationDeliveryResult[];
      }
    >(this.functions, 'retryNotificationDispatch');
    const res = await fn({ notificationId });
    return res.data;
  }

  async listStaffDirectory(
    filters: {
      role?: AdminRole;
      status?: 'active' | 'revoked' | 'all';
      search?: string;
    } = {},
  ): Promise<StaffDirectoryResponse> {
    const fn = httpsCallable<typeof filters, StaffDirectoryResponse>(
      this.functions,
      'listAdminRoles',
    );
    const res = await fn(filters);
    return res.data;
  }

  async setAdminRole(input: {
    targetUid: string;
    role: AdminRole;
    displayName: string;
  }) {
    const fn = httpsCallable<
      typeof input,
      { uid: string; role: AdminRole; active: true }
    >(this.functions, 'setAdminRole');
    const res = await fn(input);
    return res.data;
  }

  async revokeAdminRole(input: { targetUid: string; reason?: string }) {
    const fn = httpsCallable<typeof input, { uid: string; active: false }>(
      this.functions,
      'revokeAdminRole',
    );
    const res = await fn(input);
    return res.data;
  }

  async listActivityLogs(
    filters: {
      limit?: number;
      cursorId?: string;
      category?: AuditCategory;
      actorUid?: string;
      dateFromIso?: string;
      dateToIso?: string;
      search?: string;
    } = {},
  ): Promise<AuditLogsResponse> {
    const fn = httpsCallable<typeof filters, AuditLogsResponse>(
      this.functions,
      'listActivityLogs',
    );
    const res = await fn(filters);
    return res.data;
  }

  async getPlatformSettings(): Promise<PlatformSettingsResponse> {
    const fn = httpsCallable<undefined, PlatformSettingsResponse>(
      this.functions,
      'getPlatformSettings',
    );
    const res = await fn();
    return res.data;
  }

  async updatePlatformSettings(input: PlatformSettingsUpdateInput) {
    const fn = httpsCallable<
      PlatformSettingsUpdateInput,
      { updatedKeys: string[] }
    >(this.functions, 'updatePlatformSettings');
    const res = await fn(input);
    return res.data;
  }
}

export const isEmulatorMode = USE_EMULATOR;
export const isFirebaseConfigured =
  USE_EMULATOR ||
  (Boolean(firebaseConfig.apiKey) && Boolean(firebaseConfig.appId));
