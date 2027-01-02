import {
  FieldValue,
  Timestamp,
  type Firestore,
  type Transaction,
  type WriteBatch,
} from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { writeActivityLog } from '../audit/log';
import type { VerifiedStaffActor } from '../auth/rbac';
import {
  RATE_LIMIT_RULES,
  type SlidingWindowRateLimiter,
} from '../services/rateLimit';
import type {
  AlertSeverity,
  ContentBlock,
  PostContentType,
  PostCoverUrls,
  PostGalleryItem,
  PostSeo,
  PostStatus,
  PostVersionChangeType,
  PostVersionSnapshot,
  PostVideoDelivery,
  PostVisibility,
} from '../types/models';
import {
  listPostsInputSchema,
  listVerifiedMediaInputSchema,
  postIdInputSchema,
  postInputSchema,
  postTransitionSchema,
  postVersionRestoreSchema,
  updatePostInputSchema,
} from '../validation/schemas';
import {
  blocksToMarkdown,
  estimateReadingTimeMin,
  extractInlineMediaIds,
} from './markdown';
import { assertValidTransition, canDeletePost } from './transitions';

function versionDocId(versionNumber: number): string {
  return `v${String(versionNumber).padStart(4, '0')}`;
}

/**
 * Builds the strictly sanitized public projection stored at `/public_posts/{postId}`.
 * Never includes editorial/internal metadata (`authorUid`, `updatedByUid`,
 * `lastReviewNote`, `notificationSentAt`, `scheduledAt`, or `currentVersion`).
 */
export function buildPublicPostProjection(
  data: Record<string, unknown>,
  publishedAtTs: Timestamp,
): Record<string, unknown> {
  if (data.status !== 'published' || data.visibility !== 'public') {
    throw new Error('Only published public posts may enter /public_posts.');
  }
  return {
    schemaVersion: 1,
    slug: String(data.slug ?? ''),
    contentType: (data.contentType as PostContentType) ?? 'article',
    alertSeverity: (data.alertSeverity as AlertSeverity | null) ?? null,
    titleAr: String(data.titleAr ?? ''),
    titleEn: String(data.titleEn ?? ''),
    summaryAr: String(data.summaryAr ?? ''),
    summaryEn: String(data.summaryEn ?? ''),
    blocksAr: Array.isArray(data.blocksAr) ? data.blocksAr : [],
    blocksEn: Array.isArray(data.blocksEn) ? data.blocksEn : [],
    markdownAr: String(data.markdownAr ?? ''),
    markdownEn: String(data.markdownEn ?? ''),
    coverMediaId: typeof data.coverMediaId === 'string' ? data.coverMediaId : null,
    coverUrls: data.coverUrls ?? null,
    galleryMediaIds: Array.isArray(data.galleryMediaIds)
      ? data.galleryMediaIds.map(String)
      : [],
    galleryItems: Array.isArray(data.galleryItems) ? data.galleryItems : [],
    videoMediaId: typeof data.videoMediaId === 'string' ? data.videoMediaId : null,
    videoDelivery: data.videoDelivery ?? null,
    categoryId: String(data.categoryId ?? ''),
    tagIds: Array.isArray(data.tagIds) ? data.tagIds.map(String) : [],
    authorDisplayName: String(data.authorDisplayName ?? 'CYBERELLE Editorial'),
    status: 'published',
    visibility: 'public',
    featured: data.featured === true,
    readingTimeMin: Number(data.readingTimeMin ?? 1),
    seo: data.seo ?? {},
    publishedAt: publishedAtTs,
    updatedAt: FieldValue.serverTimestamp(),
  };
}

function resolveEligiblePublishedAt(
  postData: Record<string, unknown>,
  nowMs: number,
): Timestamp | null {
  if (postData.status !== 'published' || postData.visibility !== 'public') {
    return null;
  }
  const raw = postData.publishedAt;
  if (!(raw instanceof Timestamp)) return null;
  if (raw.toMillis() > nowMs) return null;
  return raw;
}

export function syncPublicPostProjectionInTx(
  tx: Transaction,
  db: Firestore,
  postId: string,
  postData: Record<string, unknown>,
  nowMs: number,
): void {
  const pubRef = db.collection('public_posts').doc(postId);
  const eligibleTs = resolveEligiblePublishedAt(postData, nowMs);
  if (eligibleTs) {
    tx.set(pubRef, buildPublicPostProjection(postData, eligibleTs));
  } else {
    tx.delete(pubRef);
  }
}

export function syncPublicPostProjectionInBatch(
  batch: WriteBatch,
  db: Firestore,
  postId: string,
  postData: Record<string, unknown>,
  nowMs: number,
): void {
  const pubRef = db.collection('public_posts').doc(postId);
  const eligibleTs = resolveEligiblePublishedAt(postData, nowMs);
  if (eligibleTs) {
    batch.set(pubRef, buildPublicPostProjection(postData, eligibleTs));
  } else {
    batch.delete(pubRef);
  }
}

interface VerifiedMediaDoc {
  id: string;
  resourceType: 'image' | 'video';
  visibility: 'public' | 'private';
  status: string;
  altAr: string;
  altEn: string;
  width: number;
  height: number;
  durationSec: number;
  deliveryUrls: Record<string, string> | null;
}

interface ResolvedMediaResult {
  coverUrls: PostCoverUrls | null;
  galleryItems: PostGalleryItem[];
  videoDelivery: PostVideoDelivery | null;
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  allMediaIds: Set<string>;
}

