import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { after, before, describe, it } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import type { VerifiedStaffActor } from '../src/auth/rbac';
import {
  MockCloudinaryClient,
  type CloudinaryRuntimeConfig,
} from '../src/cloudinary/client';
import {
  bulkDeleteMediaAssetsService,
  getMediaAssetDetailService,
  listMediaLibraryService,
  updateMediaMetadataService,
} from '../src/cloudinary/library';
import {
  createMediaUploadTicketService,
  finalizeMediaUploadService,
  getPrivateMediaUrlService,
} from '../src/cloudinary/service';
import { SlidingWindowRateLimiter } from '../src/services/rateLimit';

const PROJECT_ID = 'cyberelle-security';
const hasEmulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);

const TEST_CONFIG: CloudinaryRuntimeConfig = {
  cloudName: 'un4xuu8y',
  uploadPreset: 'cyberelle_media',
  apiKey: 'mock-key-m6',
  apiSecret: 'mock-secret-m6-local-only',
};

function makeSig(publicId: string, version: number): string {
  return createHash('sha1')
    .update(`public_id=${publicId}&version=${version}${TEST_CONFIG.apiSecret}`, 'utf8')
    .digest('hex');
}

if (!hasEmulator) {
  describe('Phase 04 M6 — Media Library Emulator Tests (skipped)', () => {
    it('skipped because emulator env vars are not set', () => {
      assert.ok(true);
    });
  });
} else {
  const app = initializeApp({ projectId: PROJECT_ID }, 'm6-media-emulator');
  const db = getFirestore(app);
  const mock = new MockCloudinaryClient();
  const limiter = new SlidingWindowRateLimiter();

  const editor: VerifiedStaffActor = { uid: 'ed-m6', role: 'editor', displayName: 'Sara Editor' };
  const admin: VerifiedStaffActor = { uid: 'ad-m6', role: 'admin', displayName: 'Noura Admin' };

  async function clearFirestore() {
    const host = process.env.FIRESTORE_EMULATOR_HOST!;
    await fetch(
      `http://${host}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: 'DELETE' },
    );
  }

  describe('Phase 04 M6 — Media Library Pagination, Privacy, Metadata & Bulk Delete (Emulator)', () => {
    before(async () => {
      await clearFirestore();
    });

    after(async () => {
      await clearFirestore();
      await deleteApp(app);
    });

    it('paginates, filters, sorts, hides private URLs, signs videoPoster, and resolves referencing posts', async () => {
      const tBase = 1_700_000_000_000;
      const assets = [
        {
          id: 'med-img-a',
          fileName: 'hero-2fa.webp',
          cloudinaryPublicId: 'cyberelle/public/images/hero_2fa',
          resourceType: 'image',
          visibility: 'public',
          deliveryType: 'upload',
          format: 'webp',
          mimeType: 'image/webp',
          bytes: 250_000,
          width: 1200,
          height: 675,
          durationSec: null,
          altAr: 'غلاف 2FA',
          altEn: '2FA hero',
          status: 'ready',
          deliveryUrls: {
            thumb400: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_400/cyberelle/public/images/hero_2fa',
            card800: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/hero_2fa',
            hero1200: 'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_1200/cyberelle/public/images/hero_2fa',
          },
          referencedByPostIds: ['post-ref-1'],
          referenceCount: 1,
          uploadedByUid: editor.uid,
          uploadedByDisplayName: editor.displayName,
          createdAt: Timestamp.fromMillis(tBase + 1000),
          updatedAt: Timestamp.fromMillis(tBase + 1000),
        },
        {
          id: 'med-vid-b',
          fileName: 'phishing-tip.mp4',
          cloudinaryPublicId: 'cyberelle/public/videos/phishing_tip',
          resourceType: 'video',
          visibility: 'public',
          deliveryType: 'upload',
          format: 'mp4',
          mimeType: 'video/mp4',
          bytes: 8_500_000,
          width: 1280,
          height: 720,
          durationSec: 42,
          altAr: 'فيديو توعوي',
          altEn: 'Awareness video',
          status: 'ready',
          deliveryUrls: {
            posterUrl: 'https://res.cloudinary.com/un4xuu8y/video/upload/so_0,f_auto,q_auto,c_limit,w_800/cyberelle/public/videos/phishing_tip.jpg',
            streamUrl: 'https://res.cloudinary.com/un4xuu8y/video/upload/f_auto,q_auto:good,vc_auto,w_1280/cyberelle/public/videos/phishing_tip',
          },
          referencedByPostIds: [],
          referenceCount: 0,
          uploadedByUid: admin.uid,
          uploadedByDisplayName: admin.displayName,
          createdAt: Timestamp.fromMillis(tBase + 2000),
          updatedAt: Timestamp.fromMillis(tBase + 2000),
        },
        {
          id: 'med-priv-vid',
          fileName: 'internal-incident.mp4',
          cloudinaryPublicId: 'cyberelle/private/videos/internal_incident',
          resourceType: 'video',
          visibility: 'private',
          deliveryType: 'authenticated',
          format: 'mp4',
          mimeType: 'video/mp4',
          bytes: 4_000_000,
          width: 1280,
          height: 720,
          durationSec: 30,
          altAr: 'سري داخلي',
          altEn: 'Internal brief',
          status: 'ready',
          deliveryUrls: null,
          referencedByPostIds: [],
          referenceCount: 0,
          uploadedByUid: admin.uid,
          uploadedByDisplayName: admin.displayName,
          createdAt: Timestamp.fromMillis(tBase + 3000),
          updatedAt: Timestamp.fromMillis(tBase + 3000),
        },
      ];

      for (const a of assets) {
        await db.collection('media').doc(a.id).set(a);
        mock.seedResource({
          publicId: a.cloudinaryPublicId,
          assetFolder: a.visibility === 'private' ? 'cyberelle/private/videos' : `cyberelle/public/${a.resourceType}s`,
          resourceType: a.resourceType as 'image' | 'video',
          deliveryType: a.deliveryType as 'upload' | 'authenticated',
          format: a.format,
          bytes: a.bytes,
          width: a.width,
          height: a.height,
          durationSec: a.durationSec,
          secureUrl: 'https://res.cloudinary.com/un4xuu8y/placeholder',
          version: 1,
        });
      }

      await db.collection('posts').doc('post-ref-1').set({
        slug: 'enable-2fa-today',
        titleAr: 'فعّلي المصادقة الثنائية',
        titleEn: 'Enable 2FA Today',
        status: 'published',
        contentType: 'article',
        coverMediaId: 'med-img-a',
        galleryMediaIds: [],
        videoMediaId: null,
      });

      // Cursor pagination (limit 2 -> page 1 has 2 items + hasMore=true; page 2 has 1 item)
      const p1 = await listMediaLibraryService(db, { limit: 2, sortBy: 'newest' });
      assert.equal(p1.items.length, 2);
      assert.equal(p1.hasMore, true);
      assert.equal(p1.items[0].id, 'med-priv-vid');
      assert.equal(p1.items[0].deliveryUrls, null); // Private URL strictly hidden!
      assert.equal(p1.summaryCounts.totalReady, 3);
      assert.equal(p1.summaryCounts.imagesReady, 1);
      assert.equal(p1.summaryCounts.videosReady, 2);
      assert.equal(p1.summaryCounts.privateReady, 1);

      const p2 = await listMediaLibraryService(db, {
        limit: 2,
        cursorId: p1.nextCursor!,
        sortBy: 'newest',
      });
      assert.equal(p2.items.length, 1);
      assert.equal(p2.items[0].id, 'med-img-a');
      assert.equal(p2.hasMore, false);

      // Sort largest first
      const largest = await listMediaLibraryService(db, { sortBy: 'largest' });
      assert.equal(largest.items[0].id, 'med-vid-b');

      // Sort most_used first
      const used = await listMediaLibraryService(db, { sortBy: 'most_used' });
      assert.equal(used.items[0].id, 'med-img-a');

      // Search & visibility filter
      const searched = await listMediaLibraryService(db, {
        search: 'phishing',
        visibility: 'public',
      });
      assert.equal(searched.items.length, 1);
      assert.equal(searched.items[0].id, 'med-vid-b');

      // Private expiring download URL (default) & signed videoPoster URL both avoid leaking secret
      const expiring = await getPrivateMediaUrlService(
        db,
        { mediaId: 'med-priv-vid', variant: 'videoPoster' },
        TEST_CONFIG,
      );
      assert.equal(expiring.deliveryMode, 'expiring_download');
      assert.ok(expiring.expiresAtIso);
      assert.match(expiring.url, /^https:\/\/api\.cloudinary\.com\/v1_1\/un4xuu8y\/video\/download\?/);
      assert.equal(expiring.url.includes(TEST_CONFIG.apiSecret), false);

      const poster = await getPrivateMediaUrlService(
        db,
        { mediaId: 'med-priv-vid', variant: 'videoPoster', mode: 'authenticated_cdn' },
        TEST_CONFIG,
      );
      assert.match(poster.url, /\/video\/authenticated\/s--[A-Za-z0-9_-]{8}--\/so_0,f_auto,q_auto,c_limit,w_800\//);
      assert.equal(poster.url.includes(TEST_CONFIG.apiSecret), false);

      // Detail resolves referencing posts cleanly
      const detail = await getMediaAssetDetailService(db, { mediaId: 'med-img-a' });
      assert.equal(detail.referencingPosts.length, 1);
      assert.equal(detail.referencingPosts[0].slug, 'enable-2fa-today');

      // Update descriptive metadata safely
      const metaRes = await updateMediaMetadataService(db, editor, {
        mediaId: 'med-img-a',
        fileName: 'hero-2fa-updated.webp',
        altEn: 'Updated 2FA Hero',
      });
      assert.deepEqual(metaRes.updatedKeys.sort(), ['altEn', 'fileName']);
    });

    it('stores fileName on finalize, blocks expired ticket, blocks editor bulk delete, and handles mixed bulk delete safely', async () => {
      // Upload with fileName stored
      const ticket = await createMediaUploadTicketService(
        db,
        editor,
        {
          resourceType: 'image',
          mimeType: 'image/webp',
          declaredBytes: 50_000,
          fileName: 'm6-banner.webp',
        },
        TEST_CONFIG,
        limiter,
      );
      const pubId = ticket.signedParams.public_id;
      mock.seedResource({
        publicId: pubId,
        assetFolder: 'cyberelle/public/images',
        resourceType: 'image',
        deliveryType: 'upload',
        format: 'webp',
        bytes: 50_000,
        width: 1000,
        height: 600,
        durationSec: null,
        secureUrl: `https://res.cloudinary.com/un4xuu8y/image/upload/${pubId}.webp`,
        version: 4001,
      });
      const finalized = await finalizeMediaUploadService(
        db,
        mock,
        editor,
        {
          ticketId: ticket.ticketId,
          publicId: pubId,
          version: 4001,
          signature: makeSig(pubId, 4001),
        },
        TEST_CONFIG,
      );
      const stored = (await db.collection('media').doc(finalized.mediaId).get()).data();
      assert.equal(stored?.fileName, 'm6-banner.webp');
      assert.equal(stored?.uploadedByDisplayName, editor.displayName);

      // Expired ticket rejected
      await db.collection('media_upload_tickets').doc('expired-m6').set({
        actorUid: editor.uid,
        status: 'pending',
        expiresAt: Timestamp.fromMillis(1000),
        createdAt: FieldValue.serverTimestamp(),
      });
      await assert.rejects(
        () =>
          finalizeMediaUploadService(
            db,
            mock,
            editor,
            {
              ticketId: 'expired-m6',
              publicId: pubId,
              version: 4001,
              signature: makeSig(pubId, 4001),
            },
            TEST_CONFIG,
          ),
        /expired/i,
      );

      // Editor denied bulk delete
      await assert.rejects(
        () =>
          bulkDeleteMediaAssetsService(db, mock, editor, {
            mediaIds: ['med-vid-b'],
          }),
        /Only admin/i,
      );

      // Admin bulk delete: med-img-a (blocked in-use), med-vid-b (deleted), med-priv-vid (cleanup_pending)
      mock.failNextDestroy = true;
      const bulkRes = await bulkDeleteMediaAssetsService(db, mock, admin, {
        mediaIds: ['med-img-a', 'med-priv-vid', 'med-vid-b'],
      });
      assert.equal(bulkRes.blockedInUse.length, 1);
      assert.equal(bulkRes.blockedInUse[0].mediaId, 'med-img-a');
      assert.deepEqual(bulkRes.cleanupPending, ['med-priv-vid']);
      assert.deepEqual(bulkRes.deleted, ['med-vid-b']);
    });
  });
}
