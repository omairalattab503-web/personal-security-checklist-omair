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

// ---------------------------------------------------------------------------
// Phase 04 M5 — Dynamic Content Publishing Models
// ---------------------------------------------------------------------------

export type PostStatus =
  | 'draft'
  | 'in_review'
  | 'scheduled'
  | 'published'
  | 'archived';

export type PostVisibility = 'public' | 'internal';
export type PostContentType = 'article' | 'story' | 'security_alert';
export type AlertSeverity = 'info' | 'warning' | 'critical';

export type ContentBlock =
  | { type: 'heading'; level: 2 | 3; text: string }
  | { type: 'paragraph'; text: string }
  | { type: 'bullet_list'; items: string[] }
  | { type: 'ordered_list'; items: string[] }
  | { type: 'quote'; text: string; attribution?: string }
  | { type: 'callout_warning'; title: string; text: string }
  | { type: 'link_card'; title: string; description?: string; url: string }
  | { type: 'image'; mediaId: string; url: string; alt: string; caption?: string }
  | {
      type: 'video';
      mediaId: string;
      streamUrl: string;
      posterUrl: string;
      durationSec?: number;
      caption?: string;
    };

export interface PostCoverUrls {
  thumb400: string;
  card800: string;
  hero1200: string;
  altAr: string;
  altEn: string;
}

export interface PostVideoDelivery {
  posterUrl: string;
  streamUrl: string;
  durationSec: number;
  width: number;
  height: number;
}

export interface PostSeo {
  metaTitleAr?: string;
  metaTitleEn?: string;
  metaDescAr?: string;
  metaDescEn?: string;
  ogImageUrl?: string;
}

export interface PostListItem {
  id: string;
  slug: string;
  contentType: PostContentType;
  alertSeverity: AlertSeverity | null;
  titleAr: string;
  titleEn: string;
  summaryAr: string;
  summaryEn: string;
  categoryId: string;
  tagIds: string[];
  authorDisplayName: string;
  status: PostStatus;
  visibility: PostVisibility;
  featured: boolean;
  readingTimeMin: number;
  currentVersion: number;
  coverUrls: PostCoverUrls | null;
  scheduledAt: string | null;
  publishedAt: string | null;
  updatedAt: string | null;
  createdAt: string | null;
}

export interface PostFull extends PostListItem {
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  markdownAr: string;
  markdownEn: string;
  coverMediaId: string | null;
  galleryMediaIds: string[];
  videoMediaId: string | null;
  videoDelivery: PostVideoDelivery | null;
  seo: PostSeo;
  lastReviewNote: string | null;
  authorUid: string;
  updatedByUid: string;
}

export interface PostVersionEntry {
  id: string;
  versionNumber: number;
  changeType: string;
  changeSummary: string;
  actorUid: string;
  actorRole: string;
  actorDisplayName: string;
  status: PostStatus;
  createdAt: string | null;
  titleAr: string;
  titleEn: string;
}

export interface PostDetailResponse {
  post: PostFull;
  versions: PostVersionEntry[];
  auditLogs: ActivityLogEntry[];
}

export interface PostSavePayload {
  slug: string;
  contentType: PostContentType;
  alertSeverity: AlertSeverity | null;
  titleAr: string;
  titleEn: string;
  summaryAr: string;
  summaryEn: string;
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  coverMediaId: string | null;
  galleryMediaIds: string[];
  videoMediaId: string | null;
  categoryId: string;
  tagIds: string[];
  authorDisplayName: string;
  visibility: PostVisibility;
  featured: boolean;
  seo: PostSeo;
}

export interface PostFilterParams {
  limit?: number;
  status?: PostStatus;
  contentType?: PostContentType;
  categoryId?: string;
  tagId?: string;
  search?: string;
}

export interface CategoryItem {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  iconKey: string;
  accentColorKey: string;
  sortOrder: number;
  active: boolean;
  postCount: number;
  createdAt: string | null;
  updatedAt: string | null;
}

export interface TagItem {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  active: boolean;
  postCount: number;
  createdAt: string | null;
  updatedAt: string | null;
}

export interface VerifiedMediaItem {
  id: string;
  fileName?: string;
  resourceType: 'image' | 'video';
  format: string;
  width: number;
  height: number;
  durationSec: number | null;
  bytes: number;
  altAr: string;
  altEn: string;
  deliveryUrls: Record<string, string> | null;
  referenceCount: number;
}

