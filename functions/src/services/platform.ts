import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import {
  ALL_NOTIFICATION_TYPES,
  CLOUDINARY_CLOUD_NAME,
  CLOUDINARY_UPLOAD_PRESET,
  DEFAULT_ADMIN_SETTINGS,
  DEFAULT_CATEGORIES,
  DEFAULT_PUBLIC_SETTINGS,
} from '../types/models';
import { platformSettingsUpdateSchema } from '../validation/schemas';

/**
 * Idempotently seeds the 10 approved bilingual categories and default
 * platform settings without overwriting existing customized records.
 */
export async function seedDefaultCategoriesService(
  db: Firestore,
  actor: VerifiedStaffActor,
): Promise<{ createdCategories: number; seededSettings: boolean }> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can seed categories.',
    );
  }

  let createdCategories = 0;
  let seededSettings = false;
  const batch = db.batch();

  for (const cat of DEFAULT_CATEGORIES) {
    const ref = db.collection('categories').doc(cat.id);
    const snap = await ref.get();
    if (!snap.exists) {
      batch.set(ref, {
        schemaVersion: 1,
        slug: cat.slug,
        nameAr: cat.nameAr,
        nameEn: cat.nameEn,
        descriptionAr: cat.descriptionAr,
        descriptionEn: cat.descriptionEn,
        iconKey: cat.iconKey,
        accentColorKey: cat.accentColorKey,
        sortOrder: cat.sortOrder,
        active: true,
        postCount: 0,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      createdCategories++;
    }
  }

  const publicRef = db.collection('platform_settings').doc('public');
  if (!(await publicRef.get()).exists) {
    batch.set(publicRef, {
      ...DEFAULT_PUBLIC_SETTINGS,
      updatedAt: FieldValue.serverTimestamp(),
    });
    seededSettings = true;
  }

  const adminRef = db.collection('platform_settings').doc('admin');
  if (!(await adminRef.get()).exists) {
    batch.set(adminRef, {
      ...DEFAULT_ADMIN_SETTINGS,
      updatedAt: FieldValue.serverTimestamp(),
      updatedByUid: actor.uid,
    });
    seededSettings = true;
  }

  if (createdCategories > 0 || seededSettings) {
    await batch.commit();
    await writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'platform.seed',
      targetType: 'categories',
      targetId: 'defaults',
      summary: `Seeded ${createdCategories} categories (settings=${seededSettings})`,
      diffKeys: ['categories', 'platform_settings'],
    });
  }

  return { createdCategories, seededSettings };
}

export interface DashboardStatsResult {
  usersCount: number;
  postsPublished: number;
  postsDraft: number;
  postsInReview: number;
  postsScheduled: number;
  postsArchived: number;
  mediaReadyCount: number;
  categoriesCount: number;
  tagsCount: number;
  recentLogs: Array<Record<string, unknown>>;
}

/**
 * Honest aggregate dashboard KPIs via Firestore `.count()` aggregations.
 * Never fabricates analytics and never returns personal user PII.
 */
export async function getDashboardStatsService(
  db: Firestore,
  includeUserAndLogDetails: boolean,
): Promise<DashboardStatsResult> {
  const [
    usersSnap,
    publishedSnap,
    draftSnap,
    reviewSnap,
    scheduledSnap,
    archivedSnap,
    mediaSnap,
    categoriesSnap,
    tagsSnap,
  ] = await Promise.all([
    includeUserAndLogDetails
      ? db.collection('users').count().get()
      : Promise.resolve(null),
    db.collection('posts').where('status', '==', 'published').count().get(),
    db.collection('posts').where('status', '==', 'draft').count().get(),
    db.collection('posts').where('status', '==', 'in_review').count().get(),
    db.collection('posts').where('status', '==', 'scheduled').count().get(),
    db.collection('posts').where('status', '==', 'archived').count().get(),
    db.collection('media').where('status', '==', 'ready').count().get(),
    db.collection('categories').where('active', '==', true).count().get(),
    db.collection('tags').where('active', '==', true).count().get(),
  ]);

  let recentLogs: Array<Record<string, unknown>> = [];
  if (includeUserAndLogDetails) {
    const logsSnap = await db
      .collection('admin_activity_logs')
      .orderBy('createdAt', 'desc')
      .limit(10)
      .get();
    recentLogs = logsSnap.docs.map((d) => {
      const data = d.data();
      return {
        id: d.id,
        actorRole: data.actorRole,
        action: data.action,
        targetType: data.targetType,
        targetId: data.targetId,
        summary: data.summary,
        createdAt: data.createdAt?.toDate?.()?.toISOString?.() ?? null,
      };
    });
  }

  return {
    usersCount: usersSnap ? usersSnap.data().count : 0,
    postsPublished: publishedSnap.data().count,
    postsDraft: draftSnap.data().count,
    postsInReview: reviewSnap.data().count,
    postsScheduled: scheduledSnap.data().count,
    postsArchived: archivedSnap.data().count,
    mediaReadyCount: mediaSnap.data().count,
    categoriesCount: categoriesSnap.data().count,
    tagsCount: tagsSnap.data().count,
    recentLogs,
  };
}

