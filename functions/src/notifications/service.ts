import { createHash } from 'node:crypto';
import { FieldValue, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import {
  NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT,
  NOTIFICATION_HARD_PLATFORM_HOURLY_CAP,
  NOTIFICATION_PER_ADMIN_HOURLY_CAP,
} from '../services/rateLimit';
import {
  ALL_NOTIFICATION_TYPES,
  DEFAULT_ADMIN_SETTINGS,
  type NotificationAudience,
  type NotificationStatus,
  type NotificationTopic,
  type NotificationType,
} from '../types/models';
import {
  dispatchNotificationSchema,
  listNotificationsSchema,
  retryNotificationSchema,
  saveNotificationDraftSchema,
} from '../validation/schemas';
import type { FcmTopicResult, FcmTransport } from './fcmClient';

const RATE_LIMIT_WINDOW_MS = 60 * 60 * 1000;
const MAX_HOURLY_NOTIFICATIONS_CAP = NOTIFICATION_HARD_PLATFORM_HOURLY_CAP;
export const MAX_NOTIFICATION_RETRY_ATTEMPTS = 5;

function extractActiveTimestamps(raw: unknown, windowCutoff: number): number[] {
  if (!Array.isArray(raw)) return [];
  return raw
    .filter((ts): ts is number => typeof ts === 'number' && Number.isFinite(ts))
    .filter((ts) => ts > windowCutoff);
}

export function resolveTopicsForNotification(
  type: NotificationType,
  audience: NotificationAudience,
): NotificationTopic[] {
  let pair: { ar: NotificationTopic; en: NotificationTopic };
  if (type === 'security_alert') {
    pair = { ar: 'security_alerts_ar', en: 'security_alerts_en' };
  } else if (type === 'announcement') {
    pair = { ar: 'announcements_ar', en: 'announcements_en' };
  } else {
    pair = { ar: 'posts_ar', en: 'posts_en' };
  }
  if (audience === 'ar') return [pair.ar];
  if (audience === 'en') return [pair.en];
  return [pair.ar, pair.en];
}

export function buildNotificationRoute(
  type: NotificationType,
  targetPostId: string | null,
): string {
  if (!targetPostId) {
    return 'cyberelle://inbox';
  }
  if (type === 'security_alert') {
    return `cyberelle://alerts/${targetPostId}`;
  }
  if (type === 'announcement') {
    return `cyberelle://announcements/${targetPostId}`;
  }
  return `cyberelle://posts/${targetPostId}`;
}

export function hashIdempotencyKey(key: string): string {
  return createHash('sha256').update(key.trim(), 'utf8').digest('hex').slice(0, 32);
}

interface NotificationRuntimePolicy {
  notificationsEnabled: boolean;
  enabledNotificationCategories: NotificationType[];
  maxNotificationsPerHour: number;
}

async function loadNotificationPolicy(
  db: Firestore,
): Promise<NotificationRuntimePolicy> {
  const snap = await db.collection('platform_settings').doc('admin').get();
  const data = snap.exists ? (snap.data() ?? {}) : {};
  const enabledCats = Array.isArray(data.enabledNotificationCategories)
    ? data.enabledNotificationCategories.filter((c): c is NotificationType =>
        (ALL_NOTIFICATION_TYPES as readonly string[]).includes(String(c)),
      )
    : [...DEFAULT_ADMIN_SETTINGS.enabledNotificationCategories];
  const rawMax =
    typeof data.maxNotificationsPerHour === 'number' &&
    Number.isFinite(data.maxNotificationsPerHour)
      ? Math.floor(data.maxNotificationsPerHour)
      : NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT;
  return {
    notificationsEnabled: data.notificationsEnabled !== false,
    enabledNotificationCategories: enabledCats,
    maxNotificationsPerHour: Math.max(
      1,
      Math.min(MAX_HOURLY_NOTIFICATIONS_CAP, rawMax),
    ),
  };
}

async function assertValidTargetPost(
  db: Firestore,
  targetPostId: string | null,
  nowMs: number = Date.now(),
): Promise<{ titleAr: string; titleEn: string; contentType: string } | null> {
  if (!targetPostId) return null;
  const postSnap = await db.collection('posts').doc(targetPostId).get();
  if (!postSnap.exists) {
    throw new HttpsError(
      'not-found',
      'Referenced target post does not exist.',
    );
  }
  const post = postSnap.data() ?? {};
  const publishedAtMs =
    post.publishedAt instanceof Timestamp
      ? post.publishedAt.toMillis()
      : null;
  if (
    post.status !== 'published' ||
    post.visibility !== 'public' ||
    publishedAtMs === null ||
    publishedAtMs > nowMs
  ) {
    throw new HttpsError(
      'failed-precondition',
      'Notifications may only link to publicly published posts.',
    );
  }
  return {
    titleAr: String(post.titleAr ?? ''),
    titleEn: String(post.titleEn ?? ''),
    contentType: String(post.contentType ?? 'article'),
  };
}

function assertAdminOrSuper(actor: VerifiedStaffActor): void {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can manage notifications.',
    );
  }
}