// ---------------------------------------------------------------------------
// Phase 04 M6 — Media Library, Signed Upload, Private Delivery & Bulk Delete
// ---------------------------------------------------------------------------

export type MediaVisibility = 'public' | 'private';
export type MediaStatus = 'ready' | 'deleting' | 'cleanup_pending' | 'deleted';
export type MediaSortBy = 'newest' | 'oldest' | 'largest' | 'most_used';

export interface MediaAssetItem {
  id: string;
  fileName: string;
  cloudinaryPublicId: string;
  resourceType: 'image' | 'video';
  visibility: MediaVisibility;
  format: string;
  mimeType: string;
  bytes: number;
  width: number;
  height: number;
  durationSec: number | null;
  altAr: string;
  altEn: string;
  status: MediaStatus;
  deliveryUrls: Record<string, string> | null;
  referenceCount: number;
  referencedByPostIds: string[];
  uploadedByUid: string;
  uploadedByDisplayName: string;
  createdAt: string | null;
  updatedAt: string | null;
}

export interface MediaLibrarySummaryCounts {
  totalReady: number;
  imagesReady: number;
  videosReady: number;
  privateReady: number;
  cleanupPending: number;
}

export interface MediaLibraryFilters {
  limit?: number;
  cursorId?: string;
  resourceType?: 'image' | 'video';
  visibility?: MediaVisibility;
  status?: 'active' | MediaStatus;
  dateFromIso?: string;
  dateToIso?: string;
  search?: string;
  sortBy?: MediaSortBy;
}

export interface MediaLibraryListResponse {
  items: MediaAssetItem[];
  hasMore: boolean;
  nextCursor: string | null;
  summaryCounts: MediaLibrarySummaryCounts;
}

export interface MediaReferencingPost {
  id: string;
  slug: string;
  titleAr: string;
  titleEn: string;
  status: string;
  contentType: string;
}

export interface MediaAssetDetailResponse {
  asset: MediaAssetItem;
  referencingPosts: MediaReferencingPost[];
}

export interface UploadTicketRequest {
  resourceType: 'image' | 'video';
  mimeType: string;
  declaredBytes: number;
  fileName: string;
  visibility: MediaVisibility;
  altAr?: string;
  altEn?: string;
}

export interface UploadTicketResponse {
  ticketId: string;
  cloudName: string;
  apiKey: string;
  uploadUrl: string;
  timestamp: number;
  signature: string;
  signedParams: {
    asset_folder: string;
    context: string;
    overwrite: 'false';
    public_id?: string;
    timestamp: number;
    type: 'upload' | 'authenticated';
    upload_preset: string;
  };
  expiresAtIso: string;
}

export interface CloudinaryDirectUploadResult {
  publicId: string;
  version: number | string;
  signature: string;
}

export interface BulkDeleteMediaResponse {
  deleted: string[];
  cleanupPending: string[];
  blockedInUse: Array<{ mediaId: string; message: string }>;
  failed: Array<{ mediaId: string; message: string }>;
}

// ---------------------------------------------------------------------------
// Phase 04 M8 — Smart Notifications, Staff RBAC, Audit Logs & Settings
// ---------------------------------------------------------------------------

export type NotificationType =
  | 'new_post'
  | 'security_alert'
  | 'featured_content'
  | 'educational_update'
  | 'announcement';

export type NotificationTopic =
  | 'posts_ar'
  | 'posts_en'
  | 'security_alerts_ar'
  | 'security_alerts_en'
  | 'announcements_ar'
  | 'announcements_en';

export type NotificationAudience = 'ar' | 'en' | 'both';

export type NotificationStatus =
  | 'draft'
  | 'queued'
  | 'accepted'
  | 'partial_failure'
  | 'failed';

export interface NotificationDeliveryResult {
  topic: NotificationTopic;
  outcome: 'accepted' | 'transient_failure' | 'permanent_failure' | 'ambiguous';
  messageId: string | null;
  errorCode: string | null;
  errorMessage: string | null;
}

export interface NotificationItem {
  id: string;
  type: NotificationType;
  audience: NotificationAudience;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
  targetPostId: string | null;
  route: string;
  topics: NotificationTopic[];
  status: NotificationStatus;
  deliveryResults: NotificationDeliveryResult[];
  failedTopics: NotificationTopic[];
  acceptedCount: number;
  failedCount: number;
  attemptCount: number;
  createdByRole: string;
  dispatchedAt: string | null;
  createdAt: string | null;
  updatedAt: string | null;
}

