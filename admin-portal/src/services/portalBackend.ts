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
}

export function normalizeAuthErrorCode(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'code' in err) {
    return String((err as { code?: unknown }).code ?? '');
  }
  return '';
}