async function fetchAndVerifyMediaDoc(
  db: Firestore,
  mediaId: string,
  expectedType: 'image' | 'video',
  postVisibility: PostVisibility,
  cache: Map<string, VerifiedMediaDoc>,
): Promise<VerifiedMediaDoc> {
  let meta = cache.get(mediaId);
  if (!meta) {
    const snap = await db.collection('media').doc(mediaId).get();
    if (!snap.exists) {
      throw new HttpsError(
        'not-found',
        `Referenced media asset '${mediaId}' was not found.`,
      );
    }
    const d = snap.data() ?? {};
    meta = {
      id: snap.id,
      resourceType: d.resourceType === 'video' ? 'video' : 'image',
      visibility: d.visibility === 'private' ? 'private' : 'public',
      status: String(d.status ?? ''),
      altAr: String(d.altAr ?? ''),
      altEn: String(d.altEn ?? ''),
      width: Number(d.width ?? 0),
      height: Number(d.height ?? 0),
      durationSec: Number(d.durationSec ?? 0),
      deliveryUrls:
        d.deliveryUrls && typeof d.deliveryUrls === 'object'
          ? (d.deliveryUrls as Record<string, string>)
          : null,
    };
    cache.set(mediaId, meta);
  }

  if (meta.status !== 'ready') {
    throw new HttpsError(
      'failed-precondition',
      `Referenced media asset '${mediaId}' is not ready (status: ${meta.status}).`,
    );
  }
  if (meta.resourceType !== expectedType) {
    throw new HttpsError(
      'invalid-argument',
      `Media asset '${mediaId}' has type '${meta.resourceType}', expected '${expectedType}'.`,
    );
  }
  if (postVisibility === 'public' && meta.visibility !== 'public') {
    throw new HttpsError(
      'failed-precondition',
      `Private media asset '${mediaId}' cannot be attached to a public post.`,
    );
  }
  if (postVisibility === 'public' && !meta.deliveryUrls) {
    throw new HttpsError(
      'failed-precondition',
      `Media asset '${mediaId}' is missing verified Cloudinary delivery URLs.`,
    );
  }
  return meta;
}

/**
 * Resolves all referenced Cloudinary media IDs strictly from `/media/{id}`
 * documents, overwriting any client-supplied URL strings so only verified
 * server-owned delivery URLs ever enter Firestore.
 */
async function resolveAndValidateMedia(
  db: Firestore,
  input: {
    visibility: PostVisibility;
    coverMediaId: string | null;
    galleryMediaIds: string[];
    videoMediaId: string | null;
    blocksAr: ContentBlock[];
    blocksEn: ContentBlock[];
  },
): Promise<ResolvedMediaResult> {
  const cache = new Map<string, VerifiedMediaDoc>();
  const allMediaIds = new Set<string>();

  let coverUrls: PostCoverUrls | null = null;
  if (input.coverMediaId) {
    const cover = await fetchAndVerifyMediaDoc(
      db,
      input.coverMediaId,
      'image',
      input.visibility,
      cache,
    );
    allMediaIds.add(cover.id);
    if (cover.deliveryUrls) {
      coverUrls = {
        thumb400: cover.deliveryUrls.thumb400 ?? cover.deliveryUrls.card800 ?? '',
        card800: cover.deliveryUrls.card800 ?? cover.deliveryUrls.hero1200 ?? '',
        hero1200: cover.deliveryUrls.hero1200 ?? cover.deliveryUrls.card800 ?? '',
        altAr: cover.altAr,
        altEn: cover.altEn,
      };
    }
  }

  const galleryItems: PostGalleryItem[] = [];
  for (const gId of [...new Set(input.galleryMediaIds)]) {
    const g = await fetchAndVerifyMediaDoc(
      db,
      gId,
      'image',
      input.visibility,
      cache,
    );
    allMediaIds.add(g.id);
    if (g.deliveryUrls) {
      galleryItems.push({
        mediaId: g.id,
        thumb400: g.deliveryUrls.thumb400 ?? g.deliveryUrls.card800 ?? '',
        full1200: g.deliveryUrls.hero1200 ?? g.deliveryUrls.card800 ?? '',
        altAr: g.altAr,
        altEn: g.altEn,
      });
    }
  }

  let videoDelivery: PostVideoDelivery | null = null;
  if (input.videoMediaId) {
    const vid = await fetchAndVerifyMediaDoc(
      db,
      input.videoMediaId,
      'video',
      input.visibility,
      cache,
    );
    allMediaIds.add(vid.id);
    if (vid.deliveryUrls) {
      videoDelivery = {
        posterUrl: vid.deliveryUrls.posterUrl ?? '',
        streamUrl: vid.deliveryUrls.streamUrl ?? '',
        durationSec: vid.durationSec,
        width: vid.width,
        height: vid.height,
      };
    }
  }

  const resolveBlocks = async (
    blocks: ContentBlock[],
  ): Promise<ContentBlock[]> => {
    const out: ContentBlock[] = [];
    for (const block of blocks) {
      if (block.type === 'image') {
        const img = await fetchAndVerifyMediaDoc(
          db,
          block.mediaId,
          'image',
          input.visibility,
          cache,
        );
        allMediaIds.add(img.id);
        const authoritativeUrl =
          img.deliveryUrls?.card800 ?? img.deliveryUrls?.hero1200 ?? block.url;
        out.push({
          ...block,
          url: authoritativeUrl,
        });
      } else if (block.type === 'video') {
        const vid = await fetchAndVerifyMediaDoc(
          db,
          block.mediaId,
          'video',
          input.visibility,
          cache,
        );
        allMediaIds.add(vid.id);
        out.push({
          ...block,
          streamUrl: vid.deliveryUrls?.streamUrl ?? block.streamUrl,
          posterUrl: vid.deliveryUrls?.posterUrl ?? block.posterUrl,
          durationSec: vid.durationSec > 0 ? vid.durationSec : block.durationSec,
        });
      } else {
        out.push(block);
      }
    }
    return out;
  };

  const blocksAr = await resolveBlocks(input.blocksAr);
  const blocksEn = await resolveBlocks(input.blocksEn);

  return {
    coverUrls,
    galleryItems,
    videoDelivery,
    blocksAr,
    blocksEn,
    allMediaIds,
  };
}

function collectMediaIdsFromRawPost(data: Record<string, unknown>): Set<string> {
  const ids = new Set<string>();
  if (typeof data.coverMediaId === 'string' && data.coverMediaId) {
    ids.add(data.coverMediaId);
  }
  if (typeof data.videoMediaId === 'string' && data.videoMediaId) {
    ids.add(data.videoMediaId);
  }
  if (Array.isArray(data.galleryMediaIds)) {
    for (const id of data.galleryMediaIds) {
      if (typeof id === 'string' && id) ids.add(id);
    }
  }
  for (const field of ['blocksAr', 'blocksEn'] as const) {
    if (Array.isArray(data[field])) {
      const inline = extractInlineMediaIds(data[field] as ContentBlock[]);
      for (const id of [...inline.imageIds, ...inline.videoIds]) ids.add(id);
    }
  }
  return ids;
}

/**
 * Synchronizes M3's `media/{id}.referencedByPostIds` and `referenceCount`
 * whenever a post is created, edited, restored, or deleted.
 */
