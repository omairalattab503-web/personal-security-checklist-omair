import { FieldValue, Timestamp, type Firestore, type Query } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { z } from 'zod';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import { docIdSchema, plainTextSchema } from '../validation/schemas';
import type { CloudinaryClient } from './client';
import { deleteMediaAssetService } from './service';

export const listMediaLibraryInputSchema = z
  .object({
    limit: z.number().int().min(1).max(30).default(18),
    cursorId: docIdSchema.optional(),
    resourceType: z.enum(['image', 'video']).optional(),
    visibility: z.enum(['public', 'private']).optional(),
    status: z
      .enum(['active', 'ready', 'deleting', 'cleanup_pending', 'deleted'])
      .default('active'),
    dateFromIso: z.string().datetime().optional(),
    dateToIso: z.string().datetime().optional(),
    search: plainTextSchema(0, 100).optional(),
    sortBy: z
      .enum(['newest', 'oldest', 'largest', 'most_used'])
      .default('newest'),
  })
  .strict();

export const mediaIdInputSchema = z
  .object({
    mediaId: docIdSchema,
  })
  .strict();

export const updateMediaMetadataInputSchema = z
  .object({
    mediaId: docIdSchema,
    fileName: plainTextSchema(1, 160).optional(),
    altAr: plainTextSchema(0, 240).optional(),
    altEn: plainTextSchema(0, 240).optional(),
  })
  .strict();

export const bulkDeleteMediaInputSchema = z
  .object({
    mediaIds: z.array(docIdSchema).min(1).max(20),
  })
  .strict();

export interface SerializedMediaAsset {
  id: string;
  fileName: string;
  cloudinaryPublicId: string;
  resourceType: 'image' | 'video';
  visibility: 'public' | 'private';
  format: string;
  mimeType: string;
  bytes: number;
  width: number;
  height: number;
  durationSec: number | null;
  altAr: string;
  altEn: string;
  status: 'ready' | 'deleting' | 'cleanup_pending' | 'deleted';
  deliveryUrls: Record<string, string> | null;
  referenceCount: number;
  referencedByPostIds: string[];
  uploadedByUid: string;
  uploadedByDisplayName: string;
  createdAt: string | null;
  updatedAt: string | null;
}

/**
 * Serializes a `/media` record safely.
 * SECURITY GUARANTEE: Private assets NEVER expose `deliveryUrls` or `secureUrl`.
 */
