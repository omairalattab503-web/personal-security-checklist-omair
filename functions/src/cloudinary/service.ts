import { randomBytes } from 'node:crypto';
import { FieldValue, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { z } from 'zod';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import {
  RATE_LIMIT_RULES,
  SlidingWindowRateLimiter,
} from '../services/rateLimit';
import {
  CLOUDINARY_HARD_MAX_IMAGE_BYTES,
  CLOUDINARY_HARD_MAX_VIDEO_BYTES,
  DEFAULT_ADMIN_SETTINGS,
  DEFAULT_ALLOWED_IMAGE_MIMES,
  DEFAULT_ALLOWED_VIDEO_MIMES,
  type MediaResourceType,
} from '../types/models';
import { docIdSchema, plainTextSchema } from '../validation/schemas';
import type {
  CloudinaryClient,
  CloudinaryDeliveryType,
  CloudinaryRuntimeConfig,
} from './client';
import {
  buildExpiringPrivateDownloadUrl,
  buildPublicImageDeliveryUrls,
  buildPublicVideoDeliveryUrls,
  buildSignedPrivateDeliveryUrl,
  isValidCloudinaryPublicId,
  signCloudinaryParams,
  verifyCloudinaryUploadSignature,
} from './signing';

const TICKET_TTL_MS = 10 * 60 * 1000; // 10 minutes
const USAGE_CACHE_TTL_MS = 60 * 60 * 1000; // 60 minutes
const MAX_VIDEO_HEIGHT = 1080;

const ALLOWED_IMAGE_FORMATS = new Set(['jpg', 'jpeg', 'png', 'webp', 'avif']);
const ALLOWED_VIDEO_FORMATS = new Set(['mp4', 'webm']);

const MIME_TO_FORMATS: Record<string, readonly string[]> = {
  'image/jpeg': ['jpg', 'jpeg'],
  'image/png': ['png'],
  'image/webp': ['webp'],
  'image/avif': ['avif'],
  'video/mp4': ['mp4'],
  'video/webm': ['webm'],
};

export const createUploadTicketInputSchema = z
  .object({
    resourceType: z.enum(['image', 'video']),
    mimeType: z.string().trim().min(3).max(60),
    declaredBytes: z.number().int().positive(),
    fileName: plainTextSchema(1, 160),
    visibility: z.enum(['public', 'private']).default('public'),
    altAr: plainTextSchema(0, 240).default(''),
    altEn: plainTextSchema(0, 240).default(''),
  })
  .strict();

export const finalizeUploadInputSchema = z
  .object({
    ticketId: docIdSchema,
    publicId: z.string().trim().min(1).max(256),
    version: z.union([z.number().int().positive(), z.string().regex(/^\d+$/)]),
    signature: z.string().trim().min(8).max(128),
  })
  .strict();

export const privateMediaUrlInputSchema = z
  .object({
    mediaId: docIdSchema,
    variant: z
      .enum(['thumb400', 'card800', 'hero1200', 'videoStream', 'videoPoster'])
      .default('hero1200'),
    mode: z
      .enum(['expiring_download', 'authenticated_cdn'])
      .default('expiring_download'),
  })
  .strict();

export const deleteMediaInputSchema = z
  .object({
    mediaId: docIdSchema,
  })
  .strict();

interface EffectiveMediaCaps {
  maxImageBytes: number;
  maxImageMegapixels: number;
  maxVideoBytes: number;
  maxVideoDurationSec: number;
  allowedImageMimes: readonly string[];
  allowedVideoMimes: readonly string[];
  cloudinaryWarnPercent: number;
}

async function loadMediaCaps(db: Firestore): Promise<EffectiveMediaCaps> {
  const snap = await db.collection('platform_settings').doc('admin').get();
  const d = snap.exists ? snap.data() ?? {} : {};
  return {
    maxImageBytes: Math.min(
      Number(d.maxImageBytes ?? DEFAULT_ADMIN_SETTINGS.maxImageBytes),
      CLOUDINARY_HARD_MAX_IMAGE_BYTES,
    ),
    maxImageMegapixels: Math.min(
      Number(d.maxImageMegapixels ?? DEFAULT_ADMIN_SETTINGS.maxImageMegapixels),
      25,
    ),
    maxVideoBytes: Math.min(
      Number(d.maxVideoBytes ?? DEFAULT_ADMIN_SETTINGS.maxVideoBytes),
      CLOUDINARY_HARD_MAX_VIDEO_BYTES,
    ),
    maxVideoDurationSec: Math.min(
      Number(d.maxVideoDurationSec ?? DEFAULT_ADMIN_SETTINGS.maxVideoDurationSec),
      300,
    ),
    allowedImageMimes: Array.isArray(d.allowedImageMimes)
      ? d.allowedImageMimes.map(String)
      : DEFAULT_ALLOWED_IMAGE_MIMES,
    allowedVideoMimes: Array.isArray(d.allowedVideoMimes)
      ? d.allowedVideoMimes.map(String)
      : DEFAULT_ALLOWED_VIDEO_MIMES,
    cloudinaryWarnPercent: Number(
      d.cloudinaryWarnPercent ?? DEFAULT_ADMIN_SETTINGS.cloudinaryWarnPercent,
    ),
  };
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
    public_id: string;
    timestamp: number;
    type: CloudinaryDeliveryType;
    upload_preset: string;
  };
  expiresAtIso: string;
}