async function syncMediaReferences(
  db: Firestore,
  postId: string,
  prevIds: Set<string>,
  nextIds: Set<string>,
): Promise<void> {
  const added = [...nextIds].filter((id) => !prevIds.has(id));
  const removed = [...prevIds].filter((id) => !nextIds.has(id));

  for (const mediaId of added) {
    const ref = db.collection('media').doc(mediaId);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) return;
      const prev = Array.isArray(snap.data()?.referencedByPostIds)
        ? snap.data()!.referencedByPostIds.map(String)
        : [];
      if (!prev.includes(postId)) {
        const next = [...prev, postId];
        tx.update(ref, {
          referencedByPostIds: next,
          referenceCount: next.length,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }
    });
  }

  for (const mediaId of removed) {
    const ref = db.collection('media').doc(mediaId);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) return;
      const prev = Array.isArray(snap.data()?.referencedByPostIds)
        ? snap.data()!.referencedByPostIds.map(String)
        : [];
      if (prev.includes(postId)) {
        const next = prev.filter((p: string) => p !== postId);
        tx.update(ref, {
          referencedByPostIds: next,
          referenceCount: next.length,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }
    });
  }
}

async function adjustTaxonomyCounters(
  db: Firestore,
  prevCategoryId: string | null,
  nextCategoryId: string | null,
  prevTagIds: readonly string[],
  nextTagIds: readonly string[],
): Promise<void> {
  const batch = db.batch();
  let ops = 0;

  if (prevCategoryId !== nextCategoryId) {
    if (prevCategoryId) {
      batch.update(db.collection('categories').doc(prevCategoryId), {
        postCount: FieldValue.increment(-1),
      });
      ops++;
    }
    if (nextCategoryId) {
      batch.update(db.collection('categories').doc(nextCategoryId), {
        postCount: FieldValue.increment(1),
      });
      ops++;
    }
  }

  const prevSet = new Set(prevTagIds);
  const nextSet = new Set(nextTagIds);
  for (const id of nextSet) {
    if (!prevSet.has(id)) {
      batch.update(db.collection('tags').doc(id), {
        postCount: FieldValue.increment(1),
      });
      ops++;
    }
  }
  for (const id of prevSet) {
    if (!nextSet.has(id)) {
      batch.update(db.collection('tags').doc(id), {
        postCount: FieldValue.increment(-1),
      });
      ops++;
    }
  }

  if (ops > 0) {
    await batch.commit();
  }
}

async function assertTaxonomyExists(
  db: Firestore,
  categoryId: string,
  tagIds: readonly string[],
): Promise<void> {
  const catSnap = await db.collection('categories').doc(categoryId).get();
  if (!catSnap.exists) {
    throw new HttpsError(
      'not-found',
      `Category '${categoryId}' does not exist.`,
    );
  }
  for (const tagId of [...new Set(tagIds)]) {
    const tagSnap = await db.collection('tags').doc(tagId).get();
    if (!tagSnap.exists) {
      throw new HttpsError('not-found', `Tag '${tagId}' does not exist.`);
    }
  }
}

async function assertUniquePostSlug(
  db: Firestore,
  slug: string,
  excludePostId?: string,
): Promise<void> {
  const snap = await db
    .collection('posts')
    .where('slug', '==', slug)
    .limit(2)
    .get();
  for (const doc of snap.docs) {
    if (doc.id !== excludePostId) {
      throw new HttpsError(
        'already-exists',
        `Post slug '${slug}' is already in use.`,
      );
    }
  }
}

function buildVersionSnapshot(data: Record<string, unknown>): PostVersionSnapshot {
  return {
    slug: String(data.slug ?? ''),
    contentType: (data.contentType as PostContentType) ?? 'article',
    alertSeverity: (data.alertSeverity as AlertSeverity | null) ?? null,
    titleAr: String(data.titleAr ?? ''),
    titleEn: String(data.titleEn ?? ''),
    summaryAr: String(data.summaryAr ?? ''),
    summaryEn: String(data.summaryEn ?? ''),
    blocksAr: Array.isArray(data.blocksAr) ? (data.blocksAr as ContentBlock[]) : [],
    blocksEn: Array.isArray(data.blocksEn) ? (data.blocksEn as ContentBlock[]) : [],
    coverMediaId: typeof data.coverMediaId === 'string' ? data.coverMediaId : null,
    galleryMediaIds: Array.isArray(data.galleryMediaIds)
      ? data.galleryMediaIds.map(String)
      : [],
    videoMediaId: typeof data.videoMediaId === 'string' ? data.videoMediaId : null,
    categoryId: String(data.categoryId ?? ''),
    tagIds: Array.isArray(data.tagIds) ? data.tagIds.map(String) : [],
    authorDisplayName: String(data.authorDisplayName ?? 'CYBERELLE Editorial'),
    visibility: data.visibility === 'internal' ? 'internal' : 'public',
    featured: data.featured === true,
    seo: (data.seo as PostSeo) ?? {},
  };
}

export async function writePostVersionSnapshot(
  db: Firestore,
  postId: string,
  versionNumber: number,
  params: {
    changeType: PostVersionChangeType;
    changeSummary: string;
    actorUid: string;
    actorRole: VerifiedStaffActor['role'] | 'system';
    actorDisplayName: string;
    status: PostStatus;
    snapshot: PostVersionSnapshot;
  },
): Promise<string> {
  const id = versionDocId(versionNumber);
  await db
    .collection('posts')
    .doc(postId)
    .collection('versions')
    .doc(id)
    .set({
      schemaVersion: 1,
      versionNumber,
      changeType: params.changeType,
      changeSummary: params.changeSummary.slice(0, 200),
      actorUid: params.actorUid,
      actorRole: params.actorRole,
      actorDisplayName: params.actorDisplayName.slice(0, 60),
      status: params.status,
      snapshot: params.snapshot,
      createdAt: FieldValue.serverTimestamp(),
    });
  return id;
}

