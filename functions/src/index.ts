import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { setGlobalOptions } from 'firebase-functions/v2';
import { defineSecret } from 'firebase-functions/params';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import {
  listStaffDirectoryService,
  requireActiveRole,
  revokeAdminRoleService,
  setAdminRoleService,
} from './auth/rbac';
import { listActivityLogsService } from './audit/query';
import {
  FirebaseAdminFcmTransport,
  MockFcmTransport,
  type FcmTransport,
} from './notifications/fcmClient';
import {
  dispatchNotificationService,
  listNotificationsService,
  retryNotificationDispatchService,
  saveNotificationDraftService,
} from './notifications/service';
import {
  HttpCloudinaryClient,
  MockCloudinaryClient,
  type CloudinaryClient,
  type CloudinaryRuntimeConfig,
} from './cloudinary/client';
import {
  bulkDeleteMediaAssetsService,
  getMediaAssetDetailService,
  listMediaLibraryService,
  updateMediaMetadataService,
} from './cloudinary/library';
import {
  createMediaUploadTicketService,
  deleteMediaAssetService,
  finalizeMediaUploadService,
  getCloudinaryUsageService,
  getPrivateMediaUrlService,
  retryPendingMediaCleanupService,
} from './cloudinary/service';
import {
  createPostService,
  deletePostService,
  getPostDetailService,
  listPostsService,
  listPostVersionsService,
  listVerifiedMediaService,
  restorePostVersionService,
  transitionPostStatusService,
  updatePostService,
} from './publishing/posts';
import { runScheduledPublishingService } from './publishing/scheduler';
import {
  deleteTagService,
  listCategoriesService,
  listTagsService,
  toggleCategoryActiveService,
  upsertCategoryService,
  upsertTagService,
} from './publishing/taxonomy';
import {
  getDashboardStatsService,
  getPlatformSettingsService,
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from './services/platform';
import { SlidingWindowRateLimiter } from './services/rateLimit';
import { CLOUDINARY_CLOUD_NAME, CLOUDINARY_UPLOAD_PRESET } from './types/models';

if (getApps().length === 0) {
  initializeApp();
}

// Match the live Firestore database region (me-central1 Doha).
// App Check enforcement stays OFF during monitoring phase until real-device checks pass.
setGlobalOptions({
  region: 'me-central1',
  maxInstances: 5,
});

// Production secrets (Firebase Secret Manager — populated ONLY after Blaze upgrade).
// Never hardcoded, logged, or exposed to Flutter/React clients.
const cloudinaryApiKey = defineSecret('CLOUDINARY_API_KEY');
const cloudinaryApiSecret = defineSecret('CLOUDINARY_API_SECRET');

const getDb = () => getFirestore();
const getAdminAuth = () => getAuth();
const uploadRateLimiter = new SlidingWindowRateLimiter();
const writeRateLimiter = new SlidingWindowRateLimiter();
const mockCloudinary = new MockCloudinaryClient();
const mockFcm = new MockFcmTransport();

function resolveFcmTransport(): FcmTransport {
  if (
    process.env.FCM_MOCK === 'true' ||
    process.env.FUNCTIONS_EMULATOR === 'true'
  ) {
    return mockFcm;
  }
  return new FirebaseAdminFcmTransport();
}

function resolveCloudinaryRuntime(): {
  client: CloudinaryClient;
  config: CloudinaryRuntimeConfig;
} {
  if (process.env.CLOUDINARY_MOCK === 'true') {
    const config: CloudinaryRuntimeConfig = {
      cloudName: CLOUDINARY_CLOUD_NAME,
      uploadPreset: CLOUDINARY_UPLOAD_PRESET,
      apiKey: 'mock-api-key',
      apiSecret: 'mock-api-secret-local-only',
    };
    return { client: mockCloudinary, config };
  }
  const config: CloudinaryRuntimeConfig = {
    cloudName: process.env.CLOUDINARY_CLOUD_NAME || CLOUDINARY_CLOUD_NAME,
    uploadPreset: process.env.CLOUDINARY_UPLOAD_PRESET || CLOUDINARY_UPLOAD_PRESET,
    apiKey: cloudinaryApiKey.value(),
    apiSecret: cloudinaryApiSecret.value(),
  };
  return { client: new HttpCloudinaryClient(config), config };
}

export const healthCheck = onCall({ enforceAppCheck: false }, () => ({
  ok: true,
  service: 'cyberelle-functions',
  phase: '04-m9',
  region: 'me-central1',
  cloudinaryCloudName: CLOUDINARY_CLOUD_NAME,
  cloudinaryUploadPreset: CLOUDINARY_UPLOAD_PRESET,
  timestamp: new Date().toISOString(),
}));

export const getAdminProfile = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return {
      uid: actor.uid,
      role: actor.role,
      displayName: actor.displayName,
    };
  },
);