/**
 * Generates a single-use, 10-minute signed upload authorization ticket locked
 * to preset `cyberelle_media`, folder `cyberelle/...`, and `overwrite: false`.
 * Never exposes `apiSecret`.
 */
export async function createMediaUploadTicketService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  config: CloudinaryRuntimeConfig,
  rateLimiter: SlidingWindowRateLimiter,
  nowMs: number = Date.now(),
): Promise<UploadTicketResponse> {
  const limit = rateLimiter.consume(
    `upload:${actor.uid}`,
    RATE_LIMIT_RULES.createUploadTicket,
    nowMs,
  );
  if (!limit.allowed) {
    throw new HttpsError(
      'resource-exhausted',
      'Upload ticket rate limit exceeded. Please try again later.',
    );
  }

  const parsed = createUploadTicketInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid upload ticket request.');
  }
  const { resourceType, mimeType, declaredBytes, fileName, visibility, altAr, altEn } =
    parsed.data;

  const caps = await loadMediaCaps(db);
  const normalizedMime = mimeType.toLowerCase();
  const allowedMimes =
    resourceType === 'image' ? caps.allowedImageMimes : caps.allowedVideoMimes;
  if (!allowedMimes.includes(normalizedMime)) {
    throw new HttpsError(
      'invalid-argument',
      `MIME type '${normalizedMime}' is not allowed for ${resourceType} uploads.`,
    );
  }

  const maxBytes =
    resourceType === 'image' ? caps.maxImageBytes : caps.maxVideoBytes;
  if (declaredBytes > maxBytes) {
    throw new HttpsError(
      'invalid-argument',
      `File exceeds configured limit (${maxBytes} bytes).`,
    );
  }

  const deliveryType: CloudinaryDeliveryType =
    visibility === 'private' ? 'authenticated' : 'upload';
  const assetFolder = `cyberelle/${visibility}/${resourceType}s`;
  const ticketRef = db.collection('media_upload_tickets').doc();
  const timestamp = Math.floor(nowMs / 1000);
  const expiresAtMs = nowMs + TICKET_TTL_MS;
  // Server-generated unique public_id paired with overwrite: 'false' prevents
  // Cloudinary-side signature replay for orphaned uploads.
  const expectedPublicId = `cyberelle_${randomBytes(12).toString('hex')}`;

  const signedParams = {
    asset_folder: assetFolder,
    context: `ticket=${ticketRef.id}|uid=${actor.uid}`,
    overwrite: 'false' as const,
    public_id: expectedPublicId,
    timestamp,
    type: deliveryType,
    upload_preset: config.uploadPreset,
  };
  const signature = signCloudinaryParams(signedParams, config.apiSecret);

  await ticketRef.set({
    schemaVersion: 1,
    actorUid: actor.uid,
    resourceType,
    visibility,
    deliveryType,
    expectedMimeType: normalizedMime,
    expectedPublicId,
    declaredBytes,
    fileName,
    altAr,
    altEn,
    folder: assetFolder,
    uploadPreset: config.uploadPreset,
    status: 'pending',
    expiresAt: Timestamp.fromMillis(expiresAtMs),
    consumedMediaId: null,
    createdAt: FieldValue.serverTimestamp(),
  });

  return {
    ticketId: ticketRef.id,
    cloudName: config.cloudName,
    apiKey: config.apiKey,
    uploadUrl: `https://api.cloudinary.com/v1_1/${config.cloudName}/${resourceType}/upload`,
    timestamp,
    signature,
    signedParams,
    expiresAtIso: new Date(expiresAtMs).toISOString(),
  };
}