function serializePostListItem(id: string, d: Record<string, unknown>) {
  return {
    id,
    slug: String(d.slug ?? ''),
    contentType: (d.contentType as PostContentType) ?? 'article',
    alertSeverity: (d.alertSeverity as AlertSeverity | null) ?? null,
    titleAr: String(d.titleAr ?? ''),
    titleEn: String(d.titleEn ?? ''),
    summaryAr: String(d.summaryAr ?? ''),
    summaryEn: String(d.summaryEn ?? ''),
    categoryId: String(d.categoryId ?? ''),
    tagIds: Array.isArray(d.tagIds) ? d.tagIds.map(String) : [],
    authorDisplayName: String(d.authorDisplayName ?? ''),
    status: (d.status as PostStatus) ?? 'draft',
    visibility: (d.visibility === 'internal' ? 'internal' : 'public') as PostVisibility,
    featured: d.featured === true,
    readingTimeMin: Number(d.readingTimeMin ?? 1),
    currentVersion: Number(d.currentVersion ?? 1),
    coverUrls: (d.coverUrls as PostCoverUrls | null) ?? null,
    scheduledAt: (d.scheduledAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
    publishedAt: (d.publishedAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
    updatedAt: (d.updatedAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
    createdAt: (d.createdAt as Timestamp | null)?.toDate?.()?.toISOString?.() ?? null,
  };
}

function serializePostFull(
  id: string,
  d: Record<string, unknown>,
  editorialMeta?: Record<string, unknown>,
) {
  const m = editorialMeta ?? {};
  return {
    ...serializePostListItem(id, d),
    blocksAr: Array.isArray(d.blocksAr) ? (d.blocksAr as ContentBlock[]) : [],
    blocksEn: Array.isArray(d.blocksEn) ? (d.blocksEn as ContentBlock[]) : [],
    markdownAr: String(d.markdownAr ?? ''),
    markdownEn: String(d.markdownEn ?? ''),
    coverMediaId: typeof d.coverMediaId === 'string' ? d.coverMediaId : null,
    galleryMediaIds: Array.isArray(d.galleryMediaIds)
      ? d.galleryMediaIds.map(String)
      : [],
    galleryItems: Array.isArray(d.galleryItems) ? d.galleryItems : [],
    videoMediaId: typeof d.videoMediaId === 'string' ? d.videoMediaId : null,
    videoDelivery: (d.videoDelivery as PostVideoDelivery | null) ?? null,
    seo: (d.seo as PostSeo) ?? {},
    // Confidential editorial fields sourced strictly from /posts/{id}/editorial/meta
    // (fallback kept empty/legacy-safe only for unmigrated historical fixture docs).
    lastReviewNote:
      typeof m.lastReviewNote === 'string'
        ? m.lastReviewNote
        : typeof d.lastReviewNote === 'string'
          ? d.lastReviewNote
          : null,
    authorUid: String(m.authorUid ?? d.authorUid ?? ''),
    updatedByUid: String(m.updatedByUid ?? d.updatedByUid ?? ''),
    notificationSentAt:
      (m.notificationSentAt as Timestamp | null)?.toDate?.()?.toISOString?.() ??
      (d.notificationSentAt as Timestamp | null)?.toDate?.()?.toISOString?.() ??
      null,
  };
}

export async function listVerifiedMediaService(
  db: Firestore,
  rawInput: unknown,
) {
  const parsed = listVerifiedMediaInputSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid media filter payload.');
  }
  const { resourceType, limit } = parsed.data;

  let q = db
    .collection('media')
    .where('status', '==', 'ready')
    .where('visibility', '==', 'public')
    .orderBy('createdAt', 'desc')
    .limit(limit);

  if (resourceType) {
    q = db
      .collection('media')
      .where('status', '==', 'ready')
      .where('resourceType', '==', resourceType)
      .orderBy('createdAt', 'desc')
      .limit(limit);
  }

  const snap = await q.get();
  const items = snap.docs
    .map((doc) => {
      const d = doc.data();
      if (d.visibility !== 'public') return null;
      return {
        id: doc.id,
        fileName: String(d.fileName ?? ''),
        resourceType: (d.resourceType === 'video' ? 'video' : 'image') as
          | 'image'
          | 'video',
        format: String(d.format ?? ''),
        width: Number(d.width ?? 0),
        height: Number(d.height ?? 0),
        durationSec: typeof d.durationSec === 'number' ? d.durationSec : null,
        bytes: Number(d.bytes ?? 0),
        altAr: String(d.altAr ?? ''),
        altEn: String(d.altEn ?? ''),
        deliveryUrls: (d.deliveryUrls as Record<string, string> | null) ?? null,
        referenceCount: Number(d.referenceCount ?? 0),
      };
    })
    .filter((v): v is NonNullable<typeof v> => v !== null);

  return { items };
}

export async function listPostsService(db: Firestore, rawInput: unknown) {
  const parsed = listPostsInputSchema.safeParse(rawInput ?? {});
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid posts query payload.');
  }
  const { status, contentType, categoryId, tagId, search, limit } = parsed.data;

  let q = db.collection('posts').orderBy('updatedAt', 'desc').limit(limit);
  if (status && contentType) {
    q = db
      .collection('posts')
      .where('status', '==', status)
      .where('contentType', '==', contentType)
      .orderBy('updatedAt', 'desc')
      .limit(limit);
  } else if (status) {
    q = db
      .collection('posts')
      .where('status', '==', status)
      .orderBy('updatedAt', 'desc')
      .limit(limit);
  } else if (contentType) {
    q = db
      .collection('posts')
      .where('contentType', '==', contentType)
      .orderBy('updatedAt', 'desc')
      .limit(limit);
  } else if (categoryId) {
    q = db
      .collection('posts')
      .where('categoryId', '==', categoryId)
      .orderBy('updatedAt', 'desc')
      .limit(limit);
  }

  const snap = await q.get();
  const term = search?.trim().toLowerCase() ?? '';
  const items = snap.docs
    .map((doc) => serializePostListItem(doc.id, doc.data()))
    .filter((item) => {
      if (categoryId && item.categoryId !== categoryId) return false;
      if (tagId && !item.tagIds.includes(tagId)) return false;
      if (term) {
        const haystack =
          `${item.titleAr} ${item.titleEn} ${item.slug} ${item.summaryAr} ${item.summaryEn}`.toLowerCase();
        if (!haystack.includes(term)) return false;
      }
      return true;
    });

  return { posts: items };
}

export async function listPostVersionsService(db: Firestore, rawInput: unknown) {
  const parsed = postIdInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid postId.');
  }
  const snap = await db
    .collection('posts')
    .doc(parsed.data.postId)
    .collection('versions')
    .orderBy('versionNumber', 'desc')
    .limit(30)
    .get();

  return {
    versions: snap.docs.map((doc) => {
      const d = doc.data();
      return {
        id: doc.id,
        versionNumber: Number(d.versionNumber ?? 1),
        changeType: String(d.changeType ?? 'edit'),
        changeSummary: String(d.changeSummary ?? ''),
        actorUid: String(d.actorUid ?? ''),
        actorRole: String(d.actorRole ?? ''),
        actorDisplayName: String(d.actorDisplayName ?? ''),
        status: String(d.status ?? 'draft') as PostStatus,
        createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
        titleAr: String(d.snapshot?.titleAr ?? ''),
        titleEn: String(d.snapshot?.titleEn ?? ''),
      };
    }),
  };
}

