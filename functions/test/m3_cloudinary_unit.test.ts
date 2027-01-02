import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { describe, it } from 'node:test';
import {
  buildPublicImageDeliveryUrls,
  buildPublicVideoDeliveryUrls,
  buildSignedPrivateDeliveryUrl,
  isValidCloudinaryPublicId,
  signCloudinaryParams,
  verifyCloudinaryUploadSignature,
} from '../src/cloudinary/signing';

const TEST_SECRET = 'unit-test-secret-never-production';

describe('Phase 04 M3 — Cloudinary Cryptographic Signing & Delivery URLs', () => {
  it('sorts parameters canonically and excludes non-signed keys', () => {
    const sig = signCloudinaryParams(
      {
        upload_preset: 'cyberelle_media',
        asset_folder: 'cyberelle/public/images',
        timestamp: 1700000000,
        overwrite: 'false',
        file: 'ignored-file-payload',
        api_key: 'ignored-api-key',
        cloud_name: 'ignored-cloud',
        resource_type: 'ignored-type',
        signature: 'ignored-sig',
        empty: '',
        missing: undefined,
      },
      TEST_SECRET,
    );
    const expectedRaw =
      'asset_folder=cyberelle/public/images&overwrite=false&timestamp=1700000000&upload_preset=cyberelle_media' +
      TEST_SECRET;
    const expected = createHash('sha1').update(expectedRaw, 'utf8').digest('hex');
    assert.equal(sig, expected);
    assert.equal(sig.length, 40);
  });

  it('verifies upload response signatures in constant time and rejects tampering', () => {
    const publicId = 'cyberelle/public/images/abc123';
    const version = 1700000123;
    const validSig = createHash('sha1')
      .update(`public_id=${publicId}&version=${version}${TEST_SECRET}`, 'utf8')
      .digest('hex');

    assert.equal(
      verifyCloudinaryUploadSignature(publicId, version, validSig, TEST_SECRET),
      true,
    );
    assert.equal(
      verifyCloudinaryUploadSignature(
        publicId,
        version,
        validSig.toUpperCase(),
        TEST_SECRET,
      ),
      true,
    );
    assert.equal(
      verifyCloudinaryUploadSignature(
        'cyberelle/public/images/tampered',
        version,
        validSig,
        TEST_SECRET,
      ),
      false,
    );
    assert.equal(
      verifyCloudinaryUploadSignature(publicId, version + 1, validSig, TEST_SECRET),
      false,
    );
    assert.equal(
      verifyCloudinaryUploadSignature(publicId, version, validSig, 'wrong-secret'),
      false,
    );
    assert.equal(
      verifyCloudinaryUploadSignature(publicId, version, 'short', TEST_SECRET),
      false,
    );
    assert.equal(
      verifyCloudinaryUploadSignature('', version, validSig, TEST_SECRET),
      false,
    );
  });

  it('rejects path traversal and unsafe characters in public_id', () => {
    assert.equal(isValidCloudinaryPublicId('cyberelle/public/images/ab_1-2'), true);
    assert.equal(isValidCloudinaryPublicId('../other/asset'), false);
    assert.equal(isValidCloudinaryPublicId('/leading/slash'), false);
    assert.equal(isValidCloudinaryPublicId('bad\\slash'), false);
    assert.equal(isValidCloudinaryPublicId('has spaces'), false);
    assert.equal(isValidCloudinaryPublicId(''), false);
  });

  it('builds locked 3-breakpoint public image & video URLs and signed private URLs without secret exposure', () => {
    const imgUrls = buildPublicImageDeliveryUrls('cyberelle/public/images/cover-1');
    assert.equal(
      imgUrls.thumb400,
      'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_400/cyberelle/public/images/cover-1',
    );
    assert.equal(
      imgUrls.card800,
      'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover-1',
    );
    assert.equal(
      imgUrls.hero1200,
      'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_1200/cyberelle/public/images/cover-1',
    );

    const vidUrls = buildPublicVideoDeliveryUrls('cyberelle/public/videos/demo-1');
    assert.ok(vidUrls.posterUrl.includes('/so_0,f_auto,q_auto,c_limit,w_800/'));
    assert.ok(vidUrls.posterUrl.endsWith('.jpg'));
    assert.ok(vidUrls.streamUrl.includes('/f_auto,q_auto:good,vc_auto,w_1280/'));

    const privUrl = buildSignedPrivateDeliveryUrl(
      'cyberelle/private/images/priv-1',
      'image',
      'f_auto,q_auto,c_limit,w_1200',
      TEST_SECRET,
    );
    assert.match(
      privUrl,
      /^https:\/\/res\.cloudinary\.com\/un4xuu8y\/image\/authenticated\/s--[A-Za-z0-9_-]{8}--\/f_auto,q_auto,c_limit,w_1200\/cyberelle\/private\/images\/priv-1$/,
    );
    assert.equal(privUrl.includes(TEST_SECRET), false);
  });
});