/**
 * Verifies uploaded Cloudinary asset server-side (signature + authoritative
 * Admin API metadata inspection) and writes `/media/{mediaId}`.
 * Any mismatch immediately destroys the asset on Cloudinary and rejects the ticket.
 */
export async function finalizeMediaUploadService(
  db: Firestore,
  cloudinary: CloudinaryClient,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  config: CloudinaryRuntimeConfig,
  nowMs: number = Date.now(),
): Promise<{
  mediaId: string;
  resourceType: MediaResourceType;
  visibility: 'public' | 'private';
  deliveryUrls: Record<string, string> | null;
}> {
  const parsed = finalizeUploadInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid finalize upload payload.');
  }
  const { ticketId, publicId, version, signature } = parsed.data;

  if (!isValidCloudinaryPublicId(publicId)) {
    throw new HttpsError('invalid-argument', 'Invalid Cloudinary public ID.');
  }

  const ticketRef = db.collection('media_upload_tickets').doc(ticketId);
  const ticketSnap = await ticketRef.get();
  if (!ticketSnap.exists) {
    throw new HttpsError('not-found', 'Upload ticket not found.');
  }
  const ticket = ticketSnap.data() ?? {};

  if (ticket.actorUid !== actor.uid) {
    throw new HttpsError('permission-denied', 'Upload ticket belongs to another user.');
  }
  if (ticket.status !== 'pending') {
    throw new HttpsError('failed-precondition', 'Upload ticket has already been processed.');
  }
  if (
    typeof ticket.expectedPublicId === 'string' &&
    ticket.expectedPublicId.length > 0 &&
    publicId !== ticket.expectedPublicId
  ) {
    throw new HttpsError(
      'permission-denied',
      'Uploaded asset public_id does not match the authorized ticket.',
    );
  }

  const expiresAtMs = ticket.expiresAt?.toMillis?.() ?? 0;
  if (expiresAtMs < nowMs) {
    await ticketRef.update({ status: 'expired' });
    throw new HttpsError('deadline-exceeded', 'Upload ticket has expired.');
  }

  const sigValid = verifyCloudinaryUploadSignature(
    publicId,
    version,
    signature,
    config.apiSecret,
  );
  if (!sigValid) {
    await ticketRef.update({ status: 'rejected' });
    await writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'media.upload_rejected',
      targetType: 'media_upload_tickets',
      targetId: ticketId,
      summary: 'Rejected upload: invalid Cloudinary signature',
      diffKeys: ['status'],
    });
    throw new HttpsError('permission-denied', 'Invalid Cloudinary upload signature.');
  }

  const resourceType = ticket.resourceType as MediaResourceType;
  const deliveryType = ticket.deliveryType as CloudinaryDeliveryType;
  const visibility = (ticket.visibility === 'private' ? 'private' : 'public') as
    | 'public'
    | 'private';

  const meta = await cloudinary.getResource(publicId, resourceType, deliveryType);
  if (!meta) {
    await ticketRef.update({ status: 'rejected' });
    throw new HttpsError('not-found', 'Uploaded asset not found in Cloudinary.');
  }

  const caps = await loadMediaCaps(db);
  const rejectAsset = async (reason: string): Promise<never> => {
    await cloudinary.destroyResource(publicId, resourceType, deliveryType);
    await ticketRef.update({ status: 'rejected' });
    await writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'media.upload_rejected',
      targetType: 'media_upload_tickets',
      targetId: ticketId,
      summary: `Rejected & destroyed upload: ${reason}`,
      diffKeys: ['status'],
    });
    throw new HttpsError('invalid-argument', `Uploaded asset rejected: ${reason}`);
  };

  if (!meta.assetFolder.startsWith('cyberelle/')) {
    return rejectAsset('unexpected asset folder');
  }
  if (
    typeof ticket.expectedPublicId === 'string' &&
    ticket.expectedPublicId.length > 0 &&
    meta.publicId !== ticket.expectedPublicId
  ) {
    return rejectAsset('asset public_id mismatch');
  }

  const allowedFormats =
    resourceType === 'image' ? ALLOWED_IMAGE_FORMATS : ALLOWED_VIDEO_FORMATS;
  if (!allowedFormats.has(meta.format)) {
    return rejectAsset(`disallowed format '${meta.format}'`);
  }

  const expectedFormats = MIME_TO_FORMATS[String(ticket.expectedMimeType)] ?? [];
  if (expectedFormats.length > 0 && !expectedFormats.includes(meta.format)) {
    return rejectAsset(
      `format '${meta.format}' does not match declared MIME '${ticket.expectedMimeType}'`,
    );
  }

  const maxBytes =
    resourceType === 'image' ? caps.maxImageBytes : caps.maxVideoBytes;
  if (meta.bytes <= 0 || meta.bytes > maxBytes) {
    return rejectAsset(`size ${meta.bytes} exceeds cap ${maxBytes}`);
  }

  if (resourceType === 'image') {
    const megapixels = (meta.width * meta.height) / 1_000_000;
    if (meta.width <= 0 || meta.height <= 0 || megapixels > caps.maxImageMegapixels) {
      return rejectAsset(
        `resolution ${meta.width}x${meta.height} exceeds ${caps.maxImageMegapixels} MP`,
      );
    }
  } else {
    if (meta.height > MAX_VIDEO_HEIGHT) {
      return rejectAsset(`video height ${meta.height}p exceeds ${MAX_VIDEO_HEIGHT}p`);
    }
    if (
      meta.durationSec === null ||
      meta.durationSec <= 0 ||
      meta.durationSec > caps.maxVideoDurationSec
    ) {
      return rejectAsset(
        `video duration ${meta.durationSec ?? 0}s exceeds ${caps.maxVideoDurationSec}s`,
      );
    }
  }

  const deliveryUrls: Record<string, string> | null =
    visibility === 'private'
      ? null
      : resourceType === 'image'
        ? { ...buildPublicImageDeliveryUrls(meta.publicId, config.cloudName) }
        : { ...buildPublicVideoDeliveryUrls(meta.publicId, config.cloudName) };

  const mediaRef = db.collection('media').doc();
  await db.runTransaction(async (tx) => {
    const freshTicket = await tx.get(ticketRef);
    if (!freshTicket.exists || freshTicket.data()?.status !== 'pending') {
      throw new HttpsError(
        'failed-precondition',
        'Upload ticket has already been consumed.',
      );
    }
    tx.set(mediaRef, {
      schemaVersion: 1,
      fileName: String(ticket.fileName ?? ''),
      cloudinaryPublicId: meta.publicId,
      resourceType,
      visibility,
      deliveryType,
      format: meta.format,
      mimeType: String(ticket.expectedMimeType),
      bytes: meta.bytes,
      width: meta.width,
      height: meta.height,
      durationSec: meta.durationSec,
      secureUrl: visibility === 'public' ? meta.secureUrl : null,
      deliveryUrls,
      folder: meta.assetFolder,
      altAr: String(ticket.altAr ?? ''),
      altEn: String(ticket.altEn ?? ''),
      status: 'ready',
      referencedByPostIds: [],
      referenceCount: 0,
      uploadedByUid: actor.uid,
      uploadedByDisplayName: actor.displayName,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
      deletedAt: null,
    });
    tx.update(ticketRef, {
      status: 'consumed',
      consumedMediaId: mediaRef.id,
    });
  });

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'media.upload',
    targetType: 'media',
    targetId: mediaRef.id,
    summary: `Verified ${visibility} ${resourceType} (${meta.format}, ${meta.bytes} B)`,
    diffKeys: ['status', 'cloudinaryPublicId', 'visibility'],
  });

  return {
    mediaId: mediaRef.id,
    resourceType,
    visibility,
    deliveryUrls,
  };
}