export function serializeMediaAsset(
  id: string,
  d: Record<string, unknown>,
): SerializedMediaAsset {
  const visibility = d.visibility === 'private' ? 'private' : 'public';
  const rawStatus = String(d.status ?? 'ready');
  const status = (
    rawStatus === 'deleting' ||
    rawStatus === 'cleanup_pending' ||
    rawStatus === 'deleted'
      ? rawStatus
      : 'ready'
  ) as SerializedMediaAsset['status'];
  const refIds = Array.isArray(d.referencedByPostIds)
    ? d.referencedByPostIds.map(String)
    : [];

  return {
    id,
    fileName: String(d.fileName ?? ''),
    cloudinaryPublicId: String(d.cloudinaryPublicId ?? ''),
    resourceType: d.resourceType === 'video' ? 'video' : 'image',
    visibility,
    format: String(d.format ?? ''),
    mimeType: String(d.mimeType ?? ''),
    bytes: Number(d.bytes ?? 0),
    width: Number(d.width ?? 0),
    height: Number(d.height ?? 0),
    durationSec:
      typeof d.durationSec === 'number' && Number.isFinite(d.durationSec)
        ? d.durationSec
        : null,
    altAr: String(d.altAr ?? ''),
    altEn: String(d.altEn ?? ''),
    status,
    deliveryUrls:
      visibility === 'private'
        ? null
        : d.deliveryUrls && typeof d.deliveryUrls === 'object'
          ? (d.deliveryUrls as Record<string, string>)
          : null,
    referenceCount: Math.max(Number(d.referenceCount ?? 0), refIds.length),
    referencedByPostIds: refIds,
    uploadedByUid: String(d.uploadedByUid ?? ''),
    uploadedByDisplayName: String(d.uploadedByDisplayName ?? ''),
    createdAt: (d.createdAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
    updatedAt: (d.updatedAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
  };
}

export interface MediaLibrarySummaryCounts {
  totalReady: number;
  imagesReady: number;
  videosReady: number;
  privateReady: number;
  cleanupPending: number;
}

export async function listMediaLibraryService(
  db: Firestore,
  rawInput: unknown,
): Promise<{
  items: SerializedMediaAsset[];
  hasMore: boolean;
  nextCursor: string | null;
  summaryCounts: MediaLibrarySummaryCounts;
}> {
  const parsed = listMediaLibraryInputSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      `Invalid media library filter: ${parsed.error.issues[0]?.message ?? 'validation failed'}`,
    );
  }
  const {
    limit,
    cursorId,
    resourceType,
    visibility,
    status,
    dateFromIso,
    dateToIso,
    search,
    sortBy,
  } = parsed.data;

  // Bounded Firestore .count() aggregations (zero full-collection scans)
  const [totalSnap, imgSnap, vidSnap, privSnap, cleanupSnap] = await Promise.all([
    db.collection('media').where('status', '==', 'ready').count().get(),
    db
      .collection('media')
      .where('status', '==', 'ready')
      .where('resourceType', '==', 'image')
      .count()
      .get(),
    db
      .collection('media')
      .where('status', '==', 'ready')
      .where('resourceType', '==', 'video')
      .count()
      .get(),
    db
      .collection('media')
      .where('status', '==', 'ready')
      .where('visibility', '==', 'private')
      .count()
      .get(),
    db.collection('media').where('status', '==', 'cleanup_pending').count().get(),
  ]);

  let q: Query = db.collection('media');
  if (status !== 'active') {
    q = q.where('status', '==', status);
  } else if (visibility) {
    q = q.where('visibility', '==', visibility);
  }

  if (resourceType && status !== 'active') {
    q = q.where('resourceType', '==', resourceType);
  } else if (visibility && status !== 'active' && !resourceType) {
    q = q.where('visibility', '==', visibility);
  }

  // Choose single indexed sort key to match firestore.indexes.json cleanly
  if (sortBy === 'largest') {
    q = q.orderBy('bytes', 'desc');
  } else if (sortBy === 'most_used') {
    q = q.orderBy('referenceCount', 'desc');
  } else if (sortBy === 'oldest') {
    q = q.orderBy('createdAt', 'asc');
  } else {
    q = q.orderBy('createdAt', 'desc');
  }

  if (cursorId) {
    const cursorSnap = await db.collection('media').doc(cursorId).get();
    if (cursorSnap.exists) {
      q = q.startAfter(cursorSnap);
    }
  }

  // Fetch bounded window; over-fetch slightly when secondary in-memory filters apply
  const hasPostFilter = Boolean(
    search?.trim() ||
      dateFromIso ||
      dateToIso ||
      (status === 'active' && (resourceType || visibility)),
  );
  const fetchSize = hasPostFilter ? Math.min(100, limit * 3) : limit + 1;
  const snap = await q.limit(fetchSize).get();

  const fromMs = dateFromIso ? Date.parse(dateFromIso) : null;
  const toMs = dateToIso ? Date.parse(dateToIso) : null;
  const term = search?.trim().toLowerCase() ?? '';

  const filtered: SerializedMediaAsset[] = [];
  for (const doc of snap.docs) {
    const asset = serializeMediaAsset(doc.id, doc.data());
    if (status === 'active' && asset.status === 'deleted') continue;
    if (resourceType && asset.resourceType !== resourceType) continue;
    if (visibility && asset.visibility !== visibility) continue;
    if (fromMs !== null && asset.createdAt && Date.parse(asset.createdAt) < fromMs) {
      continue;
    }
    if (toMs !== null && asset.createdAt && Date.parse(asset.createdAt) > toMs) {
      continue;
    }
    if (term) {
      const hay = `${asset.fileName} ${asset.cloudinaryPublicId} ${asset.id} ${asset.altAr} ${asset.altEn} ${asset.format}`.toLowerCase();
      if (!hay.includes(term)) continue;
    }
    filtered.push(asset);
  }

  const pageItems = filtered.slice(0, limit);
  const hasMore = filtered.length > limit || (!hasPostFilter && snap.docs.length > limit);
  const nextCursor = hasMore && pageItems.length > 0 ? pageItems[pageItems.length - 1].id : null;

  return {
    items: pageItems,
    hasMore,
    nextCursor,
    summaryCounts: {
      totalReady: totalSnap.data().count,
      imagesReady: imgSnap.data().count,
      videosReady: vidSnap.data().count,
      privateReady: privSnap.data().count,
      cleanupPending: cleanupSnap.data().count,
    },
  };
}

