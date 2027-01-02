import { z } from 'zod';
import {
  ADMIN_ROLES,
  CLOUDINARY_BASE_DELIVERY_PREFIX,
  CLOUDINARY_HARD_MAX_IMAGE_BYTES,
  CLOUDINARY_HARD_MAX_VIDEO_BYTES,
  DEFAULT_ALLOWED_IMAGE_MIMES,
  DEFAULT_ALLOWED_VIDEO_MIMES,
} from '../types/models';

const CONTROL_CHARS_REGEX = /[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/;
const ALL_CONTROL_CHARS_REGEX = /[\x00-\x1F\x7F]/;
const UNSAFE_HTML_REGEX =
  /<\s*\/?\s*(script|iframe|object|embed|svg|style|link|meta|form|input|button)\b|on[a-z]+\s*=|javascript\s*:|vbscript\s*:|data\s*:\s*text\/html/i;

export const safeSlugRegex = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

export function hasNoUnsafeHtml(value: string): boolean {
  return !UNSAFE_HTML_REGEX.test(value);
}

export function hasNoControlChars(value: string): boolean {
  return !CONTROL_CHARS_REGEX.test(value);
}

export const plainTextSchema = (minLen: number, maxLen: number) =>
  z
    .string()
    .trim()
    .min(minLen)
    .max(maxLen)
    .refine(hasNoControlChars, 'Control characters are not allowed')
    .refine(hasNoUnsafeHtml, 'Unsafe HTML or script patterns are not allowed');

export const slugSchema = z
  .string()
  .trim()
  .min(3)
  .max(100)
  .regex(safeSlugRegex, 'Slug must be lowercase alphanumeric kebab-case');

export const docIdSchema = z
  .string()
  .trim()
  .min(1)
  .max(128)
  .regex(/^[A-Za-z0-9_-]+$/, 'Invalid document identifier');

export const safeHttpsUrlSchema = z
  .string()
  .trim()
  .min(8)
  .max(2048)
  .refine((raw) => !ALL_CONTROL_CHARS_REGEX.test(raw), 'Control characters are not allowed')
  .refine((raw) => {
    try {
      const parsed = new URL(raw);
      return (
        parsed.protocol === 'https:' &&
        parsed.hostname.length > 0 &&
        parsed.username === '' &&
        parsed.password === ''
      );
    } catch {
      return false;
    }
  }, 'Only valid https:// URLs without credentials are permitted');

export const cloudinaryUrlSchema = safeHttpsUrlSchema.refine(
  (raw) => raw.startsWith(CLOUDINARY_BASE_DELIVERY_PREFIX),
  `Media URL must start with ${CLOUDINARY_BASE_DELIVERY_PREFIX}`,
);

export const contentBlockSchema = z.discriminatedUnion('type', [
  z
    .object({
      type: z.literal('heading'),
      level: z.union([z.literal(2), z.literal(3)]),
      text: plainTextSchema(1, 200),
    })
    .strict(),
  z
    .object({
      type: z.literal('paragraph'),
      text: plainTextSchema(1, 6000),
    })
    .strict(),
  z
    .object({
      type: z.literal('bullet_list'),
      items: z.array(plainTextSchema(1, 500)).min(1).max(30),
    })
    .strict(),
  z
    .object({
      type: z.literal('ordered_list'),
      items: z.array(plainTextSchema(1, 500)).min(1).max(30),
    })
    .strict(),
  z
    .object({
      type: z.literal('quote'),
      text: plainTextSchema(1, 1000),
      attribution: plainTextSchema(1, 120).optional(),
    })
    .strict(),
  z
    .object({
      type: z.literal('callout_warning'),
      title: plainTextSchema(1, 140),
      text: plainTextSchema(1, 1500),
    })
    .strict(),
  z
    .object({
      type: z.literal('link_card'),
      title: plainTextSchema(1, 160),
      description: plainTextSchema(1, 320).optional(),
      url: safeHttpsUrlSchema,
    })
    .strict(),
  z
    .object({
      type: z.literal('image'),
      mediaId: docIdSchema,
      url: cloudinaryUrlSchema,
      alt: plainTextSchema(1, 240),
      caption: plainTextSchema(1, 240).optional(),
    })
    .strict(),
  z
    .object({
      type: z.literal('video'),
      mediaId: docIdSchema,
      streamUrl: cloudinaryUrlSchema,
      posterUrl: cloudinaryUrlSchema,
      durationSec: z.number().finite().positive().max(600).optional(),
      caption: plainTextSchema(1, 240).optional(),
    })
    .strict(),
]);

export const postSeoSchema = z
  .object({
    metaTitleAr: plainTextSchema(1, 100).optional(),
    metaTitleEn: plainTextSchema(1, 100).optional(),
    metaDescAr: plainTextSchema(1, 240).optional(),
    metaDescEn: plainTextSchema(1, 240).optional(),
    ogImageUrl: cloudinaryUrlSchema.optional(),
  })
  .strict();

export const postContentTypeSchema = z.enum([
  'article',
  'story',
  'security_alert',
]);

export const alertSeveritySchema = z.enum(['info', 'warning', 'critical']);

export const postInputShape = {
  slug: slugSchema,
  contentType: postContentTypeSchema.default('article'),
  alertSeverity: alertSeveritySchema.nullable().default(null),
  titleAr: plainTextSchema(0, 140).default(''),
  titleEn: plainTextSchema(0, 140).default(''),
  summaryAr: plainTextSchema(0, 320).default(''),
  summaryEn: plainTextSchema(0, 320).default(''),
  blocksAr: z.array(contentBlockSchema).max(80).default([]),
  blocksEn: z.array(contentBlockSchema).max(80).default([]),
  markdownAr: plainTextSchema(0, 40000).default(''),
  markdownEn: plainTextSchema(0, 40000).default(''),
  coverMediaId: docIdSchema.nullable().default(null),
  galleryMediaIds: z.array(docIdSchema).max(10).default([]),
  videoMediaId: docIdSchema.nullable().default(null),
  categoryId: docIdSchema,
  tagIds: z.array(docIdSchema).max(10).default([]),
  authorDisplayName: plainTextSchema(1, 60).default('CYBERELLE Editorial'),
  visibility: z.enum(['public', 'internal']).default('public'),
  featured: z.boolean().default(false),
  seo: postSeoSchema.default({}),
};

export const postInputSchema = z
  .object(postInputShape)
  .strict()
  .refine(
    (p) => p.titleAr.length > 0 || p.titleEn.length > 0,
    'At least one title (Arabic or English) is required',
  );

export const updatePostInputSchema = z
  .object({
    postId: docIdSchema,
    autosave: z.boolean().default(false),
    changeSummary: plainTextSchema(0, 200).optional(),
    ...postInputShape,
  })
  .strict()
  .refine(
    (p) => p.titleAr.length > 0 || p.titleEn.length > 0,
    'At least one title (Arabic or English) is required',
  );

export const postTransitionSchema = z
  .object({
    postId: docIdSchema,
    targetStatus: z.enum([
      'draft',
      'in_review',
      'scheduled',
      'published',
      'archived',
    ]),
    scheduledAtIso: z.string().datetime({ offset: true }).optional(),
    reviewNote: plainTextSchema(0, 400).optional(),
  })
  .strict();

export const postIdInputSchema = z
  .object({
    postId: docIdSchema,
  })
  .strict();

export const postVersionRestoreSchema = z
  .object({
    postId: docIdSchema,
    versionNumber: z.number().int().positive().max(100000),
  })
  .strict();

export const listPostsInputSchema = z
  .object({
    limit: z.number().int().min(1).max(50).default(25),
    status: z
      .enum(['draft', 'in_review', 'scheduled', 'published', 'archived'])
      .optional(),
    contentType: postContentTypeSchema.optional(),
    categoryId: docIdSchema.optional(),
    tagId: docIdSchema.optional(),
    search: plainTextSchema(0, 100).optional(),
  })
  .strict();

export const listVerifiedMediaInputSchema = z
  .object({
    resourceType: z.enum(['image', 'video']).optional(),
    limit: z.number().int().min(1).max(50).default(30),
  })
  .strict();

export const categoryInputSchema = z
  .object({
    slug: slugSchema,
    nameAr: plainTextSchema(2, 60),
    nameEn: plainTextSchema(2, 60),
    descriptionAr: plainTextSchema(0, 240).default(''),
    descriptionEn: plainTextSchema(0, 240).default(''),
    iconKey: z
      .string()
      .trim()
      .min(1)
      .max(40)
      .regex(/^[a-z0-9_]+$/),
    accentColorKey: z
      .string()
      .trim()
      .min(1)
      .max(40)
      .regex(/^[A-Za-z0-9_]+$/),
    sortOrder: z.number().int().min(0).max(1000).default(100),
    active: z.boolean().default(true),
  })
  .strict();

export const upsertCategoryInputSchema = z
  .object({
    categoryId: docIdSchema.optional(),
    slug: slugSchema,
    nameAr: plainTextSchema(2, 60),
    nameEn: plainTextSchema(2, 60),
    descriptionAr: plainTextSchema(0, 240).default(''),
    descriptionEn: plainTextSchema(0, 240).default(''),
    iconKey: z
      .string()
      .trim()
      .min(1)
      .max(40)
      .regex(/^[a-z0-9_]+$/),
    accentColorKey: z
      .string()
      .trim()
      .min(1)
      .max(40)
      .regex(/^[A-Za-z0-9_]+$/),
    sortOrder: z.number().int().min(0).max(1000).default(100),
    active: z.boolean().default(true),
  })
  .strict();

export const toggleCategoryInputSchema = z
  .object({
    categoryId: docIdSchema,
    active: z.boolean(),
  })
  .strict();

export const tagInputSchema = z
  .object({
    slug: slugSchema,
    nameAr: plainTextSchema(1, 50),
    nameEn: plainTextSchema(1, 50),
    active: z.boolean().default(true),
  })
  .strict();

export const upsertTagInputSchema = z
  .object({
    tagId: docIdSchema.optional(),
    slug: slugSchema,
    nameAr: plainTextSchema(1, 50),
    nameEn: plainTextSchema(1, 50),
    active: z.boolean().default(true),
  })
  .strict();

export const deleteTagInputSchema = z
  .object({
    tagId: docIdSchema,
  })
  .strict();

export const setAdminRoleSchema = z
  .object({
    targetUid: z.string().trim().min(1).max(128),
    role: z.enum(ADMIN_ROLES as unknown as [string, ...string[]]),
    displayName: plainTextSchema(1, 60),
  })
  .strict();

export const revokeAdminRoleSchema = z
  .object({
    targetUid: z.string().trim().min(1).max(128),
    reason: plainTextSchema(0, 200).optional(),
  })
  .strict();

export const uploadTicketRequestSchema = z
  .object({
    resourceType: z.enum(['image', 'video']),
    mimeType: z.string().trim().min(3).max(60),
    declaredBytes: z.number().int().positive(),
    fileName: plainTextSchema(1, 160),
  })
  .strict()
  .superRefine((val, ctx) => {
    const allowed: readonly string[] =
      val.resourceType === 'image'
        ? DEFAULT_ALLOWED_IMAGE_MIMES
        : DEFAULT_ALLOWED_VIDEO_MIMES;
    if (!allowed.includes(val.mimeType.toLowerCase())) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['mimeType'],
        message: `Unsupported MIME type for ${val.resourceType}`,
      });
    }
    const maxBytes =
      val.resourceType === 'image'
        ? CLOUDINARY_HARD_MAX_IMAGE_BYTES
        : CLOUDINARY_HARD_MAX_VIDEO_BYTES;
    if (val.declaredBytes > maxBytes) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['declaredBytes'],
        message: `File size exceeds maximum allowed bytes (${maxBytes})`,
      });
    }
  });