const PRIVATE_URL_TTL_SEC = 15 * 60; // 15 minutes

/**
 * Mints a private Cloudinary delivery URL for staff previewing private media.
 *
 * Defaults to Cloudinary Free-Plan-supported `private_download_url` with
 * server-enforced `expires_at` (`+15 min` UNIX timestamp). When callers pass
 * `mode: 'authenticated_cdn'`, returns a signed static CDN transformation URL
 * (note: static CDN `authenticated` URLs do NOT auto-expire on Cloudinary's
 * Free Plan; only `expiring_download` enforces cryptographic expiry).
 */
export async function getPrivateMediaUrlService(
  db: Firestore,
  rawInput: unknown,
  config: CloudinaryRuntimeConfig,
  nowMs: number = Date.now(),
): Promise<{
  mediaId: string;
  url: string;
  expiresAtIso: string | null;
  deliveryMode: 'expiring_download' | 'authenticated_cdn';
}> {
  const parsed = privateMediaUrlInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid private media request.');
  }
  const snap = await db.collection('media').doc(parsed.data.mediaId).get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Media asset not found.');
  }
  const data = snap.data() ?? {};
  if (data.status !== 'ready' || data.visibility !== 'private') {
    throw new HttpsError(
      'failed-precondition',
      'Asset is not an active private media record.',
    );
  }
  const resourceType = data.resourceType as MediaResourceType;
  const publicId = String(data.cloudinaryPublicId);

  if (parsed.data.mode === 'expiring_download') {
    const nowSec = Math.floor(nowMs / 1000);
    const expiresAtSec = nowSec + PRIVATE_URL_TTL_SEC;
    const format = String(
      data.format || (resourceType === 'video' ? 'mp4' : 'webp'),
    );
    const deliveryType: 'authenticated' | 'private' =
      data.deliveryType === 'private' ? 'private' : 'authenticated';
    const url = buildExpiringPrivateDownloadUrl({
      publicId,
      format,
      resourceType,
      deliveryType,
      apiKey: config.apiKey,
      apiSecret: config.apiSecret,
      expiresAtSec,
      timestampSec: nowSec,
      cloudName: config.cloudName,
    });
    return {
      mediaId: parsed.data.mediaId,
      url,
      expiresAtIso: new Date(expiresAtSec * 1000).toISOString(),
      deliveryMode: 'expiring_download',
    };
  }

  const transformation =
    resourceType === 'video'
      ? parsed.data.variant === 'videoPoster'
        ? 'so_0,f_auto,q_auto,c_limit,w_800'
        : 'f_auto,q_auto:good,vc_auto,w_1280'
      : parsed.data.variant === 'thumb400'
        ? 'f_auto,q_auto,c_limit,w_400'
        : parsed.data.variant === 'card800'
          ? 'f_auto,q_auto,c_limit,w_800'
          : 'f_auto,q_auto,c_limit,w_1200';

  const url = buildSignedPrivateDeliveryUrl(
    publicId,
    resourceType,
    transformation,
    config.apiSecret,
    config.cloudName,
  );
  return {
    mediaId: parsed.data.mediaId,
    url,
    expiresAtIso: null,
    deliveryMode: 'authenticated_cdn',
  };
}

