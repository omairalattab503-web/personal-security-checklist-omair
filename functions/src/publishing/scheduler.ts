import { FieldValue, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { writeActivityLog } from '../audit/log';
import type { ContentBlock, PostContentType, AlertSeverity, PostSeo } from '../types/models';
import {
  syncPublicPostProjectionInTx,
  writePostVersionSnapshot,
} from './posts';

export interface ScheduledPublishSummary {
  checked: number;
  publishedPostIds: string[];
  skippedDisabled: boolean;
}

/**
 * Idempotent scheduled publishing worker.
 * Promotes due `scheduled` posts (`scheduledAt <= nowMs`) to `published`
 * inside a Firestore transaction, preventing duplicate publication if invoked
 * concurrently or retried.
 */
export async function runScheduledPublishingService(
  db: Firestore,
  nowMs: number = Date.now(),
): Promise<ScheduledPublishSummary> {
  const pubSettings = await db.collection('platform_settings').doc('public').get();
  if (
    pubSettings.exists &&
    (pubSettings.data()?.publishingEnabled === false ||
      pubSettings.data()?.schedulingEnabled === false)
  ) {
    return { checked: 0, publishedPostIds: [], skippedDisabled: true };
  }

  const dueSnap = await db
    .collection('posts')
    .where('status', '==', 'scheduled')
    .where('scheduledAt', '<=', Timestamp.fromMillis(nowMs))
    .limit(25)
    .get();

  const publishedPostIds: string[] = [];

  for (const docSnap of dueSnap.docs) {
    const postRef = docSnap.ref;
    const jobRef = db
      .collection('publishing_jobs')
      .doc(`scheduled_publish_${docSnap.id}`);

    const outcome = await db.runTransaction(async (tx) => {
      const [fresh, jobSnap] = await Promise.all([
        tx.get(postRef),
        tx.get(jobRef),
      ]);
      if (!fresh.exists) return null;
      const d = fresh.data() ?? {};
      if (d.status !== 'scheduled') return null;
      const schedMs = d.scheduledAt?.toMillis?.() ?? Number.POSITIVE_INFINITY;
      if (schedMs > nowMs) return null;

      const nextVersion = Number(d.currentVersion ?? 1) + 1;
      const effectivePublishedAt = Timestamp.fromMillis(Math.min(schedMs, nowMs));
      tx.update(postRef, {
        status: 'published',
        publishedAt: effectivePublishedAt,
        scheduledAt: null,
        currentVersion: nextVersion,
        updatedAt: FieldValue.serverTimestamp(),
      });
      syncPublicPostProjectionInTx(
        tx,
        db,
        docSnap.id,
        {
          ...d,
          status: 'published',
          publishedAt: effectivePublishedAt,
          scheduledAt: null,
        },
        nowMs,
      );
      tx.set(
        postRef.collection('editorial').doc('meta'),
        {
          schemaVersion: 1,
          updatedByUid: 'system',
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );

      if (jobSnap.exists) {
        tx.update(jobRef, {
          status: 'completed',
          attempts: Number(jobSnap.data()?.attempts ?? 0) + 1,
          lastError: null,
          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      return { nextVersion, data: d };
    });

    if (outcome) {
      publishedPostIds.push(docSnap.id);
      const d = outcome.data;
      await Promise.all([
        writePostVersionSnapshot(db, docSnap.id, outcome.nextVersion, {
          changeType: 'scheduled_publish',
          changeSummary: 'Automatically published on schedule',
          actorUid: 'system',
          actorRole: 'system',
          actorDisplayName: 'CYBERELLE Scheduler',
          status: 'published',
          snapshot: {
            slug: String(d.slug ?? ''),
            contentType: (d.contentType as PostContentType) ?? 'article',
            alertSeverity: (d.alertSeverity as AlertSeverity | null) ?? null,
            titleAr: String(d.titleAr ?? ''),
            titleEn: String(d.titleEn ?? ''),
            summaryAr: String(d.summaryAr ?? ''),
            summaryEn: String(d.summaryEn ?? ''),
            blocksAr: Array.isArray(d.blocksAr) ? (d.blocksAr as ContentBlock[]) : [],
            blocksEn: Array.isArray(d.blocksEn) ? (d.blocksEn as ContentBlock[]) : [],
            coverMediaId: typeof d.coverMediaId === 'string' ? d.coverMediaId : null,
            galleryMediaIds: Array.isArray(d.galleryMediaIds)
              ? d.galleryMediaIds.map(String)
              : [],
            videoMediaId: typeof d.videoMediaId === 'string' ? d.videoMediaId : null,
            categoryId: String(d.categoryId ?? ''),
            tagIds: Array.isArray(d.tagIds) ? d.tagIds.map(String) : [],
            authorDisplayName: String(d.authorDisplayName ?? 'CYBERELLE Editorial'),
            visibility: d.visibility === 'internal' ? 'internal' : 'public',
            featured: d.featured === true,
            seo: (d.seo as PostSeo) ?? {},
          },
        }),
        writeActivityLog(db, {
          actorUid: 'system',
          actorRole: 'system',
          action: 'post.scheduled_publish',
          targetType: 'posts',
          targetId: docSnap.id,
          summary: `Scheduled publish executed for '${String(d.slug ?? docSnap.id)}'`,
          diffKeys: ['status', 'publishedAt', 'scheduledAt'],
        }),
      ]);
    }
  }

  return {
    checked: dueSnap.size,
    publishedPostIds,
    skippedDisabled: false,
  };
}
