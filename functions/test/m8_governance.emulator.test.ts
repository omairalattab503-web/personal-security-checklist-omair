import assert from 'node:assert/strict';
import { after, before, beforeEach, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { listActivityLogsService } from '../src/audit/query';
import {
  listStaffDirectoryService,
  revokeAdminRoleService,
  type VerifiedStaffActor,
} from '../src/auth/rbac';
import { MockFcmTransport } from '../src/notifications/fcmClient';
import {
  dispatchNotificationService,
  listNotificationsService,
  retryNotificationDispatchService,
  saveNotificationDraftService,
} from '../src/notifications/service';
import {
  createPostService,
  getPostDetailService,
  transitionPostStatusService,
} from '../src/publishing/posts';
import {
  getPlatformSettingsService,
  seedDefaultCategoriesService,
  updatePlatformSettingsService,
} from '../src/services/platform';
import { SlidingWindowRateLimiter } from '../src/services/rateLimit';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

function makeFakeAuth() {
  return {
    getUser: async (uid: string) => ({
      uid,
      email: `${uid}@cyberelle.local`,
      emailVerified: true,
      customClaims: {},
    }),
    setCustomUserClaims: async () => undefined,
    revokeRefreshTokens: async () => undefined,
  } as unknown as Parameters<typeof revokeAdminRoleService>[0];
}

if (!hasEmulator) {
  describe('Phase 04 M8 — Governance Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm8-governance-emulator');
  const db = getFirestore(app);
  const limiter = new SlidingWindowRateLimiter();

  const editor: VerifiedStaffActor = {
    uid: 'ed-m8',
    role: 'editor',
    displayName: 'Sara Editor',
  };
  const admin: VerifiedStaffActor = {
    uid: 'ad-m8',
    role: 'admin',
    displayName: 'Noura Admin',
  };
  const superAdmin1: VerifiedStaffActor = {
    uid: 'sa-m8-1',
    role: 'super_admin',
    displayName: 'Omair Super 1',
  };
  const superAdmin2: VerifiedStaffActor = {
    uid: 'sa-m8-2',
    role: 'super_admin',
    displayName: 'Backup Super 2',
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

  describe('Phase 04 M8 — Notifications, Public Projection, Staff Guards, Audit & Settings', () => {
    it('isolates editorial metadata out of public /posts/{postId}', async () => {
      await seedDefaultCategoriesService(db, admin);
      const created = await createPostService(
        db,
        editor,
        {
          slug: 'safe-public-projection',
          titleAr: 'دليل الخصوصية',
          titleEn: 'Privacy Guide',
          summaryAr: 'ملخص آمن',
          summaryEn: 'Safe summary',
          categoryId: 'privacy-protection',
        },
        limiter,
      );
      await transitionPostStatusService(db, editor, {
        postId: created.postId,
        targetStatus: 'in_review',
      });
      await transitionPostStatusService(db, admin, {
        postId: created.postId,
        targetStatus: 'published',
        reviewNote: 'INTERNAL_SECRET_REVIEW_NOTE',
      });

      const publicDoc = (await db.collection('posts').doc(created.postId).get()).data() ?? {};
      assert.equal('authorUid' in publicDoc, false);
      assert.equal('updatedByUid' in publicDoc, false);
      assert.equal('lastReviewNote' in publicDoc, false);
      assert.equal('notificationSentAt' in publicDoc, false);
      assert.ok(publicDoc.publishedAt instanceof Timestamp);

      const metaDoc =
        (
          await db
            .collection('posts')
            .doc(created.postId)
            .collection('editorial')
            .doc('meta')
            .get()
        ).data() ?? {};
      assert.equal(metaDoc.authorUid, editor.uid);
      assert.equal(metaDoc.updatedByUid, admin.uid);
      assert.equal(metaDoc.lastReviewNote, 'INTERNAL_SECRET_REVIEW_NOTE');

      const detail = await getPostDetailService(db, admin, { postId: created.postId });
      assert.equal(detail.post.lastReviewNote, 'INTERNAL_SECRET_REVIEW_NOTE');
    });

    it('handles notification RBAC, unpublished post blocking, idempotency, partial failure retry & rate limits', async () => {
      await seedDefaultCategoriesService(db, admin);
      const fcm = new MockFcmTransport();

      // Draft post (not published) -> notification MUST fail
      const draftPost = await createPostService(
        db,
        editor,
        {
          slug: 'unpublished-draft',
          titleEn: 'Draft Only',
          summaryEn: 'Draft summary',
          categoryId: 'security-alerts',
        },
        limiter,
      );
      // Published public post
      const pubPost = await createPostService(
        db,
        admin,
        {
          slug: 'published-alert',
          contentType: 'security_alert',
          alertSeverity: 'critical',
          titleAr: 'تحذير أمني عاجل',
          titleEn: 'Urgent Security Alert',
          summaryAr: 'لا تشاركي رمز التحقق مع أي شخص.',
          summaryEn: 'Never share your verification code with anyone.',
          categoryId: 'security-alerts',
        },
        limiter,
      );
      await transitionPostStatusService(db, admin, {
        postId: pubPost.postId,
        targetStatus: 'published',
      });

      // Editor denied from listing/saving/dispatching notifications
      await assert.rejects(() => listNotificationsService(db, editor, {}), /Only admin/);
      await assert.rejects(
        () =>
          saveNotificationDraftService(db, editor, {
            type: 'security_alert',
            audience: 'both',
            titleAr: 'عنوان',
            titleEn: 'Title',
            bodyAr: 'نص',
            bodyEn: 'Body',
            targetPostId: pubPost.postId,
          }),
        /Only admin/,
      );

      // Admin blocked from linking draft post
      await assert.rejects(
        () =>
          dispatchNotificationService(db, fcm, admin, {
            type: 'security_alert',
            audience: 'both',
            titleAr: 'تنبيه',
            titleEn: 'Alert',
            bodyAr: 'تحذير جديد',
            bodyEn: 'New alert',
            targetPostId: draftPost.postId,
            idempotencyKey: 'draft-block-001',
          }),
        /publicly published/i,
      );

      // Partial failure: AR accepted, EN transient failure -> retry sends ONLY EN
      fcm.setTopicOutcome('security_alerts_en', 'transient_failure');
      const now0 = Date.parse('2027-03-01T10:00:00.000Z');
      const partial = await dispatchNotificationService(
        db,
        fcm,
        admin,
        {
          type: 'security_alert',
          audience: 'both',
          titleAr: 'تنبيه أمني',
          titleEn: 'Security Alert',
          bodyAr: 'حدّث تطبيقك فورًا.',
          bodyEn: 'Update your app now.',
          targetPostId: pubPost.postId,
          idempotencyKey: 'idem-partial-001',
        },
        now0,
      );
      assert.equal(partial.status, 'partial_failure');
      assert.equal(partial.acceptedCount, 1);
      assert.equal(partial.failedCount, 1);
      assert.equal(fcm.sent.length, 2);

      // Duplicate idempotency key does NOT resend
      const dup = await dispatchNotificationService(
        db,
        fcm,
        admin,
        {
          type: 'security_alert',
          audience: 'both',
          titleAr: 'تنبيه أمني',
          titleEn: 'Security Alert',
          bodyAr: 'حدّث تطبيقك فورًا.',
          bodyEn: 'Update your app now.',
          targetPostId: pubPost.postId,
          idempotencyKey: 'idem-partial-001',
        },
        now0 + 1000,
      );
      assert.equal(dup.duplicate, true);
      assert.equal(fcm.sent.length, 2);

      // Public inbox written without PII; notificationSentAt written in editorial/meta ONLY
      const pubInbox = (
        await db.collection('public_notifications').doc(partial.notificationId).get()
      ).data();
      assert.equal(pubInbox?.published, true);
      assert.equal('createdByUid' in (pubInbox ?? {}), false);
      const postMeta = (
        await db
          .collection('posts')
          .doc(pubPost.postId)
          .collection('editorial')
          .doc('meta')
          .get()
      ).data();
      assert.ok(postMeta?.notificationSentAt instanceof Timestamp);
      const pubPostAfter = (await db.collection('posts').doc(pubPost.postId).get()).data();
      assert.equal('notificationSentAt' in (pubPostAfter ?? {}), false);

      // Retry clears EN failure without re-sending AR
      fcm.clearOverrides();
      const retried = await retryNotificationDispatchService(
        db,
        fcm,
        admin,
        { notificationId: partial.notificationId },
        now0 + 5000,
      );
      assert.equal(retried.status, 'accepted');
      assert.equal(fcm.sent.length, 3);
      assert.equal(fcm.sent[2].topic, 'security_alerts_en');

      // Hourly rate limit enforced via platform settings
      await updatePlatformSettingsService(db, superAdmin1, {
        maxNotificationsPerHour: 1,
      });
      await assert.rejects(
        () =>
          dispatchNotificationService(
            db,
            fcm,
            admin,
            {
              type: 'announcement',
              audience: 'ar',
              titleAr: 'إعلان جديد',
              titleEn: 'New Announcement',
              bodyAr: 'محتوى إضافي',
              bodyEn: 'Extra message',
              targetPostId: null,
              idempotencyKey: 'idem-rate-limit-002',
            },
            now0 + 10_000,
          ),
        /Hourly (platform )?notification limit/i,
      );

      // Pause notifications kill-switch blocks sends
      await updatePlatformSettingsService(db, superAdmin1, {
        notificationsEnabled: false,
        schedulingEnabled: false,
      });
      await assert.rejects(
        () =>
          dispatchNotificationService(
            db,
            fcm,
            admin,
            {
              type: 'announcement',
              audience: 'ar',
              titleAr: 'إعلان',
              titleEn: 'Announcement',
              bodyAr: 'نص',
              bodyEn: 'Body',
              targetPostId: null,
              idempotencyKey: 'idem-kill-003',
            },
            now0 + 10_000,
          ),
        /currently paused/i,
      );

      // Disabled scheduling kill-switch blocks scheduling transition
      await assert.rejects(
        () =>
          transitionPostStatusService(db, admin, {
            postId: draftPost.postId,
            targetStatus: 'scheduled',
            scheduledAtIso: '2027-04-01T12:00:00.000Z',
          }),
        /scheduling is currently disabled/i,
      );
    });

    it('blocks self-revocation and concurrent last-2 super_admin revocation', async () => {
      const fakeAuth = makeFakeAuth();
      await db.collection('admin_roles').doc(superAdmin1.uid).set({
        schemaVersion: 1,
        uid: superAdmin1.uid,
        role: 'super_admin',
        active: true,
        displayName: superAdmin1.displayName,
        assignedByUid: 'bootstrap',
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
        revokedAt: null,
      });
      await db.collection('admin_roles').doc(superAdmin2.uid).set({
        schemaVersion: 1,
        uid: superAdmin2.uid,
        role: 'super_admin',
        active: true,
        displayName: superAdmin2.displayName,
        assignedByUid: superAdmin1.uid,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
        revokedAt: null,
      });

      // Self-revocation strictly denied
      await assert.rejects(
        () =>
          revokeAdminRoleService(fakeAuth, db, superAdmin1, {
            targetUid: superAdmin1.uid,
          }),
        /own access/i,
      );

      // Concurrent mutual revocation: exactly one succeeds, one fails (last super_admin preserved!)
      const outcomes = await Promise.allSettled([
        revokeAdminRoleService(fakeAuth, db, superAdmin1, {
          targetUid: superAdmin2.uid,
        }),
        revokeAdminRoleService(fakeAuth, db, superAdmin2, {
          targetUid: superAdmin1.uid,
        }),
      ]);
      const fulfilled = outcomes.filter((o) => o.status === 'fulfilled').length;
      const rejected = outcomes.filter((o) => o.status === 'rejected').length;
      assert.equal(fulfilled, 1);
      assert.equal(rejected, 1);

      const activeSupers = await db
        .collection('admin_roles')
        .where('role', '==', 'super_admin')
        .where('active', '==', true)
        .get();
      assert.equal(activeSupers.size, 1);

      // Staff directory strictly super_admin only
      await assert.rejects(
        () => listStaffDirectoryService(db, admin, {}),
        /Only super_admin/,
      );
      const dir = await listStaffDirectoryService(db, superAdmin1, {});
      assert.equal(dir.summary.superAdmins, 1);
      assert.equal(dir.summary.revoked, 1);
    });

    it('enforces scoped audit log reads and platform settings RBAC', async () => {
      await db.collection('admin_activity_logs').doc('l1').set({
        actorUid: editor.uid,
        actorRole: 'editor',
        action: 'post.create',
        targetType: 'posts',
        targetId: 'p1',
        summary: 'Created draft',
        diffKeys: [],
        createdAt: Timestamp.fromMillis(1700000001000),
      });
      await db.collection('admin_activity_logs').doc('l2').set({
        actorUid: admin.uid,
        actorRole: 'admin',
        action: 'role.revoke',
        targetType: 'admin_roles',
        targetId: 'u2',
        summary: 'Revoked role',
        diffKeys: [],
        createdAt: Timestamp.fromMillis(1700000002000),
      });

      // Editor sees ONLY own logs and cannot query another actorUid
      const edLogs = await listActivityLogsService(db, editor, {});
      assert.equal(edLogs.logs.length, 1);
      assert.equal(edLogs.logs[0].actorUid, editor.uid);
      await assert.rejects(
        () => listActivityLogsService(db, editor, { actorUid: admin.uid }),
        /own activity logs/i,
      );

      // Admin sees all logs and can filter by category
      const adLogs = await listActivityLogsService(db, admin, { category: 'roles' });
      assert.equal(adLogs.logs.length, 1);
      assert.equal(adLogs.logs[0].severity, 'critical');

      // Settings: editor denied, admin read-only, super_admin writable
      await assert.rejects(() => getPlatformSettingsService(db, editor), /Only admin/);
      const adSettings = await getPlatformSettingsService(db, admin);
      assert.equal(adSettings.environment.canEdit, false);
      assert.equal(JSON.stringify(adSettings).toLowerCase().includes('secret'), false);
      await assert.rejects(
        () => updatePlatformSettingsService(db, admin, { notificationsEnabled: false }),
        /Only super_admin/,
      );
      const saSettings = await getPlatformSettingsService(db, superAdmin1);
      assert.equal(saSettings.environment.canEdit, true);
    });
  });
}