export async function getPlatformSettingsService(
  db: Firestore,
  actor: VerifiedStaffActor,
) {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can inspect platform settings.',
    );
  }

  const [publicSnap, adminSnap] = await Promise.all([
    db.collection('platform_settings').doc('public').get(),
    db.collection('platform_settings').doc('admin').get(),
  ]);

  const pub = publicSnap.exists ? (publicSnap.data() ?? {}) : {};
  const adm = adminSnap.exists ? (adminSnap.data() ?? {}) : {};

  return {
    publicSettings: {
      publishingEnabled: pub.publishingEnabled !== false,
      schedulingEnabled: pub.schedulingEnabled !== false,
      featuredPostLimit:
        typeof pub.featuredPostLimit === 'number'
          ? pub.featuredPostLimit
          : DEFAULT_PUBLIC_SETTINGS.featuredPostLimit,
      maintenanceBannerAr:
        typeof pub.maintenanceBannerAr === 'string'
          ? pub.maintenanceBannerAr
          : null,
      maintenanceBannerEn:
        typeof pub.maintenanceBannerEn === 'string'
          ? pub.maintenanceBannerEn
          : null,
    },
    adminSettings: {
      maxImageBytes:
        typeof adm.maxImageBytes === 'number'
          ? adm.maxImageBytes
          : DEFAULT_ADMIN_SETTINGS.maxImageBytes,
      maxImageMegapixels:
        typeof adm.maxImageMegapixels === 'number'
          ? adm.maxImageMegapixels
          : DEFAULT_ADMIN_SETTINGS.maxImageMegapixels,
      maxVideoBytes:
        typeof adm.maxVideoBytes === 'number'
          ? adm.maxVideoBytes
          : DEFAULT_ADMIN_SETTINGS.maxVideoBytes,
      maxVideoDurationSec:
        typeof adm.maxVideoDurationSec === 'number'
          ? adm.maxVideoDurationSec
          : DEFAULT_ADMIN_SETTINGS.maxVideoDurationSec,
      cloudinaryWarnPercent:
        typeof adm.cloudinaryWarnPercent === 'number'
          ? adm.cloudinaryWarnPercent
          : DEFAULT_ADMIN_SETTINGS.cloudinaryWarnPercent,
      notificationsEnabled: adm.notificationsEnabled !== false,
      enabledNotificationCategories: Array.isArray(
        adm.enabledNotificationCategories,
      )
        ? adm.enabledNotificationCategories.filter((c): c is string =>
            (ALL_NOTIFICATION_TYPES as readonly string[]).includes(String(c)),
          )
        : [...DEFAULT_ADMIN_SETTINGS.enabledNotificationCategories],
      maxNotificationsPerHour:
        typeof adm.maxNotificationsPerHour === 'number'
          ? adm.maxNotificationsPerHour
          : DEFAULT_ADMIN_SETTINGS.maxNotificationsPerHour,
    },
    environment: {
      projectId: 'cyberelle-security',
      region: 'me-central1',
      plan: 'Spark (Free) — Local/Emulator mode',
      appCheckMode: 'monitoring',
      cloudinaryCloudName: CLOUDINARY_CLOUD_NAME,
      cloudinaryUploadPreset: CLOUDINARY_UPLOAD_PRESET,
      canEdit: actor.role === 'super_admin',
    },
    updatedAt:
      adm.updatedAt?.toDate?.()?.toISOString?.() ??
      pub.updatedAt?.toDate?.()?.toISOString?.() ??
      null,
  };
}

export async function updatePlatformSettingsService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ updatedKeys: string[] }> {
  if (actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only super_admin can update platform settings.',
    );
  }

  const parsed = platformSettingsUpdateSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid settings update payload.');
  }

  const data = parsed.data;
  const publicPatch: Record<string, unknown> = {};
  const adminPatch: Record<string, unknown> = {};

  for (const key of [
    'publishingEnabled',
    'schedulingEnabled',
    'featuredPostLimit',
    'maintenanceBannerAr',
    'maintenanceBannerEn',
  ] as const) {
    if (key in data && data[key] !== undefined) {
      publicPatch[key] = data[key];
    }
  }

  for (const key of [
    'maxImageBytes',
    'maxImageMegapixels',
    'maxVideoBytes',
    'maxVideoDurationSec',
    'cloudinaryWarnPercent',
    'notificationsEnabled',
    'enabledNotificationCategories',
    'maxNotificationsPerHour',
  ] as const) {
    if (key in data && data[key] !== undefined) {
      adminPatch[key] = data[key];
    }
  }

  const updatedKeys = [...Object.keys(publicPatch), ...Object.keys(adminPatch)];
  if (updatedKeys.length === 0) {
    return { updatedKeys: [] };
  }

  const batch = db.batch();
  if (Object.keys(publicPatch).length > 0) {
    batch.set(
      db.collection('platform_settings').doc('public'),
      {
        schemaVersion: 1,
        ...publicPatch,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  }
  if (Object.keys(adminPatch).length > 0) {
    batch.set(
      db.collection('platform_settings').doc('admin'),
      {
        schemaVersion: 1,
        ...adminPatch,
        updatedAt: FieldValue.serverTimestamp(),
        updatedByUid: actor.uid,
      },
      { merge: true },
    );
  }
  await batch.commit();

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'settings.update',
    targetType: 'platform_settings',
    targetId: 'global',
    summary: `Updated platform settings: ${updatedKeys.join(', ')}`,
    diffKeys: updatedKeys,
  });

  return { updatedKeys };
}