export const notificationTypeSchema = z.enum([
  'new_post',
  'security_alert',
  'featured_content',
  'educational_update',
  'announcement',
]);

export const notificationTopicSchema = z.enum([
  'posts_ar',
  'posts_en',
  'security_alerts_ar',
  'security_alerts_en',
  'announcements_ar',
  'announcements_en',
]);

export const notificationAudienceSchema = z.enum(['ar', 'en', 'both']);

export const notificationStatusSchema = z.enum([
  'draft',
  'queued',
  'accepted',
  'partial_failure',
  'failed',
]);

export const notificationDraftSchema = z
  .object({
    type: notificationTypeSchema,
    titleAr: plainTextSchema(2, 100),
    titleEn: plainTextSchema(2, 100),
    bodyAr: plainTextSchema(2, 240),
    bodyEn: plainTextSchema(2, 240),
    targetPostId: docIdSchema.nullable().default(null),
    topic: notificationTopicSchema,
    idempotencyKey: z
      .string()
      .trim()
      .min(8)
      .max(128)
      .regex(/^[A-Za-z0-9:_-]+$/),
  })
  .strict();

export const saveNotificationDraftSchema = z
  .object({
    notificationId: docIdSchema.optional(),
    type: notificationTypeSchema,
    audience: notificationAudienceSchema.default('both'),
    titleAr: plainTextSchema(2, 100),
    titleEn: plainTextSchema(2, 100),
    bodyAr: plainTextSchema(2, 240),
    bodyEn: plainTextSchema(2, 240),
    targetPostId: docIdSchema.nullable().default(null),
  })
  .strict();