export interface NotificationListSummary {
  draft: number;
  queued: number;
  accepted: number;
  partialFailure: number;
  failed: number;
}

export interface NotificationListResponse {
  notifications: NotificationItem[];
  nextCursorId: string | null;
  summary: NotificationListSummary;
}

export interface NotificationDraftInput {
  notificationId?: string;
  type: NotificationType;
  audience: NotificationAudience;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
  targetPostId: string | null;
}

export interface NotificationDispatchInput extends NotificationDraftInput {
  idempotencyKey: string;
}

export interface StaffMember {
  uid: string;
  role: AdminRole;
  active: boolean;
  displayName: string;
  assignedByUid: string | null;
  createdAt: string | null;
  updatedAt: string | null;
  revokedAt: string | null;
  lastActivityAt: string | null;
}

export interface StaffDirectoryResponse {
  roles: StaffMember[];
  summary: {
    total: number;
    active: number;
    revoked: number;
    superAdmins: number;
  };
}

export type AuditSeverity = 'info' | 'warning' | 'critical';
export type AuditCategory =
  | 'posts'
  | 'media'
  | 'notifications'
  | 'roles'
  | 'settings'
  | 'platform';

export interface AuditLogFullEntry {
  id: string;
  actorUid: string;
  actorRole: string;
  action: string;
  severity: AuditSeverity;
  targetType: string;
  targetId: string;
  summary: string;
  diffKeys: string[];
  createdAt: string | null;
}

export interface AuditLogsResponse {
  logs: AuditLogFullEntry[];
  nextCursorId: string | null;
}

export interface PlatformSettingsResponse {
  publicSettings: {
    publishingEnabled: boolean;
    schedulingEnabled: boolean;
    featuredPostLimit: number;
    maintenanceBannerAr: string | null;
    maintenanceBannerEn: string | null;
  };
  adminSettings: {
    maxImageBytes: number;
    maxImageMegapixels: number;
    maxVideoBytes: number;
    maxVideoDurationSec: number;
    cloudinaryWarnPercent: number;
    notificationsEnabled: boolean;
    enabledNotificationCategories: NotificationType[];
    maxNotificationsPerHour: number;
  };
  environment: {
    projectId: string;
    region: string;
    plan: string;
    appCheckMode: string;
    cloudinaryCloudName: string;
    cloudinaryUploadPreset: string;
    canEdit: boolean;
  };
  updatedAt: string | null;
}

export interface PlatformSettingsUpdateInput {
  publishingEnabled?: boolean;
  schedulingEnabled?: boolean;
  featuredPostLimit?: number;
  maintenanceBannerAr?: string | null;
  maintenanceBannerEn?: string | null;
  maxImageBytes?: number;
  maxImageMegapixels?: number;
  maxVideoBytes?: number;
  maxVideoDurationSec?: number;
  cloudinaryWarnPercent?: number;
  notificationsEnabled?: boolean;
  enabledNotificationCategories?: NotificationType[];
  maxNotificationsPerHour?: number;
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

  // M5 — Publishing, Versions, Categories, Tags & Verified Media Picker
  listPosts(filters?: PostFilterParams): Promise<PostListItem[]>;
  getPostDetail(postId: string): Promise<PostDetailResponse>;
  createPost(payload: PostSavePayload): Promise<{
    postId: string;
    status: PostStatus;
    currentVersion: number;
    readingTimeMin: number;
  }>;
  updatePost(
    postId: string,
    payload: PostSavePayload,
    opts?: { autosave?: boolean; changeSummary?: string },
  ): Promise<{
    postId: string;
    autosaved: boolean;
    currentVersion: number;
    readingTimeMin: number;
    updatedAtIso: string;
  }>;
  transitionPostStatus(input: {
    postId: string;
    targetStatus: PostStatus;
    scheduledAtIso?: string;
    reviewNote?: string;
  }): Promise<{
    postId: string;
    fromStatus: PostStatus;
    status: PostStatus;
    currentVersion: number;
    scheduledAtIso: string | null;
  }>;
  restorePostVersion(
    postId: string,
    versionNumber: number,
  ): Promise<{
    postId: string;
    restoredFromVersion: number;
    currentVersion: number;
  }>;
  deletePost(postId: string): Promise<{ postId: string; deleted: true }>;
  listCategories(): Promise<CategoryItem[]>;
  seedInitialCategories(): Promise<{ createdCategories: number; seededSettings: boolean }>;
  upsertCategory(input: {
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
  }): Promise<{ categoryId: string; created: boolean }>;
  toggleCategoryActive(
    categoryId: string,
    active: boolean,
  ): Promise<{ categoryId: string; active: boolean }>;
  listTags(): Promise<TagItem[]>;
  upsertTag(input: {
    tagId?: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    active: boolean;
  }): Promise<{ tagId: string; created: boolean }>;
  deleteTag(tagId: string): Promise<{ tagId: string; deleted: true }>;
  listVerifiedMedia(resourceType?: 'image' | 'video'): Promise<VerifiedMediaItem[]>;