function serializeNotificationDoc(
  id: string,
  data: Record<string, unknown>,
): Record<string, unknown> {
  const toIso = (val: unknown): string | null => {
    const maybe = val as { toDate?: () => Date } | null | undefined;
    return maybe?.toDate?.()?.toISOString?.() ?? null;
  };
  return {
    id,
    type: String(data.type ?? 'announcement'),
    audience: String(data.audience ?? 'both'),
    titleAr: String(data.titleAr ?? ''),
    titleEn: String(data.titleEn ?? ''),
    bodyAr: String(data.bodyAr ?? ''),
    bodyEn: String(data.bodyEn ?? ''),
    targetPostId: data.targetPostId ? String(data.targetPostId) : null,
    route: String(data.route ?? 'cyberelle://inbox'),
    topics: Array.isArray(data.topics) ? data.topics.map(String) : [],
    status: String(data.status ?? 'draft') as NotificationStatus,
    deliveryResults: Array.isArray(data.deliveryResults)
      ? data.deliveryResults
      : [],
    failedTopics: Array.isArray(data.failedTopics)
      ? data.failedTopics.map(String)
      : [],
    acceptedCount: Number(data.acceptedCount ?? 0),
    failedCount: Number(data.failedCount ?? 0),
    attemptCount: Number(data.attemptCount ?? 0),
    createdByRole: String(data.createdByRole ?? 'admin'),
    dispatchedAt: toIso(data.dispatchedAt),
    createdAt: toIso(data.createdAt),
    updatedAt: toIso(data.updatedAt),
  };
}

export async function listNotificationsService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown = {},
) {
  assertAdminOrSuper(actor);
  const parsed = listNotificationsSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid notification list query.');
  }
  const { limit, cursorId, status, type, search } = parsed.data;

  let query = db
    .collection('notifications')
    .orderBy('createdAt', 'desc')
    .limit(status || type || search ? 100 : limit + 1);

  if (cursorId && !status && !type && !search) {
    const cursorSnap = await db.collection('notifications').doc(cursorId).get();
    if (cursorSnap.exists) {
      query = query.startAfter(cursorSnap);
    }
  }

  const snap = await query.get();
  const term = search?.trim().toLowerCase() ?? '';
  let items = snap.docs.map((doc) =>
    serializeNotificationDoc(doc.id, doc.data() as Record<string, unknown>),
  );
  if (status) items = items.filter((n) => n.status === status);
  if (type) items = items.filter((n) => n.type === type);
  if (term) {
    items = items.filter((n) => {
      const hay =
        `${n.titleAr} ${n.titleEn} ${n.bodyAr} ${n.bodyEn} ${n.targetPostId ?? ''}`.toLowerCase();
      return hay.includes(term);
    });
  }

  const hasMore = items.length > limit;
  const page = hasMore ? items.slice(0, limit) : items;
  const nextCursorId = hasMore ? String(page[page.length - 1]?.id ?? '') : null;

  // Honest aggregate status counts using Firestore `.count()`
  const [draftC, queuedC, acceptedC, partialC, failedC] = await Promise.all([
    db.collection('notifications').where('status', '==', 'draft').count().get(),
    db.collection('notifications').where('status', '==', 'queued').count().get(),
    db.collection('notifications').where('status', '==', 'accepted').count().get(),
    db
      .collection('notifications')
      .where('status', '==', 'partial_failure')
      .count()
      .get(),
    db.collection('notifications').where('status', '==', 'failed').count().get(),
  ]);

  return {
    notifications: page,
    nextCursorId: nextCursorId || null,
    summary: {
      draft: draftC.data().count,
      queued: queuedC.data().count,
      accepted: acceptedC.data().count,
      partialFailure: partialC.data().count,
      failed: failedC.data().count,
    },
  };
}