export const dispatchNotificationSchema = z
  .object({
    notificationId: docIdSchema.optional(),
    type: notificationTypeSchema,
    audience: notificationAudienceSchema.default('both'),
    titleAr: plainTextSchema(2, 100),
    titleEn: plainTextSchema(2, 100),
    bodyAr: plainTextSchema(2, 240),
    bodyEn: plainTextSchema(2, 240),
    targetPostId: docIdSchema.nullable().default(null),
    idempotencyKey: z
      .string()
      .trim()
      .min(8)
      .max(128)
      .regex(/^[A-Za-z0-9:_-]+$/),
  })
  .strict();

export const retryNotificationSchema = z
  .object({
    notificationId: docIdSchema,
  })
  .strict();

export const listNotificationsSchema = z
  .object({
    limit: z.number().int().min(1).max(50).default(20),
    cursorId: docIdSchema.optional(),
    status: notificationStatusSchema.optional(),
    type: notificationTypeSchema.optional(),
    search: plainTextSchema(0, 100).optional(),
  })
  .strict();

export const listActivityLogsSchema = z
  .object({
    limit: z.number().int().min(1).max(50).default(25),
    cursorId: docIdSchema.optional(),
    category: z
      .enum(['posts', 'media', 'notifications', 'roles', 'settings', 'platform'])
      .optional(),
    actorUid: docIdSchema.optional(),
    dateFromIso: z.string().datetime().optional(),
    dateToIso: z.string().datetime().optional(),
    search: plainTextSchema(0, 100).optional(),
  })
  .strict();