export const getDashboardStats = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    const isAdmin = actor.role === 'admin' || actor.role === 'super_admin';
    return getDashboardStatsService(getDb(), isAdmin);
  },
);

export const listAdminRoles = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'super_admin',
    ]);
    return listStaffDirectoryService(getDb(), actor, request.data);
  },
);

export const setAdminRole = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'super_admin',
    ]);
    return setAdminRoleService(getAdminAuth(), getDb(), actor, request.data);
  },
);

export const revokeAdminRole = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'super_admin',
    ]);
    return revokeAdminRoleService(getAdminAuth(), getDb(), actor, request.data);
  },
);

export const seedInitialCategories = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return seedDefaultCategoriesService(getDb(), actor);
  },
);

export const updatePlatformSettings = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'super_admin',
    ]);
    try {
      return await updatePlatformSettingsService(getDb(), actor, request.data);
    } catch (err) {
      if (err instanceof HttpsError) throw err;
      throw new HttpsError('internal', 'Failed to update platform settings.');
    }
  },
);

// ---------------------------------------------------------------------------
// Phase 04 M3 — Secure Cloudinary Integration (un4xuu8y / cyberelle_media)
// ---------------------------------------------------------------------------

export const createMediaUploadTicket = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    const { config } = resolveCloudinaryRuntime();
    return createMediaUploadTicketService(
      getDb(),
      actor,
      request.data,
      config,
      uploadRateLimiter,
    );
  },
);

export const finalizeMediaUpload = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    const { client, config } = resolveCloudinaryRuntime();
    return finalizeMediaUploadService(
      getDb(),
      client,
      actor,
      request.data,
      config,
    );
  },
);

export const getPrivateMediaUrl = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    const { config } = resolveCloudinaryRuntime();
    return getPrivateMediaUrlService(getDb(), request.data, config);
  },
);

export const deleteMediaAsset = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    const { client } = resolveCloudinaryRuntime();
    return deleteMediaAssetService(getDb(), client, actor, request.data);
  },
);

export const retryPendingMediaCleanup = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    const { client } = resolveCloudinaryRuntime();
    return retryPendingMediaCleanupService(getDb(), client, actor);
  },
);

export const getCloudinaryUsage = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    const { client } = resolveCloudinaryRuntime();
    return getCloudinaryUsageService(getDb(), client, actor);
  },
);

// ---------------------------------------------------------------------------
// Phase 04 M5 — Dynamic Content Publishing, Taxonomy, Versions & Scheduler
// ---------------------------------------------------------------------------

export const listPosts = onCall({ enforceAppCheck: false }, async (request) => {
  await requireActiveRole(request.auth, getDb(), [
    'editor',
    'admin',
    'super_admin',
  ]);
  return listPostsService(getDb(), request.data);
});

export const getPostDetail = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return getPostDetailService(getDb(), actor, request.data);
  },
);

export const createPost = onCall({ enforceAppCheck: false }, async (request) => {
  const actor = await requireActiveRole(request.auth, getDb(), [
    'editor',
    'admin',
    'super_admin',
  ]);
  return createPostService(getDb(), actor, request.data, writeRateLimiter);
});

export const updatePost = onCall({ enforceAppCheck: false }, async (request) => {
  const actor = await requireActiveRole(request.auth, getDb(), [
    'editor',
    'admin',
    'super_admin',
  ]);
  return updatePostService(getDb(), actor, request.data, writeRateLimiter);
});