export async function getPostDetailService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
) {
  const parsed = postIdInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid postId.');
  }
  const { postId } = parsed.data;
  const postSnap = await db.collection('posts').doc(postId).get();
  if (!postSnap.exists) {
    throw new HttpsError('not-found', 'Post not found.');
  }

  const isAdmin = actor.role === 'admin' || actor.role === 'super_admin';
  const [versionsRes, editorialSnap, logsSnap] = await Promise.all([
    listPostVersionsService(db, { postId }),
    db.collection('posts').doc(postId).collection('editorial').doc('meta').get(),
    isAdmin
      ? db
          .collection('admin_activity_logs')
          .where('targetType', '==', 'posts')
          .where('targetId', '==', postId)
          .limit(20)
          .get()
      : db
          .collection('admin_activity_logs')
          .where('actorUid', '==', actor.uid)
          .where('targetType', '==', 'posts')
          .where('targetId', '==', postId)
          .limit(20)
          .get()
          .catch(() => null),
  ]);

  const auditLogs = logsSnap
    ? logsSnap.docs
        .map((doc) => {
          const d = doc.data();
          return {
            id: doc.id,
            actorRole: String(d.actorRole ?? ''),
            action: String(d.action ?? ''),
            targetType: String(d.targetType ?? ''),
            targetId: String(d.targetId ?? ''),
            summary: String(d.summary ?? ''),
            createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
          };
        })
        .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''))
    : [];

  return {
    post: serializePostFull(
      postSnap.id,
      postSnap.data() ?? {},
      editorialSnap.exists ? (editorialSnap.data() ?? {}) : undefined,
    ),
    versions: versionsRes.versions,
    auditLogs,
  };
}

export async function createPostService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  rateLimiter: SlidingWindowRateLimiter,
  nowMs: number = Date.now(),
) {
  const limit = rateLimiter.consume(
    `write:${actor.uid}`,
    RATE_LIMIT_RULES.adminWrite,
    nowMs,
  );
  if (!limit.allowed) {
    throw new HttpsError(
      'resource-exhausted',
      'Too many write requests. Please slow down.',
    );
  }

  const parsed = postInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      `Invalid post payload: ${parsed.error.issues[0]?.message ?? 'validation failed'}`,
    );
  }
  const data = parsed.data;
  const uniqueTags = [...new Set(data.tagIds)];
  const uniqueGallery = [...new Set(data.galleryMediaIds)];

  await Promise.all([
    assertUniquePostSlug(db, data.slug),
    assertTaxonomyExists(db, data.categoryId, uniqueTags),
  ]);

  const media = await resolveAndValidateMedia(db, {
    visibility: data.visibility,
    coverMediaId: data.coverMediaId,
    galleryMediaIds: uniqueGallery,
    videoMediaId: data.videoMediaId,
    blocksAr: data.blocksAr as ContentBlock[],
    blocksEn: data.blocksEn as ContentBlock[],
  });

  const markdownAr = blocksToMarkdown(media.blocksAr) || data.markdownAr;
  const markdownEn = blocksToMarkdown(media.blocksEn) || data.markdownEn;
  const readingTimeMin = estimateReadingTimeMin({
    summaryAr: data.summaryAr,
    summaryEn: data.summaryEn,
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
  });

  const alertSeverity: AlertSeverity | null =
    data.contentType === 'security_alert'
      ? data.alertSeverity ?? 'warning'
      : null;

  const postRef = db.collection('posts').doc();
  const editorialRef = postRef.collection('editorial').doc('meta');
  // Public projection — strictly ZERO authorUid, updatedByUid, lastReviewNote,
  // or notificationSentAt stored on /posts/{postId}.
  const payload = {
    schemaVersion: 1 as const,
    slug: data.slug,
    contentType: data.contentType,
    alertSeverity,
    titleAr: data.titleAr,
    titleEn: data.titleEn,
    summaryAr: data.summaryAr,
    summaryEn: data.summaryEn,
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
    markdownAr,
    markdownEn,
    coverMediaId: data.coverMediaId,
    coverUrls: media.coverUrls,
    galleryMediaIds: uniqueGallery,
    galleryItems: media.galleryItems,
    videoMediaId: data.videoMediaId,
    videoDelivery: media.videoDelivery,
    categoryId: data.categoryId,
    tagIds: uniqueTags,
    authorDisplayName: data.authorDisplayName || actor.displayName,
    status: 'draft' as PostStatus,
    visibility: data.visibility,
    featured: data.featured,
    readingTimeMin,
    seo: data.seo,
    currentVersion: 1,
    scheduledAt: null,
    publishedAt: null,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  };

  const batch = db.batch();
  batch.set(postRef, payload);
  batch.set(editorialRef, {
    schemaVersion: 1,
    authorUid: actor.uid,
    updatedByUid: actor.uid,
    lastReviewNote: null,
    notificationSentAt: null,
    updatedAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();

  await Promise.all([
    syncMediaReferences(db, postRef.id, new Set(), media.allMediaIds),
    adjustTaxonomyCounters(db, null, data.categoryId, [], uniqueTags),
    writePostVersionSnapshot(db, postRef.id, 1, {
      changeType: 'create',
      changeSummary: `Initial ${data.contentType} draft created`,
      actorUid: actor.uid,
      actorRole: actor.role,
      actorDisplayName: actor.displayName,
      status: 'draft',
      snapshot: buildVersionSnapshot(payload),
    }),
    writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'post.create',
      targetType: 'posts',
      targetId: postRef.id,
      summary: `Created ${data.contentType} draft '${data.titleEn || data.titleAr}'`,
      diffKeys: ['slug', 'contentType', 'categoryId', 'status'],
    }),
  ]);

  return {
    postId: postRef.id,
    status: 'draft' as PostStatus,
    currentVersion: 1,
    readingTimeMin,
  };
}

