import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { after, before, beforeEach, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import type { VerifiedStaffActor } from '../src/auth/rbac';
import {
  MockCloudinaryClient,
  type CloudinaryRuntimeConfig,
} from '../src/cloudinary/client';
import {
  createMediaUploadTicketService,
  deleteMediaAssetService,
  finalizeMediaUploadService,
  getCloudinaryUsageService,
  getPrivateMediaUrlService,
  retryPendingMediaCleanupService,
} from '../src/cloudinary/service';
import { SlidingWindowRateLimiter } from '../src/services/rateLimit';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator =
  Boolean(process.env.FIRESTORE_EMULATOR_HOST) &&
  Boolean(process.env.FIREBASE_AUTH_EMULATOR_HOST);

const TEST_CONFIG: CloudinaryRuntimeConfig = {
  cloudName: 'un4xuu8y',
  uploadPreset: 'cyberelle_media',
  apiKey: 'mock-key-id',
  apiSecret: 'mock-secret-for-emulator-only',
};

function makeUploadSig(publicId: string, version: number): string {
  return createHash('sha1')
    .update(`public_id=${publicId}&version=${version}${TEST_CONFIG.apiSecret}`, 'utf8')
    .digest('hex');
}

if (!hasEmulator) {
  describe('Phase 04 M3 — Cloudinary Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm3-cloudinary-emulator');
  const db = getFirestore(app);
  const editorActor: VerifiedStaffActor = {
    uid: 'editor-m3',
    role: 'editor',
    displayName: 'Editor',
  };
  const otherEditorActor: VerifiedStaffActor = {
    uid: 'editor-other',
    role: 'editor',
    displayName: 'Other Editor',
  };
  const adminActor: VerifiedStaffActor = {
    uid: 'admin-m3',
    role: 'admin',
    displayName: 'Admin',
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

  describe('Phase 04 M3 — Signed Upload, Verification, Private Delivery, Safe Delete & Usage', () => {
    it('completes public image & video signed upload lifecycle and blocks ticket replay & cross-user finalize', async () => {
      const mock = new MockCloudinaryClient();
      const limiter = new SlidingWindowRateLimiter();

      // 1) Public image ticket + upload + finalize
      const ticket = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'image',
          mimeType: 'image/webp',
          declaredBytes: 512 * 1024,
          fileName: 'hero.webp',
          visibility: 'public',
          altAr: 'صورة غلاف',
          altEn: 'Cover image',
        },
        TEST_CONFIG,
        limiter,
      );
      assert.equal(ticket.cloudName, 'un4xuu8y');
      assert.equal(ticket.signedParams.upload_preset, 'cyberelle_media');
      assert.equal(ticket.signedParams.overwrite, 'false');
      assert.equal(ticket.signedParams.type, 'upload');
      assert.match(ticket.signedParams.public_id, /^cyberelle_[0-9a-f]{24}$/);
      assert.equal(JSON.stringify(ticket).includes(TEST_CONFIG.apiSecret), false);

      const imgPublicId = ticket.signedParams.public_id;
      mock.seedResource({
        publicId: imgPublicId,
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'webp',
        bytes: 512 * 1024,
        width: 1200,
        height: 675,
        durationSec: null,
        secureUrl: `https://res.cloudinary.com/un4xuu8y/image/upload/v1/${imgPublicId}.webp`,
        version: 1001,
      });

      // Mismatched publicId replay MUST fail
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: ticket.ticketId,
              publicId: 'cyberelle/public/images/arbitrary_replay',
              version: 1001,
              signature: makeUploadSig('cyberelle/public/images/arbitrary_replay', 1001),
            },
            TEST_CONFIG,
          ),
        /does not match the authorized ticket/i,
      );

      // Cross-user finalize MUST fail
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            otherEditorActor,
            {
              ticketId: ticket.ticketId,
              publicId: imgPublicId,
              version: 1001,
              signature: makeUploadSig(imgPublicId, 1001),
            },
            TEST_CONFIG,
          ),
        /another user/i,
      );

      const imgRes = await finalizeMediaUploadService(
        db,
        mock,
        editorActor,
        {
          ticketId: ticket.ticketId,
          publicId: imgPublicId,
          version: 1001,
          signature: makeUploadSig(imgPublicId, 1001),
        },
        TEST_CONFIG,
      );
      assert.equal(imgRes.resourceType, 'image');
      assert.equal(imgRes.visibility, 'public');
      assert.ok(imgRes.deliveryUrls?.card800.includes('w_800'));

      // Ticket replay MUST fail
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: ticket.ticketId,
              publicId: imgPublicId,
              version: 1001,
              signature: makeUploadSig(imgPublicId, 1001),
            },
            TEST_CONFIG,
          ),
        /already been processed/i,
      );

      // 2) Public video ticket + finalize
      const vTicket = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'video',
          mimeType: 'video/mp4',
          declaredBytes: 12 * 1024 * 1024,
          fileName: 'tip.mp4',
          visibility: 'public',
        },
        TEST_CONFIG,
        limiter,
      );
      const vidPublicId = vTicket.signedParams.public_id;
      mock.seedResource({
        publicId: vidPublicId,
        assetFolder: 'cyberelle/public/videos',
        resourceType: 'video',
        deliveryType: 'upload',
        format: 'mp4',
        bytes: 12 * 1024 * 1024,
        width: 1280,
        height: 720,
        durationSec: 45,
        secureUrl: `https://res.cloudinary.com/un4xuu8y/video/upload/v1/${vidPublicId}.mp4`,
        version: 1002,
      });

      const vidRes = await finalizeMediaUploadService(
        db,
        mock,
        editorActor,
        {
          ticketId: vTicket.ticketId,
          publicId: vidPublicId,
          version: 1002,
          signature: makeUploadSig(vidPublicId, 1002),
        },
        TEST_CONFIG,
      );
      assert.equal(vidRes.resourceType, 'video');
      assert.ok(vidRes.deliveryUrls?.posterUrl.endsWith('.jpg'));
      assert.ok(vidRes.deliveryUrls?.streamUrl.includes('vc_auto'));

      // Verify immutable audit log entries written
      const logs = await db
        .collection('admin_activity_logs')
        .where('action', '==', 'media.upload')
        .get();
      assert.equal(logs.size, 2);
    });

    it('rejects and auto-destroys spoofed format, oversized, high-MP, and long-duration assets', async () => {
      const mock = new MockCloudinaryClient();
      const limiter = new SlidingWindowRateLimiter();

      // Case A: SVG spoofed under image/png ticket
      const t1 = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'image',
          mimeType: 'image/png',
          declaredBytes: 4000,
          fileName: 'fake.png',
        },
        TEST_CONFIG,
        limiter,
      );
      const spoofedId = t1.signedParams.public_id;
      mock.seedResource({
        publicId: spoofedId,
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'svg',
        bytes: 4000,
        width: 200,
        height: 200,
        durationSec: null,
        secureUrl: 'https://res.cloudinary.com/un4xuu8y/image/upload/x.svg',
        version: 2001,
      });
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: t1.ticketId,
              publicId: spoofedId,
              version: 2001,
              signature: makeUploadSig(spoofedId, 2001),
            },
            TEST_CONFIG,
          ),
        /disallowed format/i,
      );
      assert.ok(mock.destroyedIds.includes(spoofedId));

      // Case B: Declared small, actually > 8 MB
      const t2 = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'image',
          mimeType: 'image/jpeg',
          declaredBytes: 100_000,
          fileName: 'small.jpg',
        },
        TEST_CONFIG,
        limiter,
      );
      const hugeId = t2.signedParams.public_id;
      mock.seedResource({
        publicId: hugeId,
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'jpg',
        bytes: 9 * 1024 * 1024,
        width: 2000,
        height: 2000,
        durationSec: null,
        secureUrl: 'https://res.cloudinary.com/un4xuu8y/image/upload/h.jpg',
        version: 2002,
      });
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: t2.ticketId,
              publicId: hugeId,
              version: 2002,
              signature: makeUploadSig(hugeId, 2002),
            },
            TEST_CONFIG,
          ),
        /exceeds cap/i,
      );
      assert.ok(mock.destroyedIds.includes(hugeId));

      // Case C: Video longer than 180s
      const t3 = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'video',
          mimeType: 'video/mp4',
          declaredBytes: 5 * 1024 * 1024,
          fileName: 'long.mp4',
        },
        TEST_CONFIG,
        limiter,
      );
      const longId = t3.signedParams.public_id;
      mock.seedResource({
        publicId: longId,
        assetFolder: 'cyberelle/public/videos',
        resourceType: 'video',
        deliveryType: 'upload',
        format: 'mp4',
        bytes: 5 * 1024 * 1024,
        width: 1280,
        height: 720,
        durationSec: 240,
        secureUrl: 'https://res.cloudinary.com/un4xuu8y/video/upload/l.mp4',
        version: 2003,
      });
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: t3.ticketId,
              publicId: longId,
              version: 2003,
              signature: makeUploadSig(longId, 2003),
            },
            TEST_CONFIG,
          ),
        /duration/i,
      );
      assert.ok(mock.destroyedIds.includes(longId));

      // Case D: Bad signature rejected without storing /media doc
      const t4 = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'image',
          mimeType: 'image/webp',
          declaredBytes: 10_000,
          fileName: 'bad_sig.webp',
        },
        TEST_CONFIG,
        limiter,
      );
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editorActor,
            {
              ticketId: t4.ticketId,
              publicId: t4.signedParams.public_id,
              version: 1,
              signature: '0000000000000000000000000000000000000000',
            },
            TEST_CONFIG,
          ),
        /signature/i,
      );

      // Rate limit kicks in at request #21 within 1 hour
      const rlLimiter = new SlidingWindowRateLimiter();
      for (let i = 0; i < 20; i++) {
        await createMediaUploadTicketService(
          db,
          editorActor,
          {
            resourceType: 'image',
            mimeType: 'image/webp',
            declaredBytes: 1024,
            fileName: `f${i}.webp`,
          },
          TEST_CONFIG,
          rlLimiter,
          1_700_000_000_000,
        );
      }
      await assert.rejects(
        () =>
          createMediaUploadTicketService(
            db,
            editorActor,
            {
              resourceType: 'image',
              mimeType: 'image/webp',
              declaredBytes: 1024,
              fileName: 'overflow.webp',
            },
            TEST_CONFIG,
            rlLimiter,
            1_700_000_000_000,
          ),
        /rate limit/i,
      );
    });

    it('isolates private media with authenticated deliveryType and mints signed URLs', async () => {
      const mock = new MockCloudinaryClient();
      const limiter = new SlidingWindowRateLimiter();

      const ticket = await createMediaUploadTicketService(
        db,
        editorActor,
        {
          resourceType: 'image',
          mimeType: 'image/png',
          declaredBytes: 256 * 1024,
          fileName: 'internal-diagram.png',
          visibility: 'private',
        },
        TEST_CONFIG,
        limiter,
      );
      assert.equal(ticket.signedParams.type, 'authenticated');
      assert.equal(ticket.signedParams.asset_folder, 'cyberelle/private/images');

      const pubId = ticket.signedParams.public_id;
      mock.seedResource({
        publicId: pubId,
        assetFolder: 'cyberelle/private/images',
        resourceType: 'image',
        deliveryType: 'authenticated',
        format: 'png',
        bytes: 256 * 1024,
        width: 1000,
        height: 800,
        durationSec: null,
        secureUrl: `https://res.cloudinary.com/un4xuu8y/image/authenticated/${pubId}.png`,
        version: 3001,
      });

      const finalized = await finalizeMediaUploadService(
        db,
        mock,
        editorActor,
        {
          ticketId: ticket.ticketId,
          publicId: pubId,
          version: 3001,
          signature: makeUploadSig(pubId, 3001),
        },
        TEST_CONFIG,
      );
      assert.equal(finalized.deliveryUrls, null);

      const mediaDoc = (await db.collection('media').doc(finalized.mediaId).get()).data();
      assert.equal(mediaDoc?.secureUrl, null);
      assert.equal(mediaDoc?.deliveryType, 'authenticated');

      const nowMs = 1_700_000_000_000;
      const expiring = await getPrivateMediaUrlService(
        db,
        { mediaId: finalized.mediaId, variant: 'card800' },
        TEST_CONFIG,
        nowMs,
      );
      assert.equal(expiring.deliveryMode, 'expiring_download');
      assert.ok(expiring.expiresAtIso);
      assert.match(
        expiring.url,
        /^https:\/\/api\.cloudinary\.com\/v1_1\/un4xuu8y\/image\/download\?/,
      );
      assert.ok(expiring.url.includes('expires_at='));
      assert.equal(expiring.url.includes(TEST_CONFIG.apiSecret), false);

      const signed = await getPrivateMediaUrlService(
        db,
        { mediaId: finalized.mediaId, variant: 'card800', mode: 'authenticated_cdn' },
        TEST_CONFIG,
        nowMs,
      );
      assert.equal(signed.deliveryMode, 'authenticated_cdn');
      assert.match(signed.url, /\/image\/authenticated\/s--[A-Za-z0-9_-]{8}--\/f_auto,q_auto,c_limit,w_800\//);
    });

    it('blocks delete when referenced, performs two-phase delete, retries failures, and expires stale tickets', async () => {
      const mock = new MockCloudinaryClient();
      const mediaRef = db.collection('media').doc('med-ref');
      await mediaRef.set({
        cloudinaryPublicId: 'cyberelle/public/images/ref_1',
        resourceType: 'image',
        deliveryType: 'upload',
        status: 'ready',
        referencedByPostIds: [],
        referenceCount: 0,
      });
      mock.seedResource({
        publicId: 'cyberelle/public/images/ref_1',
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'webp',
        bytes: 10000,
        width: 800,
        height: 600,
        durationSec: null,
        secureUrl: 'https://res.cloudinary.com/un4xuu8y/image/upload/ref_1.webp',
        version: 1,
      });

      // Editor CANNOT delete media
      await assert.rejects(
        () => deleteMediaAssetService(db, mock, editorActor, { mediaId: 'med-ref' }),
        /Only admin/i,
      );

      // Post references media -> delete blocked
      await db.collection('posts').doc('post-using-med').set({
        coverMediaId: 'med-ref',
        galleryMediaIds: [],
        videoMediaId: null,
      });
      await assert.rejects(
        () => deleteMediaAssetService(db, mock, adminActor, { mediaId: 'med-ref' }),
        /referenced by 1 post/i,
      );

      // Remove reference, simulate transient Cloudinary failure -> cleanup_pending + job queued
      await db.collection('posts').doc('post-using-med').delete();
      mock.failNextDestroy = true;
      const deferred = await deleteMediaAssetService(db, mock, adminActor, {
        mediaId: 'med-ref',
      });
      assert.equal(deferred.status, 'cleanup_pending');
      assert.ok(deferred.retryJobId);

      // Seed an expired pending ticket too
      await db.collection('media_upload_tickets').doc('stale-t1').set({
        status: 'pending',
        expiresAt: Timestamp.fromMillis(1000),
        createdAt: FieldValue.serverTimestamp(),
      });

      // Retry job reconciles both deferred delete and expired ticket cleanly
      const retryRes = await retryPendingMediaCleanupService(
        db,
        mock,
        adminActor,
        Date.now() + 60_000,
      );
      assert.equal(retryRes.completedJobs, 1);
      assert.equal(retryRes.failedJobs, 0);
      assert.equal(retryRes.expiredTickets, 1);

      const deletedDoc = (await mediaRef.get()).data();
      assert.equal(deletedDoc?.status, 'deleted');
    });

    it('caches Cloudinary usage for 60 minutes and computes ok / warning / critical thresholds', async () => {
      const mock = new MockCloudinaryClient();
      const t0 = 1_700_000_000_000;

      // Editor denied
      await assert.rejects(
        () => getCloudinaryUsageService(db, mock, editorActor, t0),
        /Only admin/i,
      );

      // First call fetches live (ok: 3.4/25 = 13.6%)
      const u1 = await getCloudinaryUsageService(db, mock, adminActor, t0);
      assert.equal(u1.cached, false);
      assert.equal(u1.alertLevel, 'ok');
      assert.equal(mock.usageCalls, 1);

      // Within 60 min -> served from cache (usageCalls stays 1)
      const u2 = await getCloudinaryUsageService(db, mock, adminActor, t0 + 30 * 60_000);
      assert.equal(u2.cached, true);
      assert.equal(mock.usageCalls, 1);

      // Past 60 min -> warning at 72%
      mock.usageSnapshot = { ...mock.usageSnapshot, creditsUsed: 18, creditsLimit: 25 };
      const u3 = await getCloudinaryUsageService(db, mock, adminActor, t0 + 61 * 60_000);
      assert.equal(u3.cached, false);
      assert.equal(u3.alertLevel, 'warning');
      assert.equal(mock.usageCalls, 2);

      // Past another 60 min -> critical at 88%
      mock.usageSnapshot = { ...mock.usageSnapshot, creditsUsed: 22, creditsLimit: 25 };
      const u4 = await getCloudinaryUsageService(db, mock, adminActor, t0 + 122 * 60_000);
      assert.equal(u4.alertLevel, 'critical');
      assert.equal(mock.usageCalls, 3);
    });
  });
}
