import { FieldValue, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { z } from 'zod';
import { writeActivityLog } from '../audit/log';
import {
  DEFAULT_CATEGORIES,
  type AlertSeverity,
  type ContentBlock,
  type PostContentType,
} from '../types/models';
import { postInputSchema, tagInputSchema } from '../validation/schemas';
import { blocksToMarkdown, estimateReadingTimeMin } from './markdown';
import {
  buildPublicPostProjection,
  writePostVersionSnapshot,
} from './posts';

const fixtureTagSchema = tagInputSchema.extend({
  id: z.string().trim().min(1).max(100),
});

export const textPostFixtureSchema = z
  .object({
    schemaVersion: z.literal(1),
    description: z.string().trim().min(1).max(400),
    tags: z.array(fixtureTagSchema).max(50).default([]),
    posts: z.array(postInputSchema).min(1).max(50),
  })
  .strict();

export type ValidatedTextPostFixture = z.infer<typeof textPostFixtureSchema>;

/**
 * Validates a text-only awareness post fixture strictly using CYBERELLE's
 * canonical M2/M5 Zod schemas while forbidding media IDs or media blocks.
 */
export function validateTextPostFixture(raw: unknown): ValidatedTextPostFixture {
  const parsed = textPostFixtureSchema.safeParse(raw);
  if (!parsed.success) {
    const first = parsed.error.issues[0];
    throw new Error(
      `Invalid text post fixture at ${first?.path.join('.') || 'root'}: ${first?.message ?? 'validation failed'}`,
    );
  }

  const seenSlugs = new Set<string>();
  const validCatIds = new Set<string>(DEFAULT_CATEGORIES.map((c) => c.id));
  for (const post of parsed.data.posts) {
    if (seenSlugs.has(post.slug)) {
      throw new Error(`Duplicate post slug inside fixture: '${post.slug}'`);
    }
    seenSlugs.add(post.slug);

    if (!validCatIds.has(post.categoryId)) {
      throw new Error(
        `Post '${post.slug}' references unknown category '${post.categoryId}'`,
      );
    }

    if (
      post.coverMediaId !== null ||
      post.videoMediaId !== null ||
      post.galleryMediaIds.length > 0
    ) {
      throw new Error(
        `Text-only post '${post.slug}' must not contain cover/video/gallery media IDs`,
      );
    }

    for (const block of [...post.blocksAr, ...post.blocksEn]) {
      if (block.type === 'image' || block.type === 'video') {
        throw new Error(
          `Text-only post '${post.slug}' must not contain inline '${block.type}' blocks`,
        );
      }
    }
  }

  return parsed.data;
}

export interface PublishTextPostsOptions {
  dryRun: boolean;
  actorUid: string;
  actorDisplayName: string;
  nowMs?: number;
}

export interface PublishTextPostsResult {
  dryRun: boolean;
  totalInFixture: number;
  wouldCreate: string[];
  createdPostIds: string[];
  skippedDuplicateSlugs: string[];
  categoriesSeeded: number;
  tagsSeeded: number;
}

/**
 * Trusted server/CLI batch publisher reusing the exact M5/M9 editorial and
 * `/public_posts` projection invariants.
 * - Never writes confidential metadata (`authorUid`, `updatedByUid`, etc.) to `/public_posts`.
 * - Defaults to zero-write dry-run preview when `dryRun: true`.
 * - Idempotently skips slugs that already exist in `/posts`.
 */
export async function publishTextPostsBatch(
  db: Firestore,
  rawFixture: unknown,
  opts: PublishTextPostsOptions,
): Promise<PublishTextPostsResult> {
  const fixture = validateTextPostFixture(rawFixture);
  const nowMs = opts.nowMs ?? Date.now();

  const existingBySlug = new Map<string, string>();
  for (const post of fixture.posts) {
    const snap = await db
      .collection('posts')
      .where('slug', '==', post.slug)
      .limit(1)
      .get();
    if (!snap.empty) {
      existingBySlug.set(post.slug, snap.docs[0].id);
    }
  }

  const skippedDuplicateSlugs = fixture.posts
    .filter((p) => existingBySlug.has(p.slug))
    .map((p) => p.slug);
  const toCreate = fixture.posts.filter((p) => !existingBySlug.has(p.slug));

  if (opts.dryRun) {
    return {
      dryRun: true,
      totalInFixture: fixture.posts.length,
      wouldCreate: toCreate.map((p) => p.slug),
      createdPostIds: [],
      skippedDuplicateSlugs,
      categoriesSeeded: 0,
      tagsSeeded: 0,
    };
  }

  // 1. Seed default categories idempotently
  let categoriesSeeded = 0;
  for (const cat of DEFAULT_CATEGORIES) {
    const ref = db.collection('categories').doc(cat.id);
    if (!(await ref.get()).exists) {
      await ref.set({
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
      categoriesSeeded++;
    }
  }

  // 2. Seed fixture tags idempotently
  let tagsSeeded = 0;
  for (const tag of fixture.tags) {
    const ref = db.collection('tags').doc(tag.id);
    if (!(await ref.get()).exists) {
      await ref.set({
        schemaVersion: 1,
        slug: tag.slug,
        nameAr: tag.nameAr,
        nameEn: tag.nameEn,
        active: true,
        postCount: 0,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      tagsSeeded++;
    }
  }

  // 3. Atomically write each text post to /posts, /editorial/meta, /public_posts, and counters
  const createdPostIds: string[] = [];
  const publishedAtTs = Timestamp.fromMillis(nowMs);

  for (const data of toCreate) {
    const uniqueTags = [...new Set(data.tagIds)];
    const markdownAr = blocksToMarkdown(data.blocksAr as ContentBlock[]) || data.markdownAr;
    const markdownEn = blocksToMarkdown(data.blocksEn as ContentBlock[]) || data.markdownEn;
    const readingTimeMin = estimateReadingTimeMin({
      summaryAr: data.summaryAr,
      summaryEn: data.summaryEn,
      blocksAr: data.blocksAr as ContentBlock[],
      blocksEn: data.blocksEn as ContentBlock[],
    });
    const alertSeverity: AlertSeverity | null =
      data.contentType === 'security_alert'
        ? data.alertSeverity ?? 'warning'
        : null;

    const postRef = db.collection('posts').doc(`seed_${data.slug}`);
    const editorialRef = postRef.collection('editorial').doc('meta');
    const publicRef = db.collection('public_posts').doc(postRef.id);

    const editorialPayload = {
      schemaVersion: 1 as const,
      slug: data.slug,
      contentType: data.contentType as PostContentType,
      alertSeverity,
      titleAr: data.titleAr,
      titleEn: data.titleEn,
      summaryAr: data.summaryAr,
      summaryEn: data.summaryEn,
      blocksAr: data.blocksAr,
      blocksEn: data.blocksEn,
      markdownAr,
      markdownEn,
      coverMediaId: null,
      coverUrls: null,
      galleryMediaIds: [],
      galleryItems: [],
      videoMediaId: null,
      videoDelivery: null,
      categoryId: data.categoryId,
      tagIds: uniqueTags,
      authorDisplayName: data.authorDisplayName || opts.actorDisplayName,
      status: 'published' as const,
      visibility: 'public' as const,
      featured: data.featured,
      readingTimeMin,
      seo: data.seo,
      currentVersion: 1,
      scheduledAt: null,
      publishedAt: publishedAtTs,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    };

    const created = await db.runTransaction(async (tx) => {
      const existing = await tx.get(postRef);
      if (existing.exists) return false;
      tx.set(postRef, editorialPayload);
      tx.set(editorialRef, {
        schemaVersion: 1,
        authorUid: opts.actorUid,
        updatedByUid: opts.actorUid,
        lastReviewNote: 'Seeded via trusted text-only CLI utility',
        notificationSentAt: null,
        updatedAt: FieldValue.serverTimestamp(),
      });
      tx.set(publicRef, buildPublicPostProjection(editorialPayload, publishedAtTs));
      tx.update(db.collection('categories').doc(data.categoryId), {
        postCount: FieldValue.increment(1),
      });
      for (const tagId of uniqueTags) {
        tx.update(db.collection('tags').doc(tagId), {
          postCount: FieldValue.increment(1),
        });
      }
      return true;
    });

    if (!created) {
      skippedDuplicateSlugs.push(data.slug);
      continue;
    }

    createdPostIds.push(postRef.id);
    await Promise.all([
      writePostVersionSnapshot(db, postRef.id, 1, {
        changeType: 'create',
        changeSummary: 'Published bilingual text-only awareness post via trusted CLI',
        actorUid: opts.actorUid,
        actorRole: 'system',
        actorDisplayName: opts.actorDisplayName,
        status: 'published',
        snapshot: {
          slug: data.slug,
          contentType: data.contentType as PostContentType,
          alertSeverity,
          titleAr: data.titleAr,
          titleEn: data.titleEn,
          summaryAr: data.summaryAr,
          summaryEn: data.summaryEn,
          blocksAr: data.blocksAr as ContentBlock[],
          blocksEn: data.blocksEn as ContentBlock[],
          coverMediaId: null,
          galleryMediaIds: [],
          videoMediaId: null,
          categoryId: data.categoryId,
          tagIds: uniqueTags,
          authorDisplayName: data.authorDisplayName || opts.actorDisplayName,
          visibility: 'public',
          featured: data.featured,
          seo: data.seo,
        },
      }),
      writeActivityLog(db, {
        actorUid: opts.actorUid,
        actorRole: 'system',
        action: 'post.cli_text_publish',
        targetType: 'posts',
        targetId: postRef.id,
        summary: `Published text-only post '${data.slug}' via trusted CLI`,
        diffKeys: ['slug', 'status', 'public_posts'],
      }),
    ]);
  }

  return {
    dryRun: false,
    totalInFixture: fixture.posts.length,
    wouldCreate: [],
    createdPostIds,
    skippedDuplicateSlugs,
    categoriesSeeded,
    tagsSeeded,
  };
}
