import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  bulkDeleteMediaInputSchema,
  listMediaLibraryInputSchema,
  serializeMediaAsset,
  updateMediaMetadataInputSchema,
} from '../src/cloudinary/library';
import { privateMediaUrlInputSchema } from '../src/cloudinary/service';

describe('Phase 04 M6 — Media Library Schemas & Private Serialization Guard', () => {
  it('validates listMediaLibrary filters, sort options, and page limits strictly', () => {
    const ok = listMediaLibraryInputSchema.safeParse({
      limit: 18,
      resourceType: 'video',
      visibility: 'private',
      status: 'cleanup_pending',
      sortBy: 'largest',
      search: 'security',
    });
    assert.equal(ok.success, true);

    // Reject oversized page request
    assert.equal(listMediaLibraryInputSchema.safeParse({ limit: 500 }).success, false);
    // Reject unknown filter field
    assert.equal(listMediaLibraryInputSchema.safeParse({ hack: true }).success, false);
    // Reject XSS in search string
    assert.equal(
      listMediaLibraryInputSchema.safeParse({ search: '<script>alert(1)</script>' }).success,
      false,
    );
  });

  it('locks updateMediaMetadata strictly to fileName, altAr, altEn (cannot flip visibility or URLs)', () => {
    assert.equal(
      updateMediaMetadataInputSchema.safeParse({
        mediaId: 'med_1',
        fileName: 'cover-2fa.webp',
        altAr: 'صورة غلاف',
        altEn: 'Cover image',
      }).success,
      true,
    );
    assert.equal(
      updateMediaMetadataInputSchema.safeParse({
        mediaId: 'med_1',
        visibility: 'public',
      }).success,
      false,
    );
    assert.equal(
      updateMediaMetadataInputSchema.safeParse({
        mediaId: 'med_1',
        deliveryUrls: { card800: 'https://evil.example/x.png' },
      }).success,
      false,
    );
    assert.equal(
      updateMediaMetadataInputSchema.safeParse({
        mediaId: 'med_1',
        altEn: '<img src=x onerror=alert(1)>',
      }).success,
      false,
    );
  });

  it('accepts videoPoster variant for private signed URLs and bounds bulk delete to 20 IDs', () => {
    assert.equal(
      privateMediaUrlInputSchema.safeParse({
        mediaId: 'vid_1',
        variant: 'videoPoster',
      }).success,
      true,
    );
    assert.equal(
      bulkDeleteMediaInputSchema.safeParse({ mediaIds: ['m1', 'm2'] }).success,
      true,
    );
    assert.equal(
      bulkDeleteMediaInputSchema.safeParse({ mediaIds: [] }).success,
      false,
    );
    assert.equal(
      bulkDeleteMediaInputSchema.safeParse({
        mediaIds: Array.from({ length: 21 }, (_, i) => `m${i}`),
      }).success,
      false,
    );
  });

  it('strips deliveryUrls & secureUrl unconditionally on private media serialization', () => {
    const serialized = serializeMediaAsset('priv_1', {
      fileName: 'internal.png',
      cloudinaryPublicId: 'cyberelle/private/images/internal',
      resourceType: 'image',
      visibility: 'private',
      format: 'png',
      mimeType: 'image/png',
      bytes: 2048,
      width: 800,
      height: 600,
      status: 'ready',
      secureUrl: 'https://should-never-leak.example/secret.png',
      deliveryUrls: { card800: 'https://should-never-leak.example/card.png' },
      referencedByPostIds: ['p1'],
      referenceCount: 1,
    });
    assert.equal(serialized.deliveryUrls, null);
    assert.equal('secureUrl' in serialized, false);
    assert.equal(serialized.referenceCount, 1);
  });
});