export const transitionPostStatus = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return transitionPostStatusService(getDb(), actor, request.data);
  },
);

export const listPostVersions = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return listPostVersionsService(getDb(), request.data);
  },
);

export const restorePostVersion = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return restorePostVersionService(getDb(), actor, request.data);
  },
);

export const deletePost = onCall({ enforceAppCheck: false }, async (request) => {
  const actor = await requireActiveRole(request.auth, getDb(), [
    'admin',
    'super_admin',
  ]);
  return deletePostService(getDb(), actor, request.data);
});

export const runScheduledPublishing = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), ['admin', 'super_admin']);
    return runScheduledPublishingService(getDb());
  },
);

export const scheduledPublishWorker = onSchedule(
  {
    schedule: 'every 5 minutes',
    region: 'me-central1',
    maxInstances: 1,
  },
  async () => {
    await runScheduledPublishingService(getDb());
  },
);

export const listCategories = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return listCategoriesService(getDb());
  },
);

export const upsertCategory = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return upsertCategoryService(getDb(), actor, request.data);
  },
);

export const toggleCategoryActive = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return toggleCategoryActiveService(getDb(), actor, request.data);
  },
);

export const listTags = onCall({ enforceAppCheck: false }, async (request) => {
  await requireActiveRole(request.auth, getDb(), [
    'editor',
    'admin',
    'super_admin',
  ]);
  return listTagsService(getDb());
});

export const upsertTag = onCall({ enforceAppCheck: false }, async (request) => {
  const actor = await requireActiveRole(request.auth, getDb(), [
    'editor',
    'admin',
    'super_admin',
  ]);
  return upsertTagService(getDb(), actor, request.data);
});

export const deleteTag = onCall({ enforceAppCheck: false }, async (request) => {
  const actor = await requireActiveRole(request.auth, getDb(), [
    'admin',
    'super_admin',
  ]);
  return deleteTagService(getDb(), actor, request.data);
});

export const listVerifiedMedia = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return listVerifiedMediaService(getDb(), request.data);
  },
);

// ---------------------------------------------------------------------------
// Phase 04 M6 — Media Library Management (Reuses M3 Upload/Delete/Usage)
// ---------------------------------------------------------------------------

export const listMediaLibrary = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return listMediaLibraryService(getDb(), request.data);
  },
);

export const getMediaAssetDetail = onCall(
  { enforceAppCheck: false },
  async (request) => {
    await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return getMediaAssetDetailService(getDb(), request.data);
  },
);

export const updateMediaMetadata = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return updateMediaMetadataService(getDb(), actor, request.data);
  },
);

export const bulkDeleteMediaAssets = onCall(
  {
    enforceAppCheck: false,
    secrets: [cloudinaryApiKey, cloudinaryApiSecret],
  },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    const { client } = resolveCloudinaryRuntime();
    return bulkDeleteMediaAssetsService(getDb(), client, actor, request.data);
  },
);

// ---------------------------------------------------------------------------
// Phase 04 M8 — Smart Notifications, Audit Log Center & Platform Settings
// ---------------------------------------------------------------------------

export const listNotifications = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return listNotificationsService(getDb(), actor, request.data);
  },
);

export const saveNotificationDraft = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return saveNotificationDraftService(getDb(), actor, request.data);
  },
);

export const dispatchNotification = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return dispatchNotificationService(
      getDb(),
      resolveFcmTransport(),
      actor,
      request.data,
    );
  },
);

export const retryNotificationDispatch = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return retryNotificationDispatchService(
      getDb(),
      resolveFcmTransport(),
      actor,
      request.data,
    );
  },
);

export const listActivityLogs = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'editor',
      'admin',
      'super_admin',
    ]);
    return listActivityLogsService(getDb(), actor, request.data);
  },
);

export const getPlatformSettings = onCall(
  { enforceAppCheck: false },
  async (request) => {
    const actor = await requireActiveRole(request.auth, getDb(), [
      'admin',
      'super_admin',
    ]);
    return getPlatformSettingsService(getDb(), actor);
  },
);