export async function updatePostService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  rateLimiter: SlidingWindowRateLimiter,
  nowMs: number = Date.now(),
) {
  const limit = rateLimiter.consume(
    `write:${actor.uid}`,
    RATE_LIMIT_RULES.adminWrite,
    nowMs,
  );
  if (!limit.allowed) {
    throw new HttpsError(
      'resource-exhausted',
      'Too many write requests. Please slow down.',
    );
  }

  const parsed = updatePostInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      `Invalid post update payload: ${parsed.error.issues[0]?.message ?? 'validation failed'}`,
    );
  }
  const { postId, autosave, changeSummary, ...data } = parsed.data;
  const postRef = db.collection('posts').doc(postId);
  const existingSnap = await postRef.get();
  if (!existingSnap.exists) {
    throw new HttpsError('not-found', 'Post not found.');
  }
  const prev = existingSnap.data() ?? {};
  const currentStatus = (prev.status as PostStatus) ?? 'draft';

  if (currentStatus === 'archived') {
    throw new HttpsError(
      'failed-precondition',
      'Restore archived post to draft before editing.',
    );
  }
  if (
    actor.role === 'editor' &&
    currentStatus !== 'draft' &&
    currentStatus !== 'in_review'
  ) {
    throw new HttpsError(
      'permission-denied',
      `Editors cannot modify posts in '${currentStatus}' status.`,
    );
  }

  const uniqueTags = [...new Set(data.tagIds)];
  const uniqueGallery = [...new Set(data.galleryMediaIds)];

  await Promise.all([
    data.slug !== prev.slug
      ? assertUniquePostSlug(db, data.slug, postId)
      : Promise.resolve(),
    assertTaxonomyExists(db, data.categoryId, uniqueTags),
  ]);

  const media = await resolveAndValidateMedia(db, {
    visibility: data.visibility,
    coverMediaId: data.coverMediaId,
    galleryMediaIds: uniqueGallery,
    videoMediaId: data.videoMediaId,
    blocksAr: data.blocksAr as ContentBlock[],
    blocksEn: data.blocksEn as ContentBlock[],
  });

  const markdownAr = blocksToMarkdown(media.blocksAr) || data.markdownAr;
  const markdownEn = blocksToMarkdown(media.blocksEn) || data.markdownEn;
  const readingTimeMin = estimateReadingTimeMin({
    summaryAr: data.summaryAr,
    summaryEn: data.summaryEn,
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
  });

  const alertSeverity: AlertSeverity | null =
    data.contentType === 'security_alert'
      ? data.alertSeverity ?? 'warning'
      : null;

  const prevVersion = Number(prev.currentVersion ?? 1);
  const nextVersion = autosave ? prevVersion : prevVersion + 1;

  const nextFields = {
    slug: data.slug,
    contentType: data.contentType,
    alertSeverity,
    titleAr: data.titleAr,
    titleEn: data.titleEn,
    summaryAr: data.summaryAr,
    summaryEn: data.summaryEn,
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
    markdownAr,
    markdownEn,
    coverMediaId: data.coverMediaId,
    coverUrls: media.coverUrls,
    galleryMediaIds: uniqueGallery,
    galleryItems: media.galleryItems,
    videoMediaId: data.videoMediaId,
    videoDelivery: media.videoDelivery,
    categoryId: data.categoryId,
    tagIds: uniqueTags,
    authorDisplayName: data.authorDisplayName || String(prev.authorDisplayName ?? actor.displayName),
    visibility: data.visibility,
    featured: data.featured,
    readingTimeMin,
    seo: data.seo,
    currentVersion: nextVersion,
    updatedAt: FieldValue.serverTimestamp(),
  };

  const diffKeys = Object.keys(nextFields).filter(
    (k) =>
      k !== 'updatedAt' &&
      k !== 'currentVersion' &&
      JSON.stringify(prev[k]) !== JSON.stringify((nextFields as Record<string, unknown>)[k]),
  );

  const editBatch = db.batch();
  editBatch.update(postRef, nextFields);
  editBatch.set(
    postRef.collection('editorial').doc('meta'),
    {
      schemaVersion: 1,
      updatedByUid: actor.uid,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  syncPublicPostProjectionInBatch(
    editBatch,
    db,
    postId,
    { ...prev, ...nextFields, status: currentStatus },
    nowMs,
  );
  await editBatch.commit();

  const prevMediaIds = collectMediaIdsFromRawPost(prev);
  const prevTags = Array.isArray(prev.tagIds) ? prev.tagIds.map(String) : [];

  const sideEffects: Promise<unknown>[] = [
    syncMediaReferences(db, postId, prevMediaIds, media.allMediaIds),
    adjustTaxonomyCounters(
      db,
      typeof prev.categoryId === 'string' ? prev.categoryId : null,
      data.categoryId,
      prevTags,
      uniqueTags,
    ),
  ];

  if (!autosave) {
    sideEffects.push(
      writePostVersionSnapshot(db, postId, nextVersion, {
        changeType: 'edit',
        changeSummary:
          changeSummary?.trim() ||
          (diffKeys.length > 0
            ? `Updated fields: ${diffKeys.slice(0, 6).join(', ')}`
            : 'Saved editorial revision'),
        actorUid: actor.uid,
        actorRole: actor.role,
        actorDisplayName: actor.displayName,
        status: currentStatus,
        snapshot: buildVersionSnapshot(nextFields),
      }),
      writeActivityLog(db, {
        actorUid: actor.uid,
        actorRole: actor.role,
        action: 'post.update',
        targetType: 'posts',
        targetId: postId,
        summary: `Updated post '${data.titleEn || data.titleAr}' (v${nextVersion})`,
        diffKeys: diffKeys.slice(0, 30),
      }),
    );
  }

  await Promise.all(sideEffects);

  return {
    postId,
    autosaved: autosave,
    currentVersion: nextVersion,
    readingTimeMin,
    updatedAtIso: new Date(nowMs).toISOString(),
  };
}

export async function transitionPostStatusService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  nowMs: number = Date.now(),
) {
  const parsed = postTransitionSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError(
      'invalid-argument',
      'Invalid post status transition payload.',
    );
  }
  const { postId, targetStatus, scheduledAtIso, reviewNote } = parsed.data;
  const postRef = db.collection('posts').doc(postId);
  const snap = await postRef.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Post not found.');
  }
  const prev = snap.data() ?? {};
  const fromStatus = (prev.status as PostStatus) ?? 'draft';

  try {
    assertValidTransition(fromStatus, targetStatus, actor.role);
  } catch (err) {
    const msg = err instanceof Error ? err.message : 'Transition denied.';
    const code = msg.startsWith('Role') ? 'permission-denied' : 'failed-precondition';
    throw new HttpsError(code, msg);
  }

  // Validate content completeness before scheduling or publishing
  if (targetStatus === 'scheduled' || targetStatus === 'published') {
    const hasTitle =
      String(prev.titleAr ?? '').trim().length > 0 ||
      String(prev.titleEn ?? '').trim().length > 0;
    const hasBody =
      (Array.isArray(prev.blocksAr) && prev.blocksAr.length > 0) ||
      (Array.isArray(prev.blocksEn) && prev.blocksEn.length > 0) ||
      String(prev.summaryAr ?? '').trim().length > 0 ||
      String(prev.summaryEn ?? '').trim().length > 0;
    if (!hasTitle || !hasBody) {
      throw new HttpsError(
        'failed-precondition',
        'Post must include a title and content/summary before scheduling or publishing.',
      );
    }
  }

  if (targetStatus === 'published' || targetStatus === 'scheduled') {
    const pubSettings = await db.collection('platform_settings').doc('public').get();
    if (targetStatus === 'published' && pubSettings.exists && pubSettings.data()?.publishingEnabled === false) {
      throw new HttpsError(
        'failed-precondition',
        'Public publishing is currently disabled in platform settings.',
      );
    }
    if (targetStatus === 'scheduled' && pubSettings.exists && pubSettings.data()?.schedulingEnabled === false) {
      throw new HttpsError(
        'failed-precondition',
        'Post scheduling is currently disabled in platform settings.',
      );
    }
  }

  let scheduledTimestamp: Timestamp | null = null;
  if (targetStatus === 'scheduled') {
    if (!scheduledAtIso) {
      throw new HttpsError(
        'invalid-argument',
        'scheduledAtIso is required when scheduling a post.',
      );
    }
    const ms = Date.parse(scheduledAtIso);
    if (Number.isNaN(ms) || ms <= nowMs) {
      throw new HttpsError(
        'invalid-argument',
        'Scheduled publication time must be strictly in the future.',
      );
    }
    scheduledTimestamp = Timestamp.fromMillis(ms);
  }

  const nextVersion = Number(prev.currentVersion ?? 1) + 1;
  const patch: Record<string, unknown> = {
    status: targetStatus,
    currentVersion: nextVersion,
    updatedAt: FieldValue.serverTimestamp(),
  };

  const editorialMetaRef = postRef.collection('editorial').doc('meta');
  const editorialPatch: Record<string, unknown> = {
    schemaVersion: 1,
    updatedByUid: actor.uid,
    updatedAt: FieldValue.serverTimestamp(),
  };
  if (typeof reviewNote === 'string' && reviewNote.trim().length > 0) {
    editorialPatch.lastReviewNote = reviewNote.trim();
  }

  const jobRef = db.collection('publishing_jobs').doc(`scheduled_publish_${postId}`);

  if (targetStatus === 'scheduled' && scheduledTimestamp) {
    patch.scheduledAt = scheduledTimestamp;
    await db.runTransaction(async (tx) => {
      tx.update(postRef, patch);
      tx.set(editorialMetaRef, editorialPatch, { merge: true });
      syncPublicPostProjectionInTx(
        tx,
        db,
        postId,
        { ...prev, ...patch },
        nowMs,
      );
      tx.set(jobRef, {
        schemaVersion: 1,
        jobType: 'scheduled_publish',
        targetId: postId,
        status: 'pending',
        runAt: scheduledTimestamp,
        attempts: 0,
        maxAttempts: 5,
        lastError: null,
        idempotencyKey: `scheduled_publish:${postId}:${scheduledAtIso}`,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    });
  } else {
    patch.scheduledAt = null;
    if (targetStatus === 'published') {
      patch.publishedAt = Timestamp.fromMillis(nowMs);
    }
    await db.runTransaction(async (tx) => {
      const jobSnap = await tx.get(jobRef);
      tx.update(postRef, patch);
      tx.set(editorialMetaRef, editorialPatch, { merge: true });
      syncPublicPostProjectionInTx(
        tx,
        db,
        postId,
        { ...prev, ...patch },
        nowMs,
      );
      if (jobSnap.exists && jobSnap.data()?.status === 'pending') {
        tx.update(jobRef, {
          status: 'cancelled',
          updatedAt: FieldValue.serverTimestamp(),
        });
      }
    });
  }

  const summary =
    reviewNote?.trim()
      ? `${fromStatus} -> ${targetStatus}: ${reviewNote.trim()}`
      : `Transitioned post from ${fromStatus} to ${targetStatus}`;

  await Promise.all([
    writePostVersionSnapshot(db, postId, nextVersion, {
      changeType: 'transition',
      changeSummary: summary,
      actorUid: actor.uid,
      actorRole: actor.role,
      actorDisplayName: actor.displayName,
      status: targetStatus,
      snapshot: buildVersionSnapshot({ ...prev, ...patch }),
    }),
    writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: `post.transition`,
      targetType: 'posts',
      targetId: postId,
      summary,
      diffKeys: ['status', ...(targetStatus === 'scheduled' ? ['scheduledAt'] : [])],
    }),
  ]);

  return {
    postId,
    fromStatus,
    status: targetStatus,
    currentVersion: nextVersion,
    scheduledAtIso: scheduledTimestamp ? scheduledAtIso ?? null : null,
  };
}