export async function getMediaAssetDetailService(
  db: Firestore,
  rawInput: unknown,
): Promise<{
  asset: SerializedMediaAsset;
  referencingPosts: Array<{
    id: string;
    slug: string;
    titleAr: string;
    titleEn: string;
    status: string;
    contentType: string;
  }>;
}> {
  const parsed = mediaIdInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid mediaId.');
  }
  const { mediaId } = parsed.data;
  const mediaSnap = await db.collection('media').doc(mediaId).get();
  if (!mediaSnap.exists) {
    throw new HttpsError('not-found', 'Media asset not found.');
  }

  const asset = serializeMediaAsset(mediaSnap.id, mediaSnap.data() ?? {});

  // Cross-check authoritative post references (same sources as M3 delete guard)
  const [coverRefs, videoRefs, galleryRefs] = await Promise.all([
    db.collection('posts').where('coverMediaId', '==', mediaId).limit(20).get(),
    db.collection('posts').where('videoMediaId', '==', mediaId).limit(20).get(),
    db
      .collection('posts')
      .where('galleryMediaIds', 'array-contains', mediaId)
      .limit(20)
      .get(),
  ]);

  const postMap = new Map<
    string,
    {
      id: string;
      slug: string;
      titleAr: string;
      titleEn: string;
      status: string;
      contentType: string;
    }
  >();

  for (const snap of [coverRefs, videoRefs, galleryRefs]) {
    for (const d of snap.docs) {
      const p = d.data();
      postMap.set(d.id, {
        id: d.id,
        slug: String(p.slug ?? d.id),
        titleAr: String(p.titleAr ?? ''),
        titleEn: String(p.titleEn ?? ''),
        status: String(p.status ?? 'draft'),
        contentType: String(p.contentType ?? 'article'),
      });
    }
  }

  for (const refPostId of asset.referencedByPostIds) {
    if (!postMap.has(refPostId)) {
      const pSnap = await db.collection('posts').doc(refPostId).get();
      if (pSnap.exists) {
        const p = pSnap.data() ?? {};
        postMap.set(pSnap.id, {
          id: pSnap.id,
          slug: String(p.slug ?? pSnap.id),
          titleAr: String(p.titleAr ?? ''),
          titleEn: String(p.titleEn ?? ''),
          status: String(p.status ?? 'draft'),
          contentType: String(p.contentType ?? 'article'),
        });
      }
    }
  }

  const referencingPosts = [...postMap.values()];
  return {
    asset: {
      ...asset,
      referencedByPostIds: [...new Set([...asset.referencedByPostIds, ...postMap.keys()])],
      referenceCount: Math.max(asset.referenceCount, referencingPosts.length),
    },
    referencingPosts,
  };
}

/**
 * Updates ONLY safe descriptive metadata (`fileName`, `altAr`, `altEn`).
 * Strictly blocks altering `visibility`, `status`, `cloudinaryPublicId`, or URLs.
 */
export async function updateMediaMetadataService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<{ mediaId: string; updatedKeys: string[] }> {
  const parsed = updateMediaMetadataInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      'Invalid media metadata update payload.',
    );
  }
  const { mediaId, fileName, altAr, altEn } = parsed.data;
  const patch: Record<string, unknown> = {};
  if (fileName !== undefined) patch.fileName = fileName;
  if (altAr !== undefined) patch.altAr = altAr;
  if (altEn !== undefined) patch.altEn = altEn;

  const updatedKeys = Object.keys(patch);
  if (updatedKeys.length === 0) {
    return { mediaId, updatedKeys: [] };
  }

  const ref = db.collection('media').doc(mediaId);
  const snap = await ref.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Media asset not found.');
  }
  if (snap.data()?.status === 'deleted') {
    throw new HttpsError('failed-precondition', 'Cannot edit a deleted media asset.');
  }

  await ref.update({
    ...patch,
    updatedAt: FieldValue.serverTimestamp(),
  });

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'media.update_metadata',
    targetType: 'media',
    targetId: mediaId,
    summary: `Updated media metadata (${updatedKeys.join(', ')})`,
    diffKeys: updatedKeys,
  });

  return { mediaId, updatedKeys };
}

export interface BulkDeleteMediaResult {
  deleted: string[];
  cleanupPending: string[];
  blockedInUse: Array<{ mediaId: string; message: string }>;
  failed: Array<{ mediaId: string; message: string }>;
}

/**
 * Bulk safe deletion reusing existing M3 `deleteMediaAssetService` verbatim
 * (zero duplicated deletion or reference-checking logic).
 */
export async function bulkDeleteMediaAssetsService(
  db: Firestore,
  cloudinary: CloudinaryClient,
  actor: VerifiedStaffActor,
  rawInput: unknown,
): Promise<BulkDeleteMediaResult> {
  if (actor.role !== 'admin' && actor.role !== 'super_admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admin or super_admin can bulk delete media assets.',
    );
  }

  const parsed = bulkDeleteMediaInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid bulk delete payload.');
  }

  const uniqueIds = [...new Set(parsed.data.mediaIds)];
  const result: BulkDeleteMediaResult = {
    deleted: [],
    cleanupPending: [],
    blockedInUse: [],
    failed: [],
  };

  for (const mediaId of uniqueIds) {
    try {
      const res = await deleteMediaAssetService(db, cloudinary, actor, { mediaId });
      if (res.status === 'deleted') {
        result.deleted.push(mediaId);
      } else {
        result.cleanupPending.push(mediaId);
      }
    } catch (err) {
      const message = err instanceof Error ? err.message : 'Delete failed';
      if (
        err instanceof HttpsError &&
        err.code === 'failed-precondition' &&
        /referenced/i.test(message)
      ) {
        result.blockedInUse.push({ mediaId, message });
      } else {
        result.failed.push({ mediaId, message });
      }
    }
  }

  return result;
}
