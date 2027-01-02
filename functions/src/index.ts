import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { setGlobalOptions } from 'firebase-functions/v2';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import {
  requireActiveRole,
  revokeAdminRoleService,
  setAdminRoleService,
} from './auth/rbac';
import {
  getDashboardStatsService,
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from './services/platform';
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

const getDb = () => getFirestore();
const getAdminAuth = () => getAuth();

export const healthCheck = onCall({ enforceAppCheck: false }, () => ({
  ok: true,
  service: 'cyberelle-functions',
  phase: '04-m2',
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
    await requireActiveRole(request.auth, getDb(), ['super_admin']);
    const snap = await getDb()
      .collection('admin_roles')
      .orderBy('createdAt', 'desc')
      .limit(100)
      .get();
    return {
      roles: snap.docs.map((doc) => {
        const d = doc.data();
        return {
          uid: doc.id,
          role: d.role,
          active: d.active === true,
          displayName: d.displayName ?? '',
          assignedByUid: d.assignedByUid ?? null,
          createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
          updatedAt: d.updatedAt?.toDate?.()?.toISOString?.() ?? null,
          revokedAt: d.revokedAt?.toDate?.()?.toISOString?.() ?? null,
        };
      }),
    };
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
