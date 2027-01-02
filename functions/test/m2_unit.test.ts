import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { redactSensitiveData, sanitizeSummary } from '../src/audit/log';
import {
  assertValidTransition,
  canDeletePost,
  canRoleExecuteTransition,
  isValidTransition,
} from '../src/publishing/transitions';
import {
  RATE_LIMIT_RULES,
  SlidingWindowRateLimiter,
} from '../src/services/rateLimit';
import {
  CLOUDINARY_BASE_DELIVERY_PREFIX,
  DEFAULT_CATEGORIES,
} from '../src/types/models';
import {
  categoryInputSchema,
  contentBlockSchema,
  notificationDraftSchema,
  platformSettingsUpdateSchema,
  postInputSchema,
  postTransitionSchema,
  safeHttpsUrlSchema,
  setAdminRoleSchema,
  uploadTicketRequestSchema,
} from '../src/validation/schemas';

describe('Phase 04 M2 — Validation Schemas & Stored-XSS Defenses', () => {
  it('accepts safe https URLs and rejects javascript:, data:, http:, and embedded credentials', () => {
    assert.equal(
      safeHttpsUrlSchema.safeParse('https://cyberelle.example/guides/2fa').success,
      true,
    );
    for (const bad of [
      'javascript:alert(1)',
      'data:text/html,<script>alert(1)</script>',
      'http://insecure.example/page',
      'https://user:pass@evil.example/a',
      'vbscript:msgbox(1)',
      'https://evil.example/a\nb',
    ]) {
      assert.equal(
        safeHttpsUrlSchema.safeParse(bad).success,
        false,
        `Expected URL to fail: ${bad}`,
      );
    }
  });

  it('rejects raw HTML / script payloads and enforces Cloudinary prefix for media blocks', () => {
    assert.equal(
      contentBlockSchema.safeParse({
        type: 'paragraph',
        text: '<script>alert(1)</script>',
      }).success,
      false,
    );
    assert.equal(
      contentBlockSchema.safeParse({
        type: 'callout_warning',
        title: 'Warning',
        text: 'Click here onclick=evil()',
      }).success,
      false,
    );
    assert.equal(
      contentBlockSchema.safeParse({
        type: 'image',
        mediaId: 'med_1',
        url: 'https://evil-cdn.example/photo.jpg',
        alt: 'Photo',
      }).success,
      false,
    );
    assert.equal(
      contentBlockSchema.safeParse({
        type: 'image',
        mediaId: 'med_1',
        url: `${CLOUDINARY_BASE_DELIVERY_PREFIX}image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/images/abc.webp`,
        alt: 'Security guide cover',
      }).success,
      true,
    );
    assert.equal(
      contentBlockSchema.safeParse({
        type: 'unknown_widget',
        text: 'nope',
      }).success,
      false,
    );
  });

  it('validates post inputs strictly and rejects extra/unknown fields', () => {
    const valid = postInputSchema.safeParse({
      slug: 'stay-safe-online',
      titleAr: 'كيف تحمين حساباتك',
      titleEn: 'How to Protect Your Accounts',
      summaryAr: 'ملخص عملي',
      summaryEn: 'Practical summary',
      categoryId: 'account-protection',
      tagIds: ['passwords', '2fa'],
    });
    assert.equal(valid.success, true);

    const noTitles = postInputSchema.safeParse({
      slug: 'missing-titles',
      categoryId: 'account-protection',
    });
    assert.equal(noTitles.success, false);

    const extraField = postInputSchema.safeParse({
      slug: 'extra-key',
      titleEn: 'Hello',
      categoryId: 'digital-safety',
      isAdmin: true,
    });
    assert.equal(extraField.success, false);
  });

  it('validates upload ticket MIME & Free Plan hard size limits', () => {
    assert.equal(
      uploadTicketRequestSchema.safeParse({
        resourceType: 'image',
        mimeType: 'image/webp',
        declaredBytes: 2 * 1024 * 1024,
        fileName: 'cover.webp',
      }).success,
      true,
    );
    // Reject SVG (XSS risk)
    assert.equal(
      uploadTicketRequestSchema.safeParse({
        resourceType: 'image',
        mimeType: 'image/svg+xml',
        declaredBytes: 5000,
        fileName: 'icon.svg',
      }).success,
      false,
    );
    // Reject > 10 MB image
    assert.equal(
      uploadTicketRequestSchema.safeParse({
        resourceType: 'image',
        mimeType: 'image/jpeg',
        declaredBytes: 11 * 1024 * 1024,
        fileName: 'huge.jpg',
      }).success,
      false,
    );
    // Reject > 100 MB video
    assert.equal(
      uploadTicketRequestSchema.safeParse({
        resourceType: 'video',
        mimeType: 'video/mp4',
        declaredBytes: 101 * 1024 * 1024,
        fileName: 'huge.mp4',
      }).success,
      false,
    );
  });

  it('validates categories, transitions, roles, notifications, and settings', () => {
    assert.equal(DEFAULT_CATEGORIES.length, 10);
    assert.equal(
      categoryInputSchema.safeParse({
        slug: 'digital-safety',
        nameAr: 'الأمان الرقمي',
        nameEn: 'Digital Safety',
        iconKey: 'shield',
        accentColorKey: 'gold',
        sortOrder: 1,
      }).success,
      true,
    );
    assert.equal(
      postTransitionSchema.safeParse({
        postId: 'post_1',
        targetStatus: 'scheduled',
        scheduledAtIso: '2028-01-01T12:00:00.000Z',
      }).success,
      true,
    );
    assert.equal(
      setAdminRoleSchema.safeParse({
        targetUid: 'uid123',
        role: 'editor',
        displayName: 'Sara',
      }).success,
      true,
    );
    assert.equal(
      setAdminRoleSchema.safeParse({
        targetUid: 'uid123',
        role: 'root',
        displayName: 'Hacker',
      }).success,
      false,
    );
    assert.equal(
      notificationDraftSchema.safeParse({
        type: 'security_alert',
        titleAr: 'تنبيه أمني',
        titleEn: 'Security Alert',
        bodyAr: 'تحققي من روابط الرسائل.',
        bodyEn: 'Verify links in messages.',
        topic: 'security_alerts_ar',
        idempotencyKey: 'post:123:alert-v1',
      }).success,
      true,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({
        maxImageBytes: 99 * 1024 * 1024,
      }).success,
      false,
    );
  });
});

