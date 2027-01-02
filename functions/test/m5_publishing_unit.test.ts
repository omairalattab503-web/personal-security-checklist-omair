import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import {
  blocksToMarkdown,
  estimateReadingTimeMin,
  extractInlineMediaIds,
} from '../src/publishing/markdown';
import { CLOUDINARY_BASE_DELIVERY_PREFIX, type ContentBlock } from '../src/types/models';
import {
  listPostsInputSchema,
  postInputSchema,
  postTransitionSchema,
  postVersionRestoreSchema,
  updatePostInputSchema,
  upsertCategoryInputSchema,
  upsertTagInputSchema,
} from '../src/validation/schemas';

describe('Phase 04 M5 — Markdown Renderer, Reading Time & Media Extraction', () => {
  it('renders all 9 structured block types deterministically and escapes angle brackets', () => {
    const blocks: ContentBlock[] = [
      { type: 'heading', level: 2, text: 'Protect Your Account' },
      { type: 'paragraph', text: 'Use 2FA whenever x < y is true.' },
      { type: 'bullet_list', items: ['Strong password', 'Authenticator app'] },
      { type: 'ordered_list', items: ['Open settings', 'Enable 2FA'] },
      { type: 'quote', text: 'Security is a habit.', attribution: 'CYBERELLE' },
      { type: 'callout_warning', title: 'Alert', text: 'Never share OTP codes.' },
      {
        type: 'link_card',
        title: 'Official Guide',
        description: 'Step by step',
        url: 'https://cyberelle.example/2fa',
      },
      {
        type: 'image',
        mediaId: 'med_img_1',
        url: `${CLOUDINARY_BASE_DELIVERY_PREFIX}image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/a.webp`,
        alt: '2FA diagram',
        caption: 'Figure 1',
      },
      {
        type: 'video',
        mediaId: 'med_vid_1',
        streamUrl: `${CLOUDINARY_BASE_DELIVERY_PREFIX}video/upload/f_auto,q_auto:good,vc_auto,w_1280/cyberelle/public/videos/v.mp4`,
        posterUrl: `${CLOUDINARY_BASE_DELIVERY_PREFIX}video/upload/so_1,f_auto,q_auto,w_800/cyberelle/public/videos/v.jpg`,
        durationSec: 45,
        caption: 'Quick walkthrough',
      },
    ];

    const md = blocksToMarkdown(blocks);
    assert.ok(md.includes('## Protect Your Account'));
    assert.ok(md.includes('&lt;'));
    assert.ok(md.includes('- Strong password'));
    assert.ok(md.includes('1. Open settings'));
    assert.ok(md.includes('> — CYBERELLE'));
    assert.ok(md.includes('> **Alert**'));
    assert.ok(md.includes('[Official Guide](https://cyberelle.example/2fa)'));
    assert.ok(md.includes('![2FA diagram]('));
    assert.ok(md.includes('[![Quick walkthrough]('));

    const extracted = extractInlineMediaIds(blocks);
    assert.deepEqual(extracted.imageIds, ['med_img_1']);
    assert.deepEqual(extracted.videoIds, ['med_vid_1']);
  });

  it('estimates reading time with minimum 1 minute across bilingual content', () => {
    assert.equal(
      estimateReadingTimeMin({ blocksAr: [], blocksEn: [] }),
      1,
    );
    const longText = new Array(380).fill('cybersecurity').join(' ');
    assert.equal(
      estimateReadingTimeMin({
        blocksAr: [],
        blocksEn: [{ type: 'paragraph', text: longText }],
      }),
      3,
    );
  });
});

describe('Phase 04 M5 — Extended Publishing Validation Schemas', () => {
  it('supports article, story, and security_alert with strict defaults and XSS rejection', () => {
    const alert = postInputSchema.safeParse({
      slug: 'urgent-sms-scam-alert',
      contentType: 'security_alert',
      alertSeverity: 'critical',
      titleAr: 'تنبيه عاجل ضد التصيّد',
      titleEn: 'Urgent SMS Phishing Alert',
      categoryId: 'security-alerts',
    });
    assert.equal(alert.success, true);

    const legacyDefault = postInputSchema.safeParse({
      slug: 'standard-article',
      titleEn: 'Standard Article',
      categoryId: 'digital-safety',
    });
    assert.equal(legacyDefault.success, true);
    if (legacyDefault.success) {
      assert.equal(legacyDefault.data.contentType, 'article');
      assert.equal(legacyDefault.data.alertSeverity, null);
    }

    const badType = postInputSchema.safeParse({
      slug: 'bad-type',
      contentType: 'press_release',
      titleEn: 'Bad',
      categoryId: 'digital-safety',
    });
    assert.equal(badType.success, false);

    const xssReviewNote = postTransitionSchema.safeParse({
      postId: 'post_1',
      targetStatus: 'draft',
      reviewNote: '<script>alert(1)</script>',
    });
    assert.equal(xssReviewNote.success, false);

    const validUpdate = updatePostInputSchema.safeParse({
      postId: 'post_1',
      autosave: true,
      slug: 'draft-slug',
      titleEn: 'Draft',
      categoryId: 'digital-safety',
    });
    assert.equal(validUpdate.success, true);

    const badLimit = listPostsInputSchema.safeParse({ limit: 500 });
    assert.equal(badLimit.success, false);

    assert.equal(
      postVersionRestoreSchema.safeParse({ postId: 'p1', versionNumber: 0 }).success,
      false,
    );
    assert.equal(
      upsertCategoryInputSchema.safeParse({
        slug: 'privacy-basics',
        nameAr: 'أساسيات الخصوصية',
        nameEn: 'Privacy Basics',
        iconKey: 'lock',
        accentColorKey: 'essential',
      }).success,
      true,
    );
    assert.equal(
      upsertTagInputSchema.safeParse({
        slug: 'two-factor',
        nameAr: 'تحقق ثنائي',
        nameEn: 'Two Factor',
      }).success,
      true,
    );
  });
});