/**
 * Safe two-phase deletion with cross-checked post references.
 * Blocks deletion with `failed-precondition` if any post references the asset.
 * On Cloudinary error, marks `cleanup_pending` and queues a retryable job.
 */
export async function deleteMediaAssetService(
  db: Firestore,
  cloudinary: CloudinaryClient,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{
  mediaId: string;
  status: 'deleted' | 'cleanup_pending';
  retryJobId?: string;
}> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can delete media assets.',
    );
  }

  const parsed = deleteMediaInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid delete media payload.');
  }
  const { mediaId } = parsed.data;
  const mediaRef = db.collection('media').doc(mediaId);
  const mediaSnap = await mediaRef.get();
  if (!mediaSnap.exists) {
    throw new HttpsError('not-found', 'Media asset not found.');
  }
  const media = mediaSnap.data() ?? {};
  if (media.status === 'deleted') {
    return { mediaId, status: 'deleted' };
  }

  // Authoritative reference check across posts + denormalized list
  const [coverRefs, videoRefs, galleryRefs] = await Promise.all([
    db.collection('posts').where('coverMediaId', '==', mediaId).limit(20).get(),
    db.collection('posts').where('videoMediaId', '==', mediaId).limit(20).get(),
    db
      .collection('posts')
      .where('galleryMediaIds', 'array-contains', mediaId)
      .limit(20)
      .get(),
  ]);
  const refSet = new Set<string>(
    Array.isArray(media.referencedByPostIds)
      ? media.referencedByPostIds.map(String)
      : [],
  );
  for (const snap of [coverRefs, videoRefs, galleryRefs]) {
    for (const d of snap.docs) refSet.add(d.id);
  }
  if (refSet.size > 0) {
    throw new HttpsError(
      'failed-precondition',
      `Cannot delete media asset: referenced by ${refSet.size} post(s).`,
      { code: 'MEDIA_IN_USE', referencingPostIds: [...refSet] },
    );
  }

  // Phase 1: mark deleting inside Firestore
  await mediaRef.update({
    status: 'deleting',
    updatedAt: FieldValue.serverTimestamp(),
  });

  // Phase 2: destroy in Cloudinary
  const destroyRes = await cloudinary.destroyResource(
    String(media.cloudinaryPublicId),
    media.resourceType as MediaResourceType,
    media.deliveryType as CloudinaryDeliveryType,
  );

  if (destroyRes.result === 'ok' || destroyRes.result === 'not found') {
    await mediaRef.update({
      status: 'deleted',
      deletedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    await writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'media.delete',
      targetType: 'media',
      targetId: mediaId,
      summary: `Deleted media asset (${destroyRes.result})`,
      diffKeys: ['status', 'deletedAt'],
    });
    return { mediaId, status: 'deleted' };
  }

  // Deferred cleanup with retryable publishing_jobs record
  const jobRef = db.collection('publishing_jobs').doc(`media_cleanup_${mediaId}`);
  await db.runTransaction(async (tx) => {
    tx.update(mediaRef, {
      status: 'cleanup_pending',
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.set(
      jobRef,
      {
        schemaVersion: 1,
        jobType: 'media_cleanup',
        targetId: mediaId,
        status: 'pending',
        runAt: FieldValue.serverTimestamp(),
        attempts: 0,
        maxAttempts: 5,
        lastError: destroyRes.rawError ?? 'Cloudinary destroy failed',
        idempotencyKey: `media_cleanup:${mediaId}`,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  });

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'media.delete_deferred',
    targetType: 'media',
    targetId: mediaId,
    summary: `Queued cleanup retry for media asset: ${destroyRes.rawError ?? 'error'}`,
    diffKeys: ['status'],
  });
  return { mediaId, status: 'cleanup_pending', retryJobId: jobRef.id };
}

/**
 * Retries pending `media_cleanup` jobs and expires overdue upload tickets.
 */
export async function retryPendingMediaCleanupService(
  db: Firestore,
  cloudinary: CloudinaryClient,
  actor: VerifiedStaffActor,
  nowMs: number = Date.now(),
): Promise<{ completedJobs: number; failedJobs: number; expiredTickets: number }> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can run media cleanup.',
    );
  }

  let completedJobs = 0;
  let failedJobs = 0;
  let expiredTickets = 0;

  const jobsSnap = await db
    .collection('publishing_jobs')
    .where('jobType', '==', 'media_cleanup')
    .where('status', '==', 'pending')
    .limit(20)
    .get();

  for (const jobDoc of jobsSnap.docs) {
    const job = jobDoc.data();
    const mediaRef = db.collection('media').doc(String(job.targetId));
    const mediaSnap = await mediaRef.get();
    if (!mediaSnap.exists || mediaSnap.data()?.status === 'deleted') {
      await jobDoc.ref.update({
        status: 'completed',
        updatedAt: FieldValue.serverTimestamp(),
      });
      completedJobs++;
      continue;
    }

    const media = mediaSnap.data() ?? {};
    const destroyRes = await cloudinary.destroyResource(
      String(media.cloudinaryPublicId),
      media.resourceType as MediaResourceType,
      media.deliveryType as CloudinaryDeliveryType,
    );

    if (destroyRes.result === 'ok' || destroyRes.result === 'not found') {
      const batch = db.batch();
      batch.update(mediaRef, {
        status: 'deleted',
        deletedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      batch.update(jobDoc.ref, {
        status: 'completed',
        attempts: Number(job.attempts ?? 0) + 1,
        lastError: null,
        updatedAt: FieldValue.serverTimestamp(),
      });
      await batch.commit();
      completedJobs++;
    } else {
      const nextAttempts = Number(job.attempts ?? 0) + 1;
      const maxAttempts = Number(job.maxAttempts ?? 5);
      await jobDoc.ref.update({
        attempts: nextAttempts,
        status: nextAttempts >= maxAttempts ? 'failed' : 'pending',
        lastError: destroyRes.rawError ?? 'Cloudinary destroy failed',
        updatedAt: FieldValue.serverTimestamp(),
      });
      failedJobs++;
    }
  }

  const ticketsSnap = await db
    .collection('media_upload_tickets')
    .where('status', '==', 'pending')
    .limit(50)
    .get();

  for (const ticketDoc of ticketsSnap.docs) {
    const expMs = ticketDoc.data().expiresAt?.toMillis?.() ?? 0;
    if (expMs > 0 && expMs < nowMs) {
      await ticketDoc.ref.update({ status: 'expired' });
      expiredTickets++;
    }
  }

  return { completedJobs, failedJobs, expiredTickets };
}

export interface UsageMonitorResponse {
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

/**
 * Monitors Cloudinary Free Plan (25-credit) consumption with a 60-minute
 * Firestore cache to avoid unnecessary Admin API calls.
 */
export async function getCloudinaryUsageService(
  db: Firestore,
  cloudinary: CloudinaryClient,
  actor: VerifiedStaffActor,
  nowMs: number = Date.now(),
): Promise<UsageMonitorResponse> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can inspect Cloudinary usage.',
    );
  }

  const caps = await loadMediaCaps(db);
  const cacheRef = db.collection('platform_settings').doc('admin_usage_cache');
  const cacheSnap = await cacheRef.get();

  let raw: {
    creditsUsed: number;
    creditsLimit: number;
    storageBytes: number;
    bandwidthBytes: number;
    transformations: number;
    planName: string;
    fetchedAtIso: string;
  };
  let cached = false;

  if (cacheSnap.exists) {
    const d = cacheSnap.data() ?? {};
    const cachedAtMs = d.cachedAtMs ? Number(d.cachedAtMs) : 0;
    if (nowMs - cachedAtMs < USAGE_CACHE_TTL_MS && d.creditsLimit) {
      raw = {
        creditsUsed: Number(d.creditsUsed ?? 0),
        creditsLimit: Number(d.creditsLimit ?? 25),
        storageBytes: Number(d.storageBytes ?? 0),
        bandwidthBytes: Number(d.bandwidthBytes ?? 0),
        transformations: Number(d.transformations ?? 0),
        planName: String(d.planName ?? 'Free'),
        fetchedAtIso: String(d.fetchedAtIso ?? new Date(cachedAtMs).toISOString()),
      };
      cached = true;
    } else {
      raw = await cloudinary.getUsage();
      await cacheRef.set({ ...raw, cachedAtMs: nowMs });
    }
  } else {
    raw = await cloudinary.getUsage();
    await cacheRef.set({ ...raw, cachedAtMs: nowMs });
  }

  const percentUsed =
    raw.creditsLimit > 0
      ? Math.round((raw.creditsUsed / raw.creditsLimit) * 1000) / 10
      : 0;
  const alertLevel: 'ok' | 'warning' | 'critical' =
    percentUsed >= 85
      ? 'critical'
      : percentUsed >= caps.cloudinaryWarnPercent
        ? 'warning'
        : 'ok';

  return {
    ...raw,
    percentUsed,
    alertLevel,
    cached,
  };
}
