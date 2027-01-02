import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { Timestamp, getFirestore } from 'firebase-admin/firestore';
import { listActivityLogsService } from '../src/audit/query';
import { type VerifiedStaffActor } from '../src/auth/rbac';
import { MockCloudinaryClient, type CloudinaryRuntimeConfig } from '../src/cloudinary/client';
import {
  createMediaUploadTicketService,
  deleteMediaAssetService,
  finalizeMediaUploadService,
} from '../src/cloudinary/service';
import { signCloudinaryParams } from '../src/cloudinary/signing';
import { MockFcmTransport } from '../src/notifications/fcmClient';
import {
  dispatchNotificationService,
  retryNotificationDispatchService,
} from '../src/notifications/service';
import {
  createPostService,
  deletePostService,
  transitionPostStatusService,
  updatePostService,
} from '../src/publishing/posts';
import { runScheduledPublishingService } from '../src/publishing/scheduler';
import {
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from '../src/services/platform';
import { SlidingWindowRateLimiter } from '../src/services/rateLimit';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

const mockCloudCfg: CloudinaryRuntimeConfig = {
  cloudName: 'un4xuu8y',
  uploadPreset: 'cyberelle_media',
  apiKey: 'mock-key',
  apiSecret: 'mock-secret-m9-only',
};

if (!hasEmulator) {
  describe('Phase 04 M9 — Security & Integration Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm9-security-integration');
  const db = getFirestore(app);
  const limiter = new SlidingWindowRateLimiter();

  const editor: VerifiedStaffActor = {
    uid: 'ed-m9',
    role: 'editor',
    displayName: 'Sara Editor',
  };
  const admins: VerifiedStaffActor[] = [
    { uid: 'ad-m9-1', role: 'admin', displayName: 'Admin One' },
    { uid: 'ad-m9-2', role: 'admin', displayName: 'Admin Two' },
    { uid: 'ad-m9-3', role: 'admin', displayName: 'Admin Three' },
    { uid: 'ad-m9-4', role: 'admin', displayName: 'Admin Four' },
  ];
  const superAdmin: VerifiedStaffActor = {
    uid: 'sa-m9',
    role: 'super_admin',
    displayName: 'Omair Super',
  };

  async function clearFirestore() {
    const host = process.env.FIRESTORE_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: 'DELETE' },
    );
    limiter.reset();
  }

  before(clearFirestore);
  beforeEach(clearFirestore);
  after(async () => {
    await clearFirestore();
    await deleteApp(app);
  });

  describe('Phase 04 M9 — Finding A (Atomic Dual-Scope Rate Limits & Retry Claim)', () => {
    it('prevents concurrent multi-admin race past platform hourly cap', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      await updatePlatformSettingsService(db, superAdmin, {
        maxNotificationsPerHour: 2,
      });
      const fcm = new MockFcmTransport();
      const now0 = Date.parse('2027-05-01T10:00:00.000Z');

      const outcomes = await Promise.allSettled(
        admins.map((adm, idx) =>
          dispatchNotificationService(
            db,
            fcm,
            adm,
            {
              type: 'announcement',
              audience: 'ar',
              titleAr: `إعلان ${idx + 1}`,
              titleEn: `Announcement ${idx + 1}`,
              bodyAr: 'محتوى آمن للاختبار المتزامن.',
              bodyEn: 'Safe content for concurrency test.',
              targetPostId: null,
              idempotencyKey: `race-platform-${idx}-key`,
            },
            now0,
          ),
        ),
      );

      const fulfilled = outcomes.filter((o) => o.status === 'fulfilled');
      const rejected = outcomes.filter((o) => o.status === 'rejected');
      assert.equal(fulfilled.length, 2);
      assert.equal(rejected.length, 2);
      for (const r of rejected) {
        assert.match(String(r.reason), /Hourly platform notification limit/i);
      }
      assert.equal(fcm.sent.length, 2);

      // Idempotent replay of an ACTUALLY fulfilled request does NOT consume quota
      const winnerIdx = outcomes.findIndex((o) => o.status === 'fulfilled');
      assert.ok(winnerIdx >= 0);
      const replay = await dispatchNotificationService(
        db,
        fcm,
        admins[winnerIdx],
        {
          type: 'announcement',
          audience: 'ar',
          titleAr: 'إعلان معاد',
          titleEn: 'Replayed',
          bodyAr: 'إعادة آمنة.',
          bodyEn: 'Safe replay.',
          targetPostId: null,
          idempotencyKey: `race-platform-${winnerIdx}-key`,
        },
        now0 + 1000,
      );
      assert.equal(replay.duplicate, true);
      assert.equal(fcm.sent.length, 2);
    });

    it('enforces per-admin 5/hr cap even when platform cap is raised to 20, with rolling 60m window', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      await updatePlatformSettingsService(db, superAdmin, {
        maxNotificationsPerHour: 20,
      });
      const fcm = new MockFcmTransport();
      const base = Date.parse('2027-05-01T10:59:00.000Z');

      for (let i = 0; i < 5; i++) {
        await dispatchNotificationService(
          db,
          fcm,
          admins[0],
          {
            type: 'announcement',
            audience: 'en',
            titleAr: 'عنوان',
            titleEn: `Admin1 Msg ${i + 1}`,
            bodyAr: 'نص آمن.',
            bodyEn: 'Safe rolling window test.',
            targetPostId: null,
            idempotencyKey: `per-admin-a-${i}-0001`,
          },
          base + i * 1000,
        );
      }

      // 6th call from Admin 1 at 11:01 (still inside rolling 60m window!) MUST fail
      await assert.rejects(
        () =>
          dispatchNotificationService(
            db,
            fcm,
            admins[0],
            {
              type: 'announcement',
              audience: 'en',
              titleAr: 'عنوان',
              titleEn: 'Admin1 Blocked',
              bodyAr: 'نص آمن.',
              bodyEn: 'Should be blocked.',
              targetPostId: null,
              idempotencyKey: 'per-admin-a-blocked-6',
            },
            base + 2 * 60_000,
          ),
        /per-administrator notification limit/i,
      );

      // Admin 2 still succeeds on the 6th platform-wide dispatch
      const admin2Ok = await dispatchNotificationService(
        db,
        fcm,
        admins[1],
        {
          type: 'announcement',
          audience: 'en',
          titleAr: 'عنوان',
          titleEn: 'Admin2 Allowed',
          bodyAr: 'نص آمن.',
          bodyEn: 'Platform cap allows another admin.',
          targetPostId: null,
          idempotencyKey: 'per-admin-b-allowed-1',
        },
        base + 2 * 60_000,
      );
      assert.equal(admin2Ok.status, 'accepted');

      // After rolling 60m window expires (+61m), Admin 1 can dispatch again
      const afterWindow = await dispatchNotificationService(
        db,
        fcm,
        admins[0],
        {
          type: 'announcement',
          audience: 'en',
          titleAr: 'عنوان',
          titleEn: 'Admin1 After Window',
          bodyAr: 'نص آمن.',
          bodyEn: 'Window rolled over.',
          targetPostId: null,
          idempotencyKey: 'per-admin-a-after-win',
        },
        base + 61 * 60_000,
      );
      assert.equal(afterWindow.status, 'accepted');
    });

    it('claims notification retries atomically so concurrent retries do not double-send', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      const fcm = new MockFcmTransport();
      fcm.setTopicOutcome('announcements_en', 'transient_failure');

      const partial = await dispatchNotificationService(db, fcm, admins[0], {
        type: 'announcement',
        audience: 'both',
        titleAr: 'إعلان تجريبي',
        titleEn: 'Retry Test',
        bodyAr: 'تجربة إعادة الإرسال.',
        bodyEn: 'Retry concurrency check.',
        targetPostId: null,
        idempotencyKey: 'retry-race-key-001',
      });
      assert.equal(partial.status, 'partial_failure');
      assert.equal(fcm.sent.length, 2);

      // Verify unified publishing_jobs schema
      const jobSnap = await db
        .collection('publishing_jobs')
        .doc(`notification_dispatch_${partial.notificationId}`)
        .get();
      assert.equal(jobSnap.exists, true);
      assert.equal(jobSnap.data()?.jobType, 'notification_dispatch');
      assert.equal(jobSnap.data()?.targetId, partial.notificationId);
      assert.equal(jobSnap.data()?.maxAttempts, 5);

      fcm.clearOverrides();
      const [r1, r2] = await Promise.allSettled([
        retryNotificationDispatchService(db, fcm, admins[0], {
          notificationId: partial.notificationId,
        }),
        retryNotificationDispatchService(db, fcm, admins[1], {
          notificationId: partial.notificationId,
        }),
      ]);
      const ok = [r1, r2].filter((r) => r.status === 'fulfilled').length;
      const fail = [r1, r2].filter((r) => r.status === 'rejected').length;
      assert.equal(ok, 1);
      assert.equal(fail, 1);
      assert.equal(fcm.sent.length, 3);
      assert.equal(fcm.sent[2].topic, 'announcements_en');
    });
  });

  describe('Phase 04 M9 — Finding B (/public_posts Projection & Scheduled Visibility)', () => {
    it('enforces exact schedule boundaries, timezone normalization, delayed runs, and cleanup', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      const created = await createPostService(
        db,
        editor,
        {
          slug: 'scheduled-boundary-guide',
          titleAr: 'دليل مجدول',
          titleEn: 'Scheduled Guide',
          summaryAr: 'ملخص.',
          summaryEn: 'Summary.',
          categoryId: 'digital-safety',
        },
        limiter,
      );

      // Draft MUST NOT exist in /public_posts
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );

      // Schedule with +03:00 timezone offset (2027-06-01T15:00:00+03:00 == 12:00:00Z)
      const targetUtcMs = Date.parse('2027-06-01T12:00:00.000Z');
      const scheduleNowMs = targetUtcMs - 60 * 60_000;
      await transitionPostStatusService(
        db,
        admins[0],
        {
          postId: created.postId,
          targetStatus: 'scheduled',
          scheduledAtIso: '2027-06-01T15:00:00+03:00',
          reviewNote: 'CONFIDENTIAL_REVIEW_NOTE',
        },
        scheduleNowMs,
      );
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );

      // 1ms before publication time -> NOT published
      const beforeRes = await runScheduledPublishingService(db, targetUtcMs - 1);
      assert.equal(beforeRes.publishedPostIds.length, 0);
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );

      // Notification linking to scheduled post MUST fail
      const fcm = new MockFcmTransport();
      await assert.rejects(
        () =>
          dispatchNotificationService(
            db,
            fcm,
            admins[0],
            {
              type: 'new_post',
              audience: 'both',
              titleAr: 'مقال جديد',
              titleEn: 'New Post',
              bodyAr: 'لا يجب أن يرسل.',
              bodyEn: 'Must not send.',
              targetPostId: created.postId,
              idempotencyKey: 'sched-block-key-01',
            },
            targetUtcMs - 1,
          ),
        /publicly published/i,
      );

      // Delayed scheduler execution (+4 min after scheduledAt) -> published cleanly
      const runNowMs = targetUtcMs + 4 * 60_000;
      const pubRes = await runScheduledPublishingService(db, runNowMs);
      assert.deepEqual(pubRes.publishedPostIds, [created.postId]);

      const projSnap = await db.collection('public_posts').doc(created.postId).get();
      assert.equal(projSnap.exists, true);
      const proj = projSnap.data() ?? {};
      assert.equal(proj.status, 'published');
      assert.equal(proj.visibility, 'public');
      assert.ok(proj.publishedAt instanceof Timestamp);
      assert.ok(proj.publishedAt.toMillis() <= runNowMs);
      // Zero confidential editorial metadata in /public_posts
      for (const secretField of [
        'authorUid',
        'updatedByUid',
        'lastReviewNote',
        'notificationSentAt',
        'scheduledAt',
        'currentVersion',
      ]) {
        assert.equal(secretField in proj, false, `Leaked ${secretField}`);
      }

      // Second scheduler run is idempotent
      const secondRun = await runScheduledPublishingService(db, runNowMs + 1000);
      assert.equal(secondRun.publishedPostIds.length, 0);

      // Switching visibility to internal immediately removes /public_posts
      await updatePostService(
        db,
        admins[0],
        {
          postId: created.postId,
          slug: 'scheduled-boundary-guide',
          titleAr: 'دليل مجدول',
          titleEn: 'Scheduled Guide',
          summaryAr: 'ملخص.',
          summaryEn: 'Summary.',
          categoryId: 'digital-safety',
          visibility: 'internal',
        },
        limiter,
        runNowMs + 2000,
      );
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );

      // Switching back to public restores /public_posts
      await updatePostService(
        db,
        admins[0],
        {
          postId: created.postId,
          slug: 'scheduled-boundary-guide',
          titleAr: 'دليل مجدول',
          titleEn: 'Scheduled Guide',
          summaryAr: 'ملخص.',
          summaryEn: 'Summary.',
          categoryId: 'digital-safety',
          visibility: 'public',
        },
        limiter,
        runNowMs + 3000,
      );
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        true,
      );

      // Archiving and permanently deleting immediately remove /public_posts
      await transitionPostStatusService(
        db,
        admins[0],
        { postId: created.postId, targetStatus: 'archived' },
        runNowMs + 4000,
      );
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );

      await deletePostService(db, admins[0], { postId: created.postId });
      assert.equal(
        (await db.collection('public_posts').doc(created.postId).get()).exists,
        false,
      );
    });
  });

  describe('Phase 04 M9 — Full End-to-End Integration Lifecycle', () => {
    it('flows Admin -> Upload -> Publish -> Public Projection -> Notify -> Safe Media Cleanup -> Audit', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      const cloud = new MockCloudinaryClient();
      const fcm = new MockFcmTransport();

      // 1. Ticket + Cloudinary verify + finalize
      const ticket = await createMediaUploadTicketService(
        db,
        editor,
        {
          resourceType: 'image',
          mimeType: 'image/webp',
          declaredBytes: 120_000,
          fileName: 'hero.webp',
          visibility: 'public',
          altAr: 'صورة غلاف',
          altEn: 'Hero cover',
        },
        mockCloudCfg,
        limiter,
      );
      const pubId = ticket.signedParams.public_id;
      cloud.seedResource({
        publicId: pubId,
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'webp',
        bytes: 120_000,
        width: 1200,
        height: 675,
        durationSec: null,
        secureUrl: `https://res.cloudinary.com/un4xuu8y/image/upload/v1/${pubId}.webp`,
        version: 1,
      });
      const sig = signCloudinaryParams(
        { public_id: pubId, version: 1 },
        mockCloudCfg.apiSecret,
      );
      const media = await finalizeMediaUploadService(
        db,
        cloud,
        editor,
        { ticketId: ticket.ticketId, publicId: pubId, version: 1, signature: sig },
        mockCloudCfg,
      );

      // 2. Create -> Review -> Publish post referencing media
      const post = await createPostService(
        db,
        editor,
        {
          slug: 'e2e-integration-guide',
          titleAr: 'دليل متكامل',
          titleEn: 'Full E2E Guide',
          summaryAr: 'ملخص متكامل.',
          summaryEn: 'Full E2E summary.',
          categoryId: 'digital-safety',
          coverMediaId: media.mediaId,
          blocksEn: [{ type: 'paragraph', text: 'Stay safe online with 2FA.' }],
        },
        limiter,
      );
      await transitionPostStatusService(db, editor, {
        postId: post.postId,
        targetStatus: 'in_review',
      });
      await transitionPostStatusService(db, admins[0], {
        postId: post.postId,
        targetStatus: 'published',
      });

      // 3. Verify /public_posts matches Flutter PublishedPost contract
      const pubDoc = (await db.collection('public_posts').doc(post.postId).get()).data() ?? {};
      assert.equal(pubDoc.status, 'published');
      assert.equal(pubDoc.visibility, 'public');
      assert.ok(pubDoc.coverUrls?.card800?.startsWith('https://res.cloudinary.com/un4xuu8y/'));
      assert.ok(pubDoc.publishedAt instanceof Timestamp);

      // 4. Notify -> /public_notifications written without PII
      const notif = await dispatchNotificationService(db, fcm, admins[0], {
        type: 'new_post',
        audience: 'both',
        titleAr: 'دليل جديد',
        titleEn: 'New Guide',
        bodyAr: 'اقرئي الدليل الجديد الآن.',
        bodyEn: 'Read the new guide now.',
        targetPostId: post.postId,
        idempotencyKey: 'e2e-notify-key-001',
      });
      assert.equal(notif.status, 'accepted');
      const inboxDoc = (
        await db.collection('public_notifications').doc(notif.notificationId).get()
      ).data();
      assert.equal(inboxDoc?.route, `cyberelle://posts/${post.postId}`);

      // 5. Media deletion BLOCKED while referenced
      await assert.rejects(
        () => deleteMediaAssetService(db, cloud, admins[0], { mediaId: media.mediaId }),
        /referenced/i,
      );

      // 6. Archive & delete post -> /public_posts gone -> media deletion succeeds
      await transitionPostStatusService(db, admins[0], {
        postId: post.postId,
        targetStatus: 'archived',
      });
      await deletePostService(db, admins[0], { postId: post.postId });
      assert.equal(
        (await db.collection('public_posts').doc(post.postId).get()).exists,
        false,
      );
      const delRes = await deleteMediaAssetService(db, cloud, admins[0], {
        mediaId: media.mediaId,
      });
      assert.equal(delRes.status, 'deleted');

      // 7. Audit logs capture lifecycle cleanly
      const logs = await listActivityLogsService(db, admins[0], { limit: 25 });
      const actions = new Set(logs.logs.map((l) => l.action));
      assert.ok(actions.has('media.upload'));
      assert.ok(actions.has('post.create'));
      assert.ok(actions.has('post.transition'));
      assert.ok(actions.has('notifications.dispatch'));
      assert.ok(actions.has('post.delete'));
      assert.ok(actions.has('media.delete'));
    });
  });
}