  // M6 — Media Library & Video Management (Reusing M3 callables)
  listMediaLibrary(filters?: MediaLibraryFilters): Promise<MediaLibraryListResponse>;
  getMediaAssetDetail(mediaId: string): Promise<MediaAssetDetailResponse>;
  updateMediaMetadata(input: {
    mediaId: string;
    fileName?: string;
    altAr?: string;
    altEn?: string;
  }): Promise<{ mediaId: string; updatedKeys: string[] }>;
  createMediaUploadTicket(input: UploadTicketRequest): Promise<UploadTicketResponse>;
  uploadBinaryToCloudinary(
    ticket: UploadTicketResponse,
    file: File,
    onProgress?: (percent: number) => void,
    signal?: AbortSignal,
  ): Promise<CloudinaryDirectUploadResult>;
  finalizeMediaUpload(input: {
    ticketId: string;
    publicId: string;
    version: number | string;
    signature: string;
  }): Promise<{
    mediaId: string;
    resourceType: 'image' | 'video';
    visibility: MediaVisibility;
    deliveryUrls: Record<string, string> | null;
  }>;
  getPrivateMediaUrl(
    mediaId: string,
    variant?: 'thumb400' | 'card800' | 'hero1200' | 'videoStream' | 'videoPoster',
  ): Promise<{ mediaId: string; url: string }>;
  deleteMediaAsset(mediaId: string): Promise<{
    mediaId: string;
    status: 'deleted' | 'cleanup_pending';
    retryJobId?: string;
  }>;
  bulkDeleteMediaAssets(mediaIds: string[]): Promise<BulkDeleteMediaResponse>;
  retryPendingMediaCleanup(): Promise<{
    completedJobs: number;
    failedJobs: number;
    expiredTickets: number;
  }>;

  // M8 — Notifications, Staff RBAC, Audit Logs & Platform Settings
  listNotifications(filters?: {
    limit?: number;
    cursorId?: string;
    status?: NotificationStatus;
    type?: NotificationType;
    search?: string;
  }): Promise<NotificationListResponse>;
  saveNotificationDraft(input: NotificationDraftInput): Promise<{
    notificationId: string;
    status: 'draft';
    topics: NotificationTopic[];
    route: string;
  }>;
  dispatchNotification(input: NotificationDispatchInput): Promise<{
    duplicate: boolean;
    notificationId: string;
    status: NotificationStatus;
    topics: NotificationTopic[];
    route: string;
    acceptedCount?: number;
    failedCount?: number;
    deliveryResults: NotificationDeliveryResult[];
  }>;
  retryNotificationDispatch(notificationId: string): Promise<{
    notificationId: string;
    status: NotificationStatus;
    acceptedCount: number;
    failedCount: number;
    deliveryResults: NotificationDeliveryResult[];
  }>;
  listStaffDirectory(filters?: {
    role?: AdminRole;
    status?: 'active' | 'revoked' | 'all';
    search?: string;
  }): Promise<StaffDirectoryResponse>;
  setAdminRole(input: {
    targetUid: string;
    role: AdminRole;
    displayName: string;
  }): Promise<{ uid: string; role: AdminRole; active: true }>;
  revokeAdminRole(input: {
    targetUid: string;
    reason?: string;
  }): Promise<{ uid: string; active: false }>;
  listActivityLogs(filters?: {
    limit?: number;
    cursorId?: string;
    category?: AuditCategory;
    actorUid?: string;
    dateFromIso?: string;
    dateToIso?: string;
    search?: string;
  }): Promise<AuditLogsResponse>;
  getPlatformSettings(): Promise<PlatformSettingsResponse>;
  updatePlatformSettings(
    input: PlatformSettingsUpdateInput,
  ): Promise<{ updatedKeys: string[] }>;
}

export function normalizeAuthErrorCode(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'code' in err) {
    return String((err as { code?: unknown }).code ?? '');
  }
  return '';
}