describe('Phase 04 M2 — Post Lifecycle State Machine', () => {
  it('enforces valid transitions and role boundaries strictly', () => {
    assert.equal(isValidTransition('draft', 'in_review'), true);
    assert.equal(isValidTransition('archived', 'published'), false);
    assert.equal(isValidTransition('published', 'published'), false);

    // Editor may submit draft -> in_review, NEVER publish/schedule/archive
    assert.equal(canRoleExecuteTransition('draft', 'in_review', 'editor'), true);
    assert.equal(canRoleExecuteTransition('draft', 'published', 'editor'), false);
    assert.equal(canRoleExecuteTransition('in_review', 'published', 'editor'), false);
    assert.equal(canRoleExecuteTransition('draft', 'scheduled', 'editor'), false);

    // Admin and super_admin may publish, schedule, unpublish, archive, restore
    assert.equal(canRoleExecuteTransition('in_review', 'published', 'admin'), true);
    assert.equal(canRoleExecuteTransition('published', 'archived', 'super_admin'), true);
    assert.equal(canRoleExecuteTransition('archived', 'draft', 'admin'), true);

    assert.throws(() => assertValidTransition('draft', 'published', 'editor'));
    assert.doesNotThrow(() => assertValidTransition('draft', 'published', 'admin'));

    // Permanent delete strictly requires archived + admin/super_admin
    assert.equal(canDeletePost('published', 'super_admin'), false);
    assert.equal(canDeletePost('archived', 'editor'), false);
    assert.equal(canDeletePost('archived', 'admin'), true);
  });
});

describe('Phase 04 M2 — Audit Log Redaction & Rate Limiter', () => {
  it('recursively redacts secrets, tokens, signatures, and passwords', () => {
    const cleaned = redactSensitiveData({
      action: 'media.upload',
      cloudinaryApiSecret: 'super-secret',
      nested: {
        Authorization: 'Bearer abc',
        idToken: 'xyz',
        signature: 'deadbeef',
        safeTitle: 'Hello',
      },
    }) as Record<string, unknown>;

    assert.equal(cleaned.action, 'media.upload');
    assert.equal(cleaned.cloudinaryApiSecret, '[REDACTED]');
    const nested = cleaned.nested as Record<string, unknown>;
    assert.equal(nested.Authorization, '[REDACTED]');
    assert.equal(nested.idToken, '[REDACTED]');
    assert.equal(nested.signature, '[REDACTED]');
    assert.equal(nested.safeTitle, 'Hello');
  });

  it('strips control characters and truncates audit summaries', () => {
    const out = sanitizeSummary('Hello\nWorld\t' + 'A'.repeat(300));
    assert.equal(out.includes('\n'), false);
    assert.equal(out.length, 240);
  });

  it('enforces sliding-window rate limits per UID accurately', () => {
    const limiter = new SlidingWindowRateLimiter();
    const rule = { windowMs: 1000, maxRequests: 2 };
    assert.equal(limiter.consume('u1', rule, 100).allowed, true);
    assert.equal(limiter.consume('u1', rule, 200).allowed, true);
    const blocked = limiter.consume('u1', rule, 300);
    assert.equal(blocked.allowed, false);
    assert.equal(blocked.remaining, 0);
    // Different user is independent
    assert.equal(limiter.consume('u2', rule, 300).allowed, true);
    // Window rolls over cleanly
    assert.equal(limiter.consume('u1', rule, 1101).allowed, true);
    assert.ok(RATE_LIMIT_RULES.createUploadTicket.maxRequests > 0);
  });
});