export async function saveNotificationDraftService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
) {
  assertAdminOrSuper(actor);
  const parsed = saveNotificationDraftSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid notification draft payload.');
  }
  const input = parsed.data;
  await assertValidTargetPost(db, input.targetPostId);

  const topics = resolveTopicsForNotification(input.type, input.audience);
  const route = buildNotificationRoute(input.type, input.targetPostId);
  const ref = input.notificationId
    ? db.collection('notifications').doc(input.notificationId)
    : db.collection('notifications').doc();

  if (input.notificationId) {
    const existing = await ref.get();
    if (!existing.exists) {
      throw new HttpsError('not-found', 'Notification draft not found.');
    }
    if (existing.data()?.status !== 'draft') {
      throw new HttpsError(
        'failed-precondition',
        'Only draft notifications can be edited.',
      );
    }
  }

  const payload = {
    schemaVersion: 1,
    type: input.type,
    audience: input.audience,
    titleAr: input.titleAr,
    titleEn: input.titleEn,
    bodyAr: input.bodyAr,
    bodyEn: input.bodyEn,
    targetPostId: input.targetPostId,
    route,
    topics,
    status: 'draft' as NotificationStatus,
    deliveryResults: [],
    failedTopics: [],
    acceptedCount: 0,
    failedCount: 0,
    attemptCount: 0,
    updatedAt: FieldValue.serverTimestamp(),
  };

  if (input.notificationId) {
    await ref.set(payload, { merge: true });
  } else {
    await ref.set({
      ...payload,
      createdByUid: actor.uid,
      createdByRole: actor.role,
      dispatchedAt: null,
      createdAt: FieldValue.serverTimestamp(),
    });
  }

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'notifications.draft',
    targetType: 'notifications',
    targetId: ref.id,
    summary: `Saved ${input.type} notification draft (${input.audience})`,
    diffKeys: ['type', 'audience', 'titleAr', 'titleEn', 'targetPostId'],
  });

  return {
    notificationId: ref.id,
    status: 'draft' as const,
    topics,
    route,
  };
}

function outcomeToStatus(results: FcmTopicResult[]): NotificationStatus {
  const accepted = results.filter((r) => r.outcome === 'accepted').length;
  if (accepted === results.length && results.length > 0) return 'accepted';
  if (accepted > 0) return 'partial_failure';
  return 'failed';
}

function buildPublicNotificationDoc(params: {
  type: NotificationType;
  audience: NotificationAudience;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
  targetPostId: string | null;
  route: string;
  topics: NotificationTopic[];
  nowMs: number;
}) {
  // Strictly non-PII public inbox document (no UIDs, no emails, no error internals).
  return {
    schemaVersion: 1,
    published: true,
    type: params.type,
    audience: params.audience,
    titleAr: params.titleAr,
    titleEn: params.titleEn,
    bodyAr: params.bodyAr,
    bodyEn: params.bodyEn,
    targetPostId: params.targetPostId,
    route: params.route,
    topics: params.topics,
    publishedAt: Timestamp.fromMillis(params.nowMs),
    createdAt: FieldValue.serverTimestamp(),
  };
}