export async function restorePostVersionService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
  nowMs: number = Date.now(),
) {
  const parsed = postVersionRestoreSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid restore version payload.');
  }
  const { postId, versionNumber } = parsed.data;
  const postRef = db.collection('posts').doc(postId);
  const [postSnap, verSnap] = await Promise.all([
    postRef.get(),
    postRef.collection('versions').doc(versionDocId(versionNumber)).get(),
  ]);

  if (!postSnap.exists) {
    throw new HttpsError('not-found', 'Post not found.');
  }
  if (!verSnap.exists) {
    throw new HttpsError('not-found', `Version ${versionNumber} not found.`);
  }

  const prev = postSnap.data() ?? {};
  const currentStatus = (prev.status as PostStatus) ?? 'draft';
  if (currentStatus === 'archived') {
    throw new HttpsError(
      'failed-precondition',
      'Restore archived post to draft before restoring a previous version.',
    );
  }
  if (
    actor.role === 'editor' &&
    currentStatus !== 'draft' &&
    currentStatus !== 'in_review'
  ) {
    throw new HttpsError(
      'permission-denied',
      `Editors cannot restore versions while post is '${currentStatus}'.`,
    );
  }

  const snapData = (verSnap.data()?.snapshot ?? {}) as PostVersionSnapshot;
  const uniqueTags = [...new Set(snapData.tagIds ?? [])];
  const uniqueGallery = [...new Set(snapData.galleryMediaIds ?? [])];

  await Promise.all([
    snapData.slug !== prev.slug
      ? assertUniquePostSlug(db, snapData.slug, postId)
      : Promise.resolve(),
    assertTaxonomyExists(db, snapData.categoryId, uniqueTags),
  ]);

  const media = await resolveAndValidateMedia(db, {
    visibility: snapData.visibility ?? 'public',
    coverMediaId: snapData.coverMediaId ?? null,
    galleryMediaIds: uniqueGallery,
    videoMediaId: snapData.videoMediaId ?? null,
    blocksAr: (snapData.blocksAr ?? []) as ContentBlock[],
    blocksEn: (snapData.blocksEn ?? []) as ContentBlock[],
  });

  const markdownAr = blocksToMarkdown(media.blocksAr);
  const markdownEn = blocksToMarkdown(media.blocksEn);
  const readingTimeMin = estimateReadingTimeMin({
    summaryAr: snapData.summaryAr,
    summaryEn: snapData.summaryEn,
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
  });

  const nextVersion = Number(prev.currentVersion ?? 1) + 1;
  const restoredFields = {
    slug: snapData.slug,
    contentType: snapData.contentType ?? 'article',
    alertSeverity:
      snapData.contentType === 'security_alert'
        ? snapData.alertSeverity ?? 'warning'
        : null,
    titleAr: snapData.titleAr ?? '',
    titleEn: snapData.titleEn ?? '',
    summaryAr: snapData.summaryAr ?? '',
    summaryEn: snapData.summaryEn ?? '',
    blocksAr: media.blocksAr,
    blocksEn: media.blocksEn,
    markdownAr,
    markdownEn,
    coverMediaId: snapData.coverMediaId ?? null,
    coverUrls: media.coverUrls,
    galleryMediaIds: uniqueGallery,
    galleryItems: media.galleryItems,
    videoMediaId: snapData.videoMediaId ?? null,
    videoDelivery: media.videoDelivery,
    categoryId: snapData.categoryId,
    tagIds: uniqueTags,
    authorDisplayName: snapData.authorDisplayName ?? actor.displayName,
    visibility: snapData.visibility ?? 'public',
    featured: snapData.featured === true,
    readingTimeMin,
    seo: snapData.seo ?? {},
    currentVersion: nextVersion,
    updatedAt: FieldValue.serverTimestamp(),
  };

  const restoreBatch = db.batch();
  restoreBatch.update(postRef, restoredFields);
  restoreBatch.set(
    postRef.collection('editorial').doc('meta'),
    {
      schemaVersion: 1,
      updatedByUid: actor.uid,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  syncPublicPostProjectionInBatch(
    restoreBatch,
    db,
    postId,
    { ...prev, ...restoredFields, status: currentStatus },
    nowMs,
  );
  await restoreBatch.commit();

  const prevMediaIds = collectMediaIdsFromRawPost(prev);
  const prevTags = Array.isArray(prev.tagIds) ? prev.tagIds.map(String) : [];

  await Promise.all([
    syncMediaReferences(db, postId, prevMediaIds, media.allMediaIds),
    adjustTaxonomyCounters(
      db,
      typeof prev.categoryId === 'string' ? prev.categoryId : null,
      snapData.categoryId,
      prevTags,
      uniqueTags,
    ),
    writePostVersionSnapshot(db, postId, nextVersion, {
      changeType: 'restore',
      changeSummary: `Restored content from v${versionNumber}`,
      actorUid: actor.uid,
      actorRole: actor.role,
      actorDisplayName: actor.displayName,
      status: currentStatus,
      snapshot: buildVersionSnapshot(restoredFields),
    }),
    writeActivityLog(db, {
      actorUid: actor.uid,
      actorRole: actor.role,
      action: 'post.version_restore',
      targetType: 'posts',
      targetId: postId,
      summary: `Restored post from v${versionNumber} as v${nextVersion}`,
      diffKeys: ['currentVersion', 'snapshot'],
    }),
  ]);

  return {
    postId,
    restoredFromVersion: versionNumber,
    currentVersion: nextVersion,
  };
}

export async function deletePostService(
  db: Firestore,
  actor: VerifiedStaffActor,
  rawInput: unknown,
) {
  const parsed = postIdInputSchema.safeParse(rawInput);
  if (!parsed.success) {
    throw new HttpsError('invalid-argument', 'Invalid postId.');
  }
  const { postId } = parsed.data;
  const postRef = db.collection('posts').doc(postId);
  const snap = await postRef.get();
  if (!snap.exists) {
    throw new HttpsError('not-found', 'Post not found.');
  }
  const prev = snap.data() ?? {};
  const status = (prev.status as PostStatus) ?? 'draft';

  if (!canDeletePost(status, actor.role)) {
    throw new HttpsError(
      actor.role === 'editor' ? 'permission-denied' : 'failed-precondition',
      'Only archived posts can be permanently deleted by admin or super_admin.',
    );
  }

  const prevMediaIds = collectMediaIdsFromRawPost(prev);
  const prevTags = Array.isArray(prev.tagIds) ? prev.tagIds.map(String) : [];

  await Promise.all([
    syncMediaReferences(db, postId, prevMediaIds, new Set()),
    adjustTaxonomyCounters(
      db,
      typeof prev.categoryId === 'string' ? prev.categoryId : null,
      null,
      prevTags,
      [],
    ),
  ]);

  // Delete versions subcollection docs + any pending publishing job
  const versionsSnap = await postRef.collection('versions').get();
  const batch = db.batch();
  for (const vDoc of versionsSnap.docs) {
    batch.delete(vDoc.ref);
  }
  batch.delete(postRef.collection('editorial').doc('meta'));
  batch.delete(db.collection('public_posts').doc(postId));
  const jobRef = db.collection('publishing_jobs').doc(`scheduled_publish_${postId}`);
  const jobSnap = await jobRef.get();
  if (jobSnap.exists) {
    batch.delete(jobRef);
  }
  batch.delete(postRef);
  await batch.commit();

  await writeActivityLog(db, {
    actorUid: actor.uid,
    actorRole: actor.role,
    action: 'post.delete',
    targetType: 'posts',
    targetId: postId,
    summary: `Permanently deleted archived post '${String(prev.slug ?? postId)}'`,
    diffKeys: ['deleted'],
  });

  return { postId, deleted: true };
}
