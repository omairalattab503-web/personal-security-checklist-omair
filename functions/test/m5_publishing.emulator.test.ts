import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import type { VerifiedStaffActor } from '../src/auth/rbac';
import { MockCloudinaryClient } from '../src/cloudinary/client';
import { deleteMediaAssetService } from '../src/cloudinary/service';
import {
  createPostService,
  deletePostService,
  getPostDetailService,
  listPostsService,
  listPostVersionsService,
  restorePostVersionService,
  transitionPostStatusService,
  updatePostService,
} from '../src/publishing/posts';
import { runScheduledPublishingService } from '../src/publishing/scheduler';
import {
  deleteTagService,
  listCategoriesService,
  toggleCategoryActiveService,
  upsertCategoryService,
  upsertTagService,
} from '../src/publishing/taxonomy';
import { seedDefaultCategoriesService } from '../src/services/platform';
import { SlidingWindowRateLimiter } from '../src/services/rateLimit';
import { CLOUDINARY_BASE_DELIVERY_PREFIX } from '../src/types/models';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

if (!hasEmulator) {
  describe('Phase 04 M5 — Publishing Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm5-emulator-test');
  const db = getFirestore(app);
  const limiter = new SlidingWindowRateLimiter();
  const mockCloudinary = new MockCloudinaryClient();

  const editor: VerifiedStaffActor = {
    uid: 'ed-m5',
    role: 'editor',
    displayName: 'Sara Editor',
  };
  const admin: VerifiedStaffActor = {
    uid: 'ad-m5',
    role: 'admin',
    displayName: 'Noura Admin',
  };

  async function clearFirestore() {
    const host = process.env.FIRESTORE_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: 'DELETE' },
    );
  }

  describe('Phase 04 M5 — Publishing, Versions, Scheduler & Media Refs (Emulator)', () => {
    before(async () => {
      await clearFirestore();
      await seedDefaultCategoriesService(db, admin);
    });

  after(async () => {
    await clearFirestore();
    await deleteApp(app);
  });

  it('manages bilingual categories and tags with slug uniqueness and in-use delete protection', async () => {
    const cats = await listCategoriesService(db);
    assert.equal(cats.categories.length, 10);

    // Editor cannot upsert category
    await assert.rejects(
      () =>
        upsertCategoryService(db, editor, {
          slug: 'youth-guides',
          nameAr: 'أدلة الشباب',
          nameEn: 'Youth Guides',
          iconKey: 'shield',
          accentColorKey: 'info',
        }),
      /Only admin/,
    );

    const createdCat = await upsertCategoryService(db, admin, {
      slug: 'youth-guides',
      nameAr: 'أدلة الشباب',
      nameEn: 'Youth Guides',
      iconKey: 'shield',
      accentColorKey: 'info',
      sortOrder: 11,
    });
    assert.equal(createdCat.created, true);

    // Duplicate slug rejected
    await assert.rejects(
      () =>
        upsertCategoryService(db, admin, {
          categoryId: 'other-id',
          slug: 'youth-guides',
          nameAr: 'مكرر',
          nameEn: 'Duplicate',
          iconKey: 'shield',
          accentColorKey: 'info',
        }),
      /already in use/,
    );

    await toggleCategoryActiveService(db, admin, {
      categoryId: createdCat.categoryId,
      active: false,
    });
    const toggledSnap = await db.collection('categories').doc(createdCat.categoryId).get();
    assert.equal(toggledSnap.data()?.active, false);

    // Tags: editor can create; admin deletes unused
    const tag1 = await upsertTagService(db, editor, {
      slug: 'two-factor',
      nameAr: 'المصادقة الثنائية',
      nameEn: 'Two-Factor Auth',
    });
    const tagUnused = await upsertTagService(db, editor, {
      slug: 'unused-tag',
      nameAr: 'وسم غير مستخدم',
      nameEn: 'Unused Tag',
    });
    assert.equal(tag1.created, true);
    assert.equal(tagUnused.created, true);

    await deleteTagService(db, admin, { tagId: tagUnused.tagId });
    assert.equal((await db.collection('tags').doc(tagUnused.tagId).get()).exists, false);
  });

  it('enforces verified Cloudinary media refs, private-media blocking, and blocks M3 delete while referenced', async () => {
    const publicImgUrl = `${CLOUDINARY_BASE_DELIVERY_PREFIX}image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover-m5.webp`;
    await db.collection('media').doc('med_pub_1').set({
      schemaVersion: 1,
      cloudinaryPublicId: 'cyberelle/public/images/cover-m5',
      resourceType: 'image',
      visibility: 'public',
      deliveryType: 'upload',
      format: 'webp',
      bytes: 120000,
      width: 1200,
      height: 675,
      durationSec: null,
      altAr: 'صورة غلاف',
      altEn: 'Cover image',
      deliveryUrls: {
        thumb400: `${CLOUDINARY_BASE_DELIVERY_PREFIX}image/upload/f_auto,q_auto,c_limit,w_400/cyberelle/public/images/cover-m5.webp`,
        card800: publicImgUrl,
        hero1200: `${CLOUDINARY_BASE_DELIVERY_PREFIX}image/upload/f_auto,q_auto,c_limit,w_1200/cyberelle/public/images/cover-m5.webp`,
      },
      status: 'ready',
      referencedByPostIds: [],
      referenceCount: 0,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    await db.collection('media').doc('med_priv_1').set({
      schemaVersion: 1,
      cloudinaryPublicId: 'cyberelle/private/images/internal-only',
      resourceType: 'image',
      visibility: 'private',
      deliveryType: 'authenticated',
      status: 'ready',
      deliveryUrls: null,
      referencedByPostIds: [],
      referenceCount: 0,
    });

    // Reject private media on a public post
    await assert.rejects(
      () =>
        createPostService(
          db,
          editor,
          {
            slug: 'leak-private-media',
            titleEn: 'Private Media Attempt',
            categoryId: 'digital-safety',
            visibility: 'public',
            coverMediaId: 'med_priv_1',
          },
          limiter,
        ),
      /Private media asset/,
    );

    // Create security alert with verified public cover media & tag
    const created = await createPostService(
      db,
      editor,
      {
        slug: 'critical-whatsapp-hijack-alert',
        contentType: 'security_alert',
        alertSeverity: 'critical',
        titleAr: 'تحذير أمني: سرقة حسابات واتساب',
        titleEn: 'Security Alert: WhatsApp Account Takeover',
        summaryAr: 'لا تشاركي رمز التحقق مع أي شخص.',
        summaryEn: 'Never share your verification code.',
        blocksAr: [
          { type: 'callout_warning', title: 'تحذير', text: 'الرمز لك فقط.' },
        ],
        blocksEn: [
          { type: 'callout_warning', title: 'Warning', text: 'Keep your code private.' },
        ],
        coverMediaId: 'med_pub_1',
        categoryId: 'security-alerts',
        tagIds: ['two-factor'],
      },
      limiter,
    );
    assert.equal(created.status, 'draft');
    assert.equal(created.currentVersion, 1);

    // Media reference count incremented & blocks M3 deletion
    const medSnap = await db.collection('media').doc('med_pub_1').get();
    assert.equal(medSnap.data()?.referenceCount, 1);
    assert.deepEqual(medSnap.data()?.referencedByPostIds, [created.postId]);
    await assert.rejects(
      () => deleteMediaAssetService(db, mockCloudinary, admin, { mediaId: 'med_pub_1' }),
      /referenced by 1 post/,
    );

    // Tag in-use deletion blocked
    await assert.rejects(
      () => deleteTagService(db, admin, { tagId: 'two-factor' }),
      /still referenced/,
    );

    // Autosave updates content WITHOUT creating a version snapshot
    const autosaved = await updatePostService(
      db,
      editor,
      {
        postId: created.postId,
        autosave: true,
        slug: 'critical-whatsapp-hijack-alert',
        contentType: 'security_alert',
        alertSeverity: 'critical',
        titleAr: 'تحذير أمني: سرقة حسابات واتساب (مسودة)',
        titleEn: 'Security Alert: WhatsApp Account Takeover',
        summaryAr: 'لا تشاركي رمز التحقق أبدًا.',
        summaryEn: 'Never share your verification code.',
        blocksAr: [{ type: 'paragraph', text: 'نص محدث تلقائيًا.' }],
        blocksEn: [{ type: 'paragraph', text: 'Autosaved body text.' }],
        coverMediaId: 'med_pub_1',
        categoryId: 'security-alerts',
        tagIds: ['two-factor'],
      },
      limiter,
    );
    assert.equal(autosaved.currentVersion, 1);

    // Explicit save creates v2
    const savedV2 = await updatePostService(
      db,
      editor,
      {
        postId: created.postId,
        autosave: false,
        changeSummary: 'Expanded guidance',
        slug: 'critical-whatsapp-hijack-alert',
        contentType: 'security_alert',
        alertSeverity: 'critical',
        titleAr: 'تحذير أمني: حماية حساب واتساب',
        titleEn: 'Security Alert: Protect WhatsApp Accounts',
        summaryAr: 'لا تشاركي رمز التحقق أبدًا.',
        summaryEn: 'Never share your verification code.',
        blocksAr: [{ type: 'paragraph', text: 'نسخة ثانية موثّقة.' }],
        blocksEn: [{ type: 'paragraph', text: 'Verified revision two.' }],
        coverMediaId: 'med_pub_1',
        categoryId: 'security-alerts',
        tagIds: ['two-factor'],
      },
      limiter,
    );
    assert.equal(savedV2.currentVersion, 2);

    // Editor moves draft -> in_review, CANNOT publish
    await transitionPostStatusService(db, editor, {
      postId: created.postId,
      targetStatus: 'in_review',
    });
    await assert.rejects(
      () =>
        transitionPostStatusService(db, editor, {
          postId: created.postId,
          targetStatus: 'published',
        }),
      /not permitted/,
    );

    // Admin returns to draft with review note, then schedules for the future
    await transitionPostStatusService(db, admin, {
      postId: created.postId,
      targetStatus: 'draft',
      reviewNote: 'Please clarify step 2',
    });
    const baseNow = Date.parse('2027-02-01T10:00:00.000Z');
    const schedIso = '2027-02-01T12:00:00.000Z';

    // Past schedule rejected
    await assert.rejects(
      () =>
        transitionPostStatusService(
          db,
          admin,
          {
            postId: created.postId,
            targetStatus: 'scheduled',
            scheduledAtIso: '2027-02-01T09:00:00.000Z',
          },
          baseNow,
        ),
      /strictly in the future/,
    );

    await transitionPostStatusService(
      db,
      admin,
      {
        postId: created.postId,
        targetStatus: 'scheduled',
        scheduledAtIso: schedIso,
      },
      baseNow,
    );

    // Scheduler before due time does NOT publish
    const earlyRun = await runScheduledPublishingService(db, baseNow + 60_000);
    assert.equal(earlyRun.publishedPostIds.length, 0);

    // Scheduler after due time promotes idempotently
    const dueNow = Date.parse('2027-02-01T12:01:00.000Z');
    const dueRun = await runScheduledPublishingService(db, dueNow);
    assert.deepEqual(dueRun.publishedPostIds, [created.postId]);
    const repeatRun = await runScheduledPublishingService(db, dueNow);
    assert.equal(repeatRun.publishedPostIds.length, 0);

    // Editor cannot edit published post
    await assert.rejects(
      () =>
        updatePostService(
          db,
          editor,
          {
            postId: created.postId,
            slug: 'critical-whatsapp-hijack-alert',
            titleEn: 'Unauthorized edit',
            categoryId: 'security-alerts',
          },
          limiter,
        ),
      /Editors cannot modify/,
    );

    // Version history & restore
    const versions = await listPostVersionsService(db, { postId: created.postId });
    assert.ok(versions.versions.length >= 5);
    const restored = await restorePostVersionService(db, admin, {
      postId: created.postId,
      versionNumber: 1,
    });
    assert.ok(restored.currentVersion > 5);

    const detail = await getPostDetailService(db, admin, { postId: created.postId });
    assert.equal(detail.post.titleEn, 'Security Alert: WhatsApp Account Takeover');
    assert.ok(detail.auditLogs.length >= 4);

    // Filter listing
    const listRes = await listPostsService(db, {
      contentType: 'security_alert',
      status: 'published',
      search: 'whatsapp',
    });
    assert.equal(listRes.posts.length, 1);

    // Cannot delete published post until archived
    await assert.rejects(
      () => deletePostService(db, admin, { postId: created.postId }),
      /Only archived posts/,
    );

    // Archive & delete cleans up media references and category/tag counts
    await transitionPostStatusService(db, admin, {
      postId: created.postId,
      targetStatus: 'archived',
    });
    await deletePostService(db, admin, { postId: created.postId });

    const medAfter = await db.collection('media').doc('med_pub_1').get();
    assert.equal(medAfter.data()?.referenceCount, 0);
    assert.deepEqual(medAfter.data()?.referencedByPostIds, []);

    const catAfter = await db.collection('categories').doc('security-alerts').get();
    assert.equal(catAfter.data()?.postCount, 0);
    const tagAfter = await db.collection('tags').doc('two-factor').get();
    assert.equal(tagAfter.data()?.postCount, 0);
  });
});
}