async function sendToTopics(
  fcm: FcmTransport,
  params: {
    notificationId: string;
    type: NotificationType;
    topics: NotificationTopic[];
    titleAr: string;
    titleEn: string;
    bodyAr: string;
    bodyEn: string;
    targetPostId: string | null;
    route: string;
  },
): Promise<FcmTopicResult[]> {
  const results: FcmTopicResult[] = [];
  for (const topic of params.topics) {
    const isAr = topic.endsWith('_ar');
    const result = await fcm.sendToTopic({
      topic,
      title: isAr ? params.titleAr : params.titleEn,
      body: isAr ? params.bodyAr : params.bodyEn,
      data: {
        notificationId: params.notificationId,
        type: params.type,
        route: params.route,
        postId: params.targetPostId ?? '',
        language: isAr ? 'ar' : 'en',
        topic,
      },
    });
    results.push(result);
  }
  return results;
}

export async function dispatchNotificationService(
  db: Firestore,
  fcm: FcmTransport,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  nowMs: number = Date.now(),
) {
  assertAdminOrSuper(actor);
  const parsed = dispatchNotificationSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      'Invalid notification dispatch payload.',
    );
  }
  const input = parsed.data;

  // Enforce platform kill-switch & category allowlist server-side
  const policy = await loadNotificationPolicy(db);
  if (!policy.notificationsEnabled) {
    throw new HttpsError(
      'failed-precondition',
      'Notifications are currently paused in platform settings.',
    );
  }
  if (!policy.enabledNotificationCategories.includes(input.type)) {
    throw new HttpsError(
      'failed-precondition',
      `Notification category '${input.type}' is currently disabled.`,
    );
  }

  await assertValidTargetPost(db, input.targetPostId, nowMs);

  const topics = resolveTopicsForNotification(input.type, input.audience);
  const route = buildNotificationRoute(input.type, input.targetPostId);
  const idemHash = hashIdempotencyKey(input.idempotencyKey);
  const idemRef = db.collection('notification_idempotency').doc(idemHash);
  const platformBucketRef = db.collection('notification_rate_limits').doc('platform');
  const adminBucketRef = db
    .collection('notification_rate_limits')
    .doc(`admin_${actor.uid}`);
  const platformLimit = policy.maxNotificationsPerHour;
  const perAdminLimit = Math.min(platformLimit, NOTIFICATION_PER_ADMIN_HOURLY_CAP);
  const windowCutoff = nowMs - RATE_LIMIT_WINDOW_MS;

  const notifRef = input.notificationId
    ? db.collection('notifications').doc(input.notificationId)
    : db.collection('notifications').doc();

  // Atomically check idempotency, enforce dual-scope rolling 60-min rate limits
  // (platform-wide + per-admin), and claim notification doc as `queued`.
  let duplicateNotificationId: string | null = null;
  await db.runTransaction(async (tx) => {
    const [idemSnap, platformBucketSnap, adminBucketSnap] = await Promise.all([
      tx.get(idemRef),
      tx.get(platformBucketRef),
      tx.get(adminBucketRef),
    ]);
    const existingDraftSnap = input.notificationId
      ? await tx.get(notifRef)
      : null;

    if (idemSnap.exists) {
      duplicateNotificationId = String(idemSnap.data()?.notificationId ?? '');
      return;
    }

    if (input.notificationId) {
      if (!existingDraftSnap || !existingDraftSnap.exists) {
        throw new HttpsError('not-found', 'Notification draft not found.');
      }
      if (existingDraftSnap.data()?.status !== 'draft') {
        throw new HttpsError(
          'failed-precondition',
          'Only draft notifications can be dispatched directly.',
        );
      }
    }

    const platformActive = extractActiveTimestamps(
      platformBucketSnap.data()?.timestamps,
      windowCutoff,
    );
    if (platformActive.length >= platformLimit) {
      throw new HttpsError(
        'resource-exhausted',
        `Hourly platform notification limit reached (${platformLimit}/hour).`,
      );
    }

    const adminActive = extractActiveTimestamps(
      adminBucketSnap.data()?.timestamps,
      windowCutoff,
    );
    if (adminActive.length >= perAdminLimit) {
      throw new HttpsError(
        'resource-exhausted',
        `Hourly per-administrator notification limit reached (${perAdminLimit}/hour).`,
      );
    }

    tx.set(platformBucketRef, {
      schemaVersion: 1,
      scope: 'platform',
      timestamps: [...platformActive, nowMs],
      updatedAt: FieldValue.serverTimestamp(),
    });

    tx.set(adminBucketRef, {
      schemaVersion: 1,
      scope: 'admin',
      actorUid: actor.uid,
      timestamps: [...adminActive, nowMs],
      updatedAt: FieldValue.serverTimestamp(),
    });

    tx.set(idemRef, {
      schemaVersion: 1,
      notificationId: notifRef.id,
      actorUid: actor.uid,
      createdAt: Timestamp.fromMillis(nowMs),
    });

    tx.set(
      notifRef,
      {
        schemaVersion: 1,
        type: input.type,
        audience: input.audience,
        titleAr: input.titleAr,
        titleEn: input.titleEn,
        bodyAr: input.bodyAr,
        bodyEn: input.bodyEn,
        targetPostId: input.targetPostId,
        route,
        topics,
        idempotencyHash: idemHash,
        status: 'queued',
        deliveryResults: [],
        failedTopics: [],
        acceptedCount: 0,
        failedCount: 0,
        attemptCount: 1,
        createdByUid: actor.uid,
        createdByRole: actor.role,
        dispatchedAt: Timestamp.fromMillis(nowMs),
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  });

  if (duplicateNotificationId) {
    const existingSnap = await db
      .collection('notifications')
      .doc(duplicateNotificationId)
      .get();
    return {
      duplicate: true,
      notificationId: duplicateNotificationId,
      status: String(existingSnap.data()?.status ?? 'accepted'),
      topics,
      route,
      deliveryResults: existingSnap.data()?.deliveryResults ?? [],
    };
  }

  const results = await sendToTopics(fcm, {
    notificationId: notifRef.id,
    type: input.type,
    topics,
    titleAr: input.titleAr,
    titleEn: input.titleEn,
    bodyAr: input.bodyAr,
    bodyEn: input.bodyEn,
    targetPostId: input.targetPostId,
    route,
  });

  const finalStatus = outcomeToStatus(results);
  const failedTopics = results
    .filter((r) => r.outcome !== 'accepted')
    .map((r) => r.topic);
  const acceptedCount = results.filter((r) => r.outcome === 'accepted').length;
  const failedCount = failedTopics.length;

  const batch = db.batch();
  batch.update(notifRef, {
    status: finalStatus,
    deliveryResults: results,
    failedTopics,
    acceptedCount,
    failedCount,
    updatedAt: FieldValue.serverTimestamp(),
  });

  // Publish non-PII inbox record when at least one topic was accepted by FCM
  if (acceptedCount > 0) {
    batch.set(
      db.collection('public_notifications').doc(notifRef.id),
      buildPublicNotificationDoc({
        type: input.type,
        audience: input.audience,
        titleAr: input.titleAr,
        titleEn: input.titleEn,
        bodyAr: input.bodyAr,
        bodyEn: input.bodyEn,
        targetPostId: input.targetPostId,
        route,
        topics,
        nowMs,
      }),
    );

    if (input.targetPostId) {
      // Store notificationSentAt inside confidential editorial subcollection ONLY.
      batch.set(
        db
          .collection('posts')
          .doc(input.targetPostId)
          .collection('editorial')
          .doc('meta'),
        {
          notificationSentAt: Timestamp.fromMillis(nowMs),
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
    }
  }

  if (failedTopics.length > 0) {
    batch.set(db.collection('publishing_jobs').doc(`notification_dispatch_${notifRef.id}`), {
      schemaVersion: 1,
      jobType: 'notification_dispatch',
      targetId: notifRef.id,
      notificationId: notifRef.id,
      status: 'pending',
      runAt: FieldValue.serverTimestamp(),
      failedTopics,
      attempts: 1,
      maxAttempts: 5,
      lastError: null,
      idempotencyKey: `notification_dispatch:${notifRef.id}`,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }

  await batch.commit();

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'notifications.dispatch',
    targetType: 'notifications',
    targetId: notifRef.id,
    summary: `Dispatched ${input.type} (${finalStatus}: ${acceptedCount}/${topics.length} topics accepted)`,
    diffKeys: ['status', 'topics', 'acceptedCount', 'failedCount'],
  });

  return {
    duplicate: false,
    notificationId: notifRef.id,
    status: finalStatus,
    topics,
    route,
    acceptedCount,
    failedCount,
    deliveryResults: results,
  };
}

export async function retryNotificationDispatchService(
  db: Firestore,
  fcm: FcmTransport,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  nowMs: number = Date.now(),
) {
  assertAdminOrSuper(actor);
  const parsed = retryNotificationSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid retry request.');
  }
  const { notificationId } = parsed.data;

  const policy = await loadNotificationPolicy(db);
  if (!policy.notificationsEnabled) {
    throw new HttpsError(
      'failed-precondition',
      'Notifications are currently paused in platform settings.',
    );
  }

  const ref = db.collection('notifications').doc(notificationId);
  const platformBucketRef = db.collection('notification_rate_limits').doc('platform');
  const adminBucketRef = db
    .collection('notification_rate_limits')
    .doc(`admin_${actor.uid}`);
  const platformLimit = policy.maxNotificationsPerHour;
  const perAdminLimit = Math.min(platformLimit, NOTIFICATION_PER_ADMIN_HOURLY_CAP);
  const windowCutoff = nowMs - RATE_LIMIT_WINDOW_MS;

  // Atomically claim retry slot, enforce MAX_NOTIFICATION_RETRY_ATTEMPTS, and
  // consume dual-scope rolling 60m rate-limit buckets so repeated retries cannot
  // bypass platform/per-admin protection or double-send topics concurrently.
  const claimed = await db.runTransaction(async (tx) => {
    const [snap, platformBucketSnap, adminBucketSnap] = await Promise.all([
      tx.get(ref),
      tx.get(platformBucketRef),
      tx.get(adminBucketRef),
    ]);
    if (!snap.exists) {
      throw new HttpsError('not-found', 'Notification not found.');
    }
    const data = snap.data() ?? {};
    const status = String(data.status ?? '');
    if (status !== 'failed' && status !== 'partial_failure') {
      throw new HttpsError(
        'failed-precondition',
        `Cannot retry notification in status '${status}'.`,
      );
    }
    const attemptCount = Number(data.attemptCount ?? 0);
    if (attemptCount >= MAX_NOTIFICATION_RETRY_ATTEMPTS) {
      throw new HttpsError(
        'failed-precondition',
        `Maximum retry attempts reached (${MAX_NOTIFICATION_RETRY_ATTEMPTS}).`,
      );
    }
    const type = String(data.type ?? 'announcement') as NotificationType;
    if (!policy.enabledNotificationCategories.includes(type)) {
      throw new HttpsError(
        'failed-precondition',
        `Notification category '${type}' is currently disabled.`,
      );
    }
    const retryTopics = (
      Array.isArray(data.failedTopics) ? data.failedTopics : []
    ).map(String) as NotificationTopic[];
    if (retryTopics.length === 0) {
      throw new HttpsError(
        'failed-precondition',
        'No failed topics remain to retry.',
      );
    }

    const platformActive = extractActiveTimestamps(
      platformBucketSnap.data()?.timestamps,
      windowCutoff,
    );
    if (platformActive.length >= platformLimit) {
      throw new HttpsError(
        'resource-exhausted',
        `Hourly platform notification limit reached (${platformLimit}/hour).`,
      );
    }

    const adminActive = extractActiveTimestamps(
      adminBucketSnap.data()?.timestamps,
      windowCutoff,
    );
    if (adminActive.length >= perAdminLimit) {
      throw new HttpsError(
        'resource-exhausted',
        `Hourly per-administrator notification limit reached (${perAdminLimit}/hour).`,
      );
    }

    tx.set(platformBucketRef, {
      schemaVersion: 1,
      scope: 'platform',
      timestamps: [...platformActive, nowMs],
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.set(adminBucketRef, {
      schemaVersion: 1,
      scope: 'admin',
      actorUid: actor.uid,
      timestamps: [...adminActive, nowMs],
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.update(ref, {
      status: 'queued',
      updatedAt: FieldValue.serverTimestamp(),
    });
    return { data, type, retryTopics };
  });

  const { data, type, retryTopics } = claimed;
  const prevResults = (Array.isArray(data.deliveryResults)
    ? data.deliveryResults
    : []) as FcmTopicResult[];
  const acceptedBefore = prevResults.filter((r) => r.outcome === 'accepted');

  const retryResults = await sendToTopics(fcm, {
    notificationId,
    type,
    topics: retryTopics,
    titleAr: String(data.titleAr ?? ''),
    titleEn: String(data.titleEn ?? ''),
    bodyAr: String(data.bodyAr ?? ''),
    bodyEn: String(data.bodyEn ?? ''),
    targetPostId: data.targetPostId ? String(data.targetPostId) : null,
    route: String(data.route ?? 'cyberelle://inbox'),
  });

  const mergedResults = [...acceptedBefore, ...retryResults];
  const finalStatus = outcomeToStatus(mergedResults);
  const remainingFailed = retryResults
    .filter((r) => r.outcome !== 'accepted')
    .map((r) => r.topic);
  const acceptedCount = mergedResults.filter(
    (r) => r.outcome === 'accepted',
  ).length;
  const failedCount = remainingFailed.length;

  const batch = db.batch();
  batch.update(ref, {
    status: finalStatus,
    deliveryResults: mergedResults,
    failedTopics: remainingFailed,
    acceptedCount,
    failedCount,
    attemptCount: FieldValue.increment(1),
    updatedAt: FieldValue.serverTimestamp(),
  });

  if (acceptedCount > 0) {
    batch.set(
      db.collection('public_notifications').doc(notificationId),
      buildPublicNotificationDoc({
        type,
        audience: String(data.audience ?? 'both') as NotificationAudience,
        titleAr: String(data.titleAr ?? ''),
        titleEn: String(data.titleEn ?? ''),
        bodyAr: String(data.bodyAr ?? ''),
        bodyEn: String(data.bodyEn ?? ''),
        targetPostId: data.targetPostId ? String(data.targetPostId) : null,
        route: String(data.route ?? 'cyberelle://inbox'),
        topics: (Array.isArray(data.topics)
          ? data.topics.map(String)
          : retryTopics) as NotificationTopic[],
        nowMs,
      }),
      { merge: true },
    );
  }

  const pendingJobs = await db
    .collection('publishing_jobs')
    .where('notificationId', '==', notificationId)
    .get();
  for (const jobDoc of pendingJobs.docs) {
    batch.update(jobDoc.ref, {
      status: remainingFailed.length === 0 ? 'completed' : 'pending',
      failedTopics: remainingFailed,
      attempts: FieldValue.increment(1),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }

  await batch.commit();

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'notifications.retry',
    targetType: 'notifications',
    targetId: notificationId,
    summary: `Retried ${retryTopics.length} topic(s) (${finalStatus}: ${acceptedCount}/${mergedResults.length} accepted)`,
    diffKeys: ['status', 'failedTopics', 'acceptedCount'],
  });

  return {
    notificationId,
    status: finalStatus,
    acceptedCount,
    failedCount,
    deliveryResults: mergedResults,
  };
}