export const listStaffSchema = z
  .object({
    role: z.enum(ADMIN_ROLES as unknown as [string, ...string[]]).optional(),
    status: z.enum(['active', 'revoked', 'all']).default('all'),
    search: plainTextSchema(0, 100).optional(),
  })
  .strict();

export const platformSettingsUpdateSchema = z
  .object({
    maxImageBytes: z
      .number()
      .int()
      .min(256 * 1024)
      .max(CLOUDINARY_HARD_MAX_IMAGE_BYTES)
      .optional(),
    maxImageMegapixels: z.number().int().min(1).max(25).optional(),
    maxVideoBytes: z
      .number()
      .int()
      .min(1024 * 1024)
      .max(CLOUDINARY_HARD_MAX_VIDEO_BYTES)
      .optional(),
    maxVideoDurationSec: z.number().int().min(5).max(300).optional(),
    cloudinaryWarnPercent: z.number().int().min(20).max(95).optional(),
    publishingEnabled: z.boolean().optional(),
    schedulingEnabled: z.boolean().optional(),
    featuredPostLimit: z.number().int().min(1).max(20).optional(),
    maintenanceBannerAr: plainTextSchema(0, 240).nullable().optional(),
    maintenanceBannerEn: plainTextSchema(0, 240).nullable().optional(),
    notificationsEnabled: z.boolean().optional(),
    enabledNotificationCategories: z
      .array(notificationTypeSchema)
      .max(5)
      .optional(),
    maxNotificationsPerHour: z.number().int().min(1).max(20).optional(),
  })
  .strict();
