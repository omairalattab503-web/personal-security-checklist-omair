import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { deriveAuditSeverity } from '../src/audit/query';
import { buildExpiringPrivateDownloadUrl } from '../src/cloudinary/signing';
import {
  buildNotificationRoute,
  hashIdempotencyKey,
  resolveTopicsForNotification,
} from '../src/notifications/service';
import {
  NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT,
  NOTIFICATION_HARD_PLATFORM_HOURLY_CAP,
  NOTIFICATION_PER_ADMIN_HOURLY_CAP,
  RATE_LIMIT_RULES,
} from '../src/services/rateLimit';
import {
  dispatchNotificationSchema,
  platformSettingsUpdateSchema,
  saveNotificationDraftSchema,
} from '../src/validation/schemas';

describe('Phase 04 M8 — Unit Tests (Topics, Routes, Schemas, Expiring URLs & Severity)', () => {
  it('maps notification categories and audiences to the approved public topics', () => {
    assert.deepEqual(resolveTopicsForNotification('new_post', 'ar'), ['posts_ar']);
    assert.deepEqual(resolveTopicsForNotification('new_post', 'en'), ['posts_en']);
    assert.deepEqual(resolveTopicsForNotification('featured_content', 'both'), [
      'posts_ar',
      'posts_en',
    ]);
    assert.deepEqual(resolveTopicsForNotification('educational_update', 'both'), [
      'posts_ar',
      'posts_en',
    ]);
    assert.deepEqual(resolveTopicsForNotification('security_alert', 'both'), [
      'security_alerts_ar',
      'security_alerts_en',
    ]);
    assert.deepEqual(resolveTopicsForNotification('announcement', 'ar'), [
      'announcements_ar',
    ]);
    assert.deepEqual(resolveTopicsForNotification('announcement', 'en'), [
      'announcements_en',
    ]);
  });

  it('builds safe internal deep-link routes without external URLs', () => {
    assert.equal(buildNotificationRoute('new_post', null), 'cyberelle://inbox');
    assert.equal(
      buildNotificationRoute('new_post', 'post_123'),
      'cyberelle://posts/post_123',
    );
    assert.equal(
      buildNotificationRoute('security_alert', 'alert_9'),
      'cyberelle://alerts/alert_9',
    );
    assert.equal(
      buildNotificationRoute('announcement', 'ann_1'),
      'cyberelle://announcements/ann_1',
    );
  });

  it('hashes idempotency keys deterministically', () => {
    const a = hashIdempotencyKey('notif-key-12345');
    const b = hashIdempotencyKey(' notif-key-12345 ');
    const c = hashIdempotencyKey('notif-key-12346');
    assert.equal(a, b);
    assert.notEqual(a, c);
    assert.equal(a.length, 32);
  });

  it('validates notification draft & dispatch payloads strictly', () => {
    const valid = saveNotificationDraftSchema.safeParse({
      type: 'security_alert',
      audience: 'both',
      titleAr: 'تنبيه أمني هام',
      titleEn: 'Important Security Alert',
      bodyAr: 'فعّلي المصادقة الثنائية الآن لحماية حسابك.',
      bodyEn: 'Enable two-factor authentication now to protect your account.',
      targetPostId: 'post_abc',
    });
    assert.equal(valid.success, true);

    const xss = dispatchNotificationSchema.safeParse({
      type: 'announcement',
      audience: 'en',
      titleAr: 'عنوان',
      titleEn: '<script>alert(1)</script>',
      bodyAr: 'نص آمن',
      bodyEn: 'Safe body text',
      targetPostId: null,
      idempotencyKey: 'idem-key-0001',
    });
    assert.equal(xss.success, false);

    const badPostId = dispatchNotificationSchema.safeParse({
      type: 'new_post',
      audience: 'ar',
      titleAr: 'عنوان',
      titleEn: 'Title',
      bodyAr: 'نص آمن',
      bodyEn: 'Safe body',
      targetPostId: '../../etc/passwd',
      idempotencyKey: 'idem-key-0002',
    });
    assert.equal(badPostId.success, false);
  });

  it('enforces hard platform settings bounds', () => {
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ maxNotificationsPerHour: 20 })
        .success,
      true,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ maxNotificationsPerHour: 21 })
        .success,
      false,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ maxImageBytes: 50 * 1024 * 1024 })
        .success,
      false,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ schedulingEnabled: false })
        .success,
      true,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ notificationsEnabled: false })
        .success,
      true,
    );
    assert.equal(
      platformSettingsUpdateSchema.safeParse({ unknownFlag: true }).success,
      false,
    );
  });

  it('generates expiring Cloudinary private download URLs without leaking apiSecret', () => {
    const secret = 'super-secret-value-never-leak';
    const url = buildExpiringPrivateDownloadUrl({
      publicId: 'cyberelle_0123456789abcdef01234567',
      format: 'png',
      resourceType: 'image',
      deliveryType: 'authenticated',
      apiKey: '123456',
      apiSecret: secret,
      timestampSec: 1_700_000_000,
      expiresAtSec: 1_700_000_900,
    });
    assert.match(
      url,
      /^https:\/\/api\.cloudinary\.com\/v1_1\/un4xuu8y\/image\/download\?/,
    );
    assert.ok(url.includes('expires_at=1700000900'));
    assert.ok(url.includes('timestamp=1700000000'));
    assert.ok(url.includes('signature='));
    assert.equal(url.includes(secret), false);
  });

  it('derives audit severities deterministically (including role.assign as warning)', () => {
    assert.equal(deriveAuditSeverity('role.revoke'), 'critical');
    assert.equal(deriveAuditSeverity('media.delete'), 'critical');
    assert.equal(deriveAuditSeverity('media.upload_rejected'), 'critical');
    assert.equal(deriveAuditSeverity('role.assign'), 'warning');
    assert.equal(deriveAuditSeverity('settings.update'), 'warning');
    assert.equal(deriveAuditSeverity('notifications.retry'), 'warning');
    assert.equal(deriveAuditSeverity('post.publish'), 'info');
  });

  it('reconciles M1 and M8 notification rate-limit constants', () => {
    assert.equal(NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT, 5);
    assert.equal(NOTIFICATION_PER_ADMIN_HOURLY_CAP, 5);
    assert.equal(NOTIFICATION_HARD_PLATFORM_HOURLY_CAP, 20);
    assert.equal(
      RATE_LIMIT_RULES.sendNotification.maxRequests,
      NOTIFICATION_PER_ADMIN_HOURLY_CAP,
    );
  });
});
