import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { describe, it } from 'node:test';
import { MAX_NOTIFICATION_RETRY_ATTEMPTS } from '../src/notifications/service';
import { validateTextPostFixture } from '../src/publishing/textCli';

const ALLOWED_OFFICIAL_HOSTS = new Set([
  'www.cisa.gov',
  'pages.nist.gov',
  'consumer.ftc.gov',
  'faq.whatsapp.com',
  'help.instagram.com',
  'www.facebook.com',
  'telegram.org',
  'support.google.com',
  'support.apple.com',
]);

describe('Phase 04 M10-A — 12 Bilingual Awareness Posts & Retry Policy Constants', () => {
  it('validates all 12 bilingual text-only posts and official reference domains', () => {
    const fixturePath = path.resolve(
      process.cwd(),
      'fixtures/awareness-posts-12.json',
    );
    const raw = JSON.parse(fs.readFileSync(fixturePath, 'utf8'));
    const validated = validateTextPostFixture(raw);

    assert.equal(validated.posts.length, 12);
    assert.ok(validated.tags.length >= 10);

    const tagIds = new Set(validated.tags.map((t) => t.id));
    for (const post of validated.posts) {
      assert.ok(post.titleAr.length >= 5, `Missing Arabic title on ${post.slug}`);
      assert.ok(post.titleEn.length >= 5, `Missing English title on ${post.slug}`);
      assert.ok(post.summaryAr.length >= 10, `Missing Arabic summary on ${post.slug}`);
      assert.ok(post.summaryEn.length >= 10, `Missing English summary on ${post.slug}`);
      assert.ok(post.blocksAr.length >= 2, `Missing Arabic blocks on ${post.slug}`);
      assert.ok(post.blocksEn.length >= 2, `Missing English blocks on ${post.slug}`);
      assert.equal(post.coverMediaId, null);
      assert.equal(post.videoMediaId, null);
      assert.equal(post.galleryMediaIds.length, 0);

      for (const tid of post.tagIds) {
        assert.ok(tagIds.has(tid), `Tag '${tid}' missing from fixture tags`);
      }

      for (const block of [...post.blocksAr, ...post.blocksEn]) {
        if (block.type === 'link_card') {
          const parsed = new URL(block.url);
          assert.equal(parsed.protocol, 'https:');
          assert.ok(
            ALLOWED_OFFICIAL_HOSTS.has(parsed.hostname),
            `Unexpected link host '${parsed.hostname}' in ${post.slug}`,
          );
        }
      }
    }
  });

  it('rejects text fixtures containing media IDs or duplicate slugs', () => {
    assert.throws(() =>
      validateTextPostFixture({
        schemaVersion: 1,
        description: 'bad',
        tags: [],
        posts: [
          {
            slug: 'dup-post',
            categoryId: 'digital-safety',
            titleEn: 'One',
            coverMediaId: 'med_123',
          },
        ],
      }),
    );
    assert.throws(() =>
      validateTextPostFixture({
        schemaVersion: 1,
        description: 'dup',
        tags: [],
        posts: [
          { slug: 'same-slug', categoryId: 'digital-safety', titleEn: 'First' },
          { slug: 'same-slug', categoryId: 'digital-safety', titleEn: 'Second' },
        ],
      }),
    );
  });

  it('pins MAX_NOTIFICATION_RETRY_ATTEMPTS strictly to 5', () => {
    assert.equal(MAX_NOTIFICATION_RETRY_ATTEMPTS, 5);
  });
});
