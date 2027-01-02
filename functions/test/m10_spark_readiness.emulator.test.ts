import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { after, before, beforeEach, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { type VerifiedStaffActor } from '../src/auth/rbac';
import { MockFcmTransport } from '../src/notifications/fcmClient';
import {
  MAX_NOTIFICATION_RETRY_ATTEMPTS,
  dispatchNotificationService,
  retryNotificationDispatchService,
} from '../src/notifications/service';
import { publishTextPostsBatch } from '../src/publishing/textCli';
import {
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from '../src/services/platform';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

if (!hasEmulator) {
  describe('Phase 04 M10-A — Spark Readiness Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm10-spark-readiness');
  const db = getFirestore(app);

  const admin: VerifiedStaffActor = {
    uid: 'ad-m10',
    role: 'admin',
    displayName: 'Noura Admin',
  };
  const superAdmin: VerifiedStaffActor = {
    uid: 'sa-m10',
    role: 'super_admin',
    displayName: 'Omair Super',
  };

  async function clearFirestore() {
    const host = process.env.FIRESTORE_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: 'DELETE' },
    );
  }

  before(clearFirestore);
  beforeEach(clearFirestore);
  after(async () => {
    await clearFirestore();
    await deleteApp(app);
  });

  describe('Phase 04 M10-A — Retry Rate-Limit & Attempt Cap Enforcement', () => {
    it('consumes hourly rate-limit buckets on retry and enforces MAX_NOTIFICATION_RETRY_ATTEMPTS', async () => {
      await seedDefaultCategoriesService(db, superAdmin);
      await updatePlatformSettingsService(db, superAdmin, {
        maxNotificationsPerHour: 2,
      });
      const fcm = new MockFcmTransport();
      fcm.setTopicOutcome('announcements_ar', 'transient_failure');
      const now0 = Date.parse('2027-06-10T10:00:00.000Z');

      // Initial dispatch consumes 1 of 2 platform quota
      const failed = await dispatchNotificationService(
        db,
        fcm,
        admin,
        {
          type: 'announcement',
          audience: 'ar',
          titleAr: 'إعلان',
          titleEn: 'Announcement',
          bodyAr: 'اختبار فشل مؤقت.',
          bodyEn: 'Transient failure test.',
          targetPostId: null,
          idempotencyKey: 'm10-retry-limit-001',
        },
        now0,
      );
      assert.equal(failed.status, 'failed');

      // Retry #1 consumes 2 of 2 platform quota
      const r1 = await retryNotificationDispatchService(
        db,
        fcm,
        admin,
        { notificationId: failed.notificationId },
        now0 + 5_000,
      );
      assert.equal(r1.status, 'failed');

      // Retry #2 within same hour MUST hit platform rate limit (resource-exhausted)
      await assert.rejects(
        () =>
          retryNotificationDispatchService(
            db,
            fcm,
            admin,
            { notificationId: failed.notificationId },
            now0 + 10_000,
          ),
        /Hourly platform notification limit/i,
      );

      // Force attemptCount to MAX_NOTIFICATION_RETRY_ATTEMPTS -> blocked even after window rollover
      await db.collection('notifications').doc(failed.notificationId).update({
        attemptCount: MAX_NOTIFICATION_RETRY_ATTEMPTS,
        updatedAt: FieldValue.serverTimestamp(),
      });
      await assert.rejects(
        () =>
          retryNotificationDispatchService(
            db,
            fcm,
            admin,
            { notificationId: failed.notificationId },
            now0 + 2 * 60 * 60_000,
          ),
        /Maximum retry attempts reached/i,
      );
    });
  });

  describe('Phase 04 M10-A — Trusted Text-Only Awareness Batch Publisher', () => {
    it('supports zero-write dry-run, publishes all 12 sanitized posts to /public_posts, and deduplicates repeat runs', async () => {
      const fixturePath = path.resolve(
        process.cwd(),
        'fixtures/awareness-posts-12.json',
      );
      const raw = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
      const nowMs = Date.parse('2027-06-15T12:00:00.000Z');

      // 1. Dry-run performs ZERO Firestore writes
      const dry = await publishTextPostsBatch(db, raw, {
        dryRun: true,
        actorUid: 'owner-cli',
        actorDisplayName: 'م. عمير العطاب',
        nowMs,
      });
      assert.equal(dry.dryRun, true);
      assert.equal(dry.wouldCreate.length, 12);
      assert.equal((await db.collection('posts').get()).size, 0);
      assert.equal((await db.collection('public_posts').get()).size, 0);

      // 2. Live Emulator publish writes all 12 to /posts + sanitized /public_posts
      const applied = await publishTextPostsBatch(db, raw, {
        dryRun: false,
        actorUid: 'owner-cli',
        actorDisplayName: 'م. عمير العطاب',
        nowMs,
      });
      assert.equal(applied.createdPostIds.length, 12);
      assert.equal(applied.skippedDuplicateSlugs.length, 0);
      assert.equal(applied.categoriesSeeded, 10);
      assert.equal(applied.tagsSeeded, 14);

      const pubDocs = await db.collection('public_posts').get();
      assert.equal(pubDocs.size, 12);
      for (const doc of pubDocs.docs) {
        const d = doc.data();
        assert.equal(d.status, 'published');
        assert.equal(d.visibility, 'public');
        assert.equal(d.coverUrls, null);
        assert.ok(d.publishedAt instanceof Timestamp);
        assert.ok(d.publishedAt.toMillis() <= nowMs);
        for (const forbidden of [
          'authorUid',
          'updatedByUid',
          'lastReviewNote',
          'notificationSentAt',
          'scheduledAt',
          'currentVersion',
        ]) {
          assert.equal(forbidden in d, false, `Leaked ${forbidden} in ${doc.id}`);
        }
      }

      // 3. Re-run skips all 12 duplicates idempotently
      const repeat = await publishTextPostsBatch(db, raw, {
        dryRun: false,
        actorUid: 'owner-cli',
        actorDisplayName: 'م. عمير العطاب',
        nowMs: nowMs + 1000,
      });
      assert.equal(repeat.createdPostIds.length, 0);
      assert.equal(repeat.skippedDuplicateSlugs.length, 12);
      assert.equal((await db.collection('public_posts').get()).size, 12);
    });
  });
}
