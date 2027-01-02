import type { Timestamp } from 'firebase-admin/firestore';

export type AdminRole = 'editor' | 'admin' | 'super_admin';

export const ADMIN_ROLES: readonly AdminRole[] = [
  'editor',
  'admin',
  'super_admin',
] as const;

export const CUSTOM_CLAIM_ROLE_KEY = 'cyberelleRole';

export type PostStatus =
  | 'draft'
  | 'in_review'
  | 'scheduled'
  | 'published'
  | 'archived';

export type PostVisibility = 'public' | 'internal';

export type PostContentType = 'article' | 'story' | 'security_alert';

export type AlertSeverity = 'info' | 'warning' | 'critical';

export type PostVersionChangeType =
  | 'create'
  | 'edit'
  | 'transition'
  | 'scheduled_publish'
  | 'restore';

export type MediaResourceType = 'image' | 'video';

export type MediaStatus = 'ready' | 'deleting' | 'cleanup_pending' | 'deleted';

export type NotificationType =
  | 'new_post'
  | 'security_alert'
  | 'featured_content'
  | 'educational_update'
  | 'announcement';

export type NotificationTopic =
  | 'posts_ar'
  | 'posts_en'
  | 'security_alerts_ar'
  | 'security_alerts_en'
  | 'announcements_ar'
  | 'announcements_en';

export type NotificationAudience = 'ar' | 'en' | 'both';

export type NotificationStatus =
  | 'draft'
  | 'queued'
  | 'accepted'
  | 'partial_failure'
  | 'failed';

export type PublishingJobType =
  | 'scheduled_publish'
  | 'media_cleanup'
  | 'notification_dispatch'
  | 'counter_reconcile';

export type ContentBlock =
  | { type: 'heading'; level: 2 | 3; text: string }
  | { type: 'paragraph'; text: string }
  | { type: 'bullet_list'; items: string[] }
  | { type: 'ordered_list'; items: string[] }
  | { type: 'quote'; text: string; attribution?: string }
  | { type: 'callout_warning'; title: string; text: string }
  | { type: 'link_card'; title: string; description?: string; url: string }
  | { type: 'image'; mediaId: string; url: string; alt: string; caption?: string }
  | {
      type: 'video';
      mediaId: string;
      streamUrl: string;
      posterUrl: string;
      durationSec?: number;
      caption?: string;
    };

export interface PostCoverUrls {
  thumb400: string;
  card800: string;
  hero1200: string;
  altAr: string;
  altEn: string;
}

export interface PostGalleryItem {
  mediaId: string;
  thumb400: string;
  full1200: string;
  altAr: string;
  altEn: string;
}

export interface PostVideoDelivery {
  posterUrl: string;
  streamUrl: string;
  durationSec: number;
  width: number;
  height: number;
}

export interface PostSeo {
  metaTitleAr?: string;
  metaTitleEn?: string;
  metaDescAr?: string;
  metaDescEn?: string;
  ogImageUrl?: string;
}

export interface PostDocument {
  schemaVersion: 1;
  slug: string;
  contentType: PostContentType;
  alertSeverity: AlertSeverity | null;
  titleAr: string;
  titleEn: string;
  summaryAr: string;
  summaryEn: string;
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  markdownAr: string;
  markdownEn: string;
  coverMediaId: string | null;
  coverUrls: PostCoverUrls | null;
  galleryMediaIds: string[];
  galleryItems: PostGalleryItem[];
  videoMediaId: string | null;
  videoDelivery: PostVideoDelivery | null;
  categoryId: string;
  tagIds: string[];
  authorUid: string;
  authorDisplayName: string;
  status: PostStatus;
  visibility: PostVisibility;
  featured: boolean;
  readingTimeMin: number;
  seo: PostSeo;
  currentVersion: number;
  lastReviewNote: string | null;
  scheduledAt: Timestamp | null;
  publishedAt: Timestamp | null;
  notificationSentAt: Timestamp | null;
  createdAt: Timestamp;
  updatedAt: Timestamp;
  updatedByUid: string;
}

export interface PostVersionSnapshot {
  slug: string;
  contentType: PostContentType;
  alertSeverity: AlertSeverity | null;
  titleAr: string;
  titleEn: string;
  summaryAr: string;
  summaryEn: string;
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  coverMediaId: string | null;
  galleryMediaIds: string[];
  videoMediaId: string | null;
  categoryId: string;
  tagIds: string[];
  authorDisplayName: string;
  visibility: PostVisibility;
  featured: boolean;
  seo: PostSeo;
}

export interface PostVersionDocument {
  schemaVersion: 1;
  versionNumber: number;
  changeType: PostVersionChangeType;
  changeSummary: string;
  actorUid: string;
  actorRole: AdminRole | 'system';
  actorDisplayName: string;
  status: PostStatus;
  snapshot: PostVersionSnapshot;
  createdAt: Timestamp;
}

export interface CategoryDocument {
  schemaVersion: 1;
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  iconKey: string;
  accentColorKey: string;
  sortOrder: number;
  active: boolean;
  postCount: number;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

export interface TagDocument {
  schemaVersion: 1;
  slug: string;
  nameAr: string;
  nameEn: string;
  active: boolean;
  postCount: number;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

export interface AdminRoleDocument {
  schemaVersion: 1;
  uid: string;
  role: AdminRole;
  active: boolean;
  displayName: string;
  assignedByUid: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
  revokedAt: Timestamp | null;
}

export interface AdminActivityLogDocument {
  schemaVersion: 1;
  actorUid: string;
  actorRole: AdminRole | 'system';
  action: string;
  targetType: string;
  targetId: string;
  summary: string;
  diffKeys: string[];
  createdAt: Timestamp;
}

export interface PlatformSettingsPublic {
  schemaVersion: 1;
  publishingEnabled: boolean;
  schedulingEnabled: boolean;
  featuredPostLimit: number;
  maintenanceBannerAr: string | null;
  maintenanceBannerEn: string | null;
  updatedAt: Timestamp;
}

export interface PlatformSettingsAdmin {
  schemaVersion: 1;
  maxImageBytes: number;
  maxImageMegapixels: number;
  maxVideoBytes: number;
  maxVideoDurationSec: number;
  allowedImageMimes: string[];
  allowedVideoMimes: string[];
  cloudinaryWarnPercent: number;
  notificationsEnabled: boolean;
  enabledNotificationCategories: NotificationType[];
  maxNotificationsPerHour: number;
  updatedAt: Timestamp;
  updatedByUid: string;
}

export interface DefaultCategorySeed {
  id: string;
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  iconKey: string;
  accentColorKey: string;
  sortOrder: number;
}

/**
 * The 10 approved bilingual CYBERELLE publishing categories.
 * Seeded idempotently without overwriting admin customizations.
 */
export const DEFAULT_CATEGORIES: readonly DefaultCategorySeed[] = [
  {
    id: 'digital-safety',
    slug: 'digital-safety',
    nameAr: 'الأمان الرقمي',
    nameEn: 'Digital Safety',
    descriptionAr: 'أساسيات الحماية اليومية للهاتف والأجهزة والخصوصية الرقمية.',
    descriptionEn: 'Everyday essentials for securing phones, devices, and digital life.',
    iconKey: 'shield',
    accentColorKey: 'gold',
    sortOrder: 1,
  },
  {
    id: 'cybersecurity-awareness',
    slug: 'cybersecurity-awareness',
    nameAr: 'التوعية بالأمن السيبراني',
    nameEn: 'Cybersecurity Awareness',
    descriptionAr: 'شروحات مبسّطة وواضحة لفهم التهديدات والوقاية منها بثقة.',
    descriptionEn: 'Clear, approachable guidance to understand and prevent cyber threats.',
    iconKey: 'lightbulb',
    accentColorKey: 'info',
    sortOrder: 2,
  },
  {
    id: 'privacy-protection',
    slug: 'privacy-protection',
    nameAr: 'حماية الخصوصية',
    nameEn: 'Privacy Protection',
    descriptionAr: 'إعدادات عملية للتحكم ببياناتك الشخصية وأذونات التطبيقات.',
    descriptionEn: 'Practical settings to control personal data and app permissions.',
    iconKey: 'lock',
    accentColorKey: 'essential',
    sortOrder: 3,
  },
  {
    id: 'social-media-safety',
    slug: 'social-media-safety',
    nameAr: 'أمان منصات التواصل',
    nameEn: 'Social Media Safety',
    descriptionAr: 'حماية حسابات التواصل ومواجهة الانتحال والتحرش الرقمي.',
    descriptionEn: 'Securing social accounts against impersonation and online abuse.',
    iconKey: 'share',
    accentColorKey: 'accentSecondary',
    sortOrder: 4,
  },
  {
    id: 'online-fraud',
    slug: 'online-fraud',
    nameAr: 'الاحتيال الإلكتروني',
    nameEn: 'Online Fraud',
    descriptionAr: 'كشف أساليب النصب المالي والروابط المزيفة والعروض الوهمية.',
    descriptionEn: 'Spotting financial scams, fake stores, and deceptive offers.',
    iconKey: 'warning',
    accentColorKey: 'optional',
    sortOrder: 5,
  },
  {
    id: 'phishing-awareness',
    slug: 'phishing-awareness',
    nameAr: 'التوعية بالتصيد الاحتيالي',
    nameEn: 'Phishing Awareness',
    descriptionAr: 'كيف تميّزين رسائل التصيد عبر البريد والرسائل النصية والواتساب.',
    descriptionEn: 'Recognizing phishing attempts across email, SMS, and messaging apps.',
    iconKey: 'phishing',
    accentColorKey: 'advanced',
    sortOrder: 6,
  },
  {
    id: 'account-protection',
    slug: 'account-protection',
    nameAr: 'حماية الحسابات',
    nameEn: 'Account Protection',
    descriptionAr: 'كلمات المرور القوية والمصادقة الثنائية واستعادة الحسابات.',
    descriptionEn: 'Strong passwords, two-factor authentication, and safe recovery.',
    iconKey: 'verified_user',
    accentColorKey: 'essential',
    sortOrder: 7,
  },
  {
    id: 'ai-safety',
    slug: 'ai-safety',
    nameAr: 'أمان الذكاء الاصطناعي',
    nameEn: 'Artificial Intelligence Safety',
    descriptionAr: 'مخاطر التزييف العميق وحماية خصوصيتك عند استخدام أدوات الذكاء الاصطناعي.',
    descriptionEn: 'Navigating deepfakes and protecting privacy when using AI tools.',
    iconKey: 'auto_awesome',
    accentColorKey: 'accentSecondary',
    sortOrder: 8,
  },
  {
    id: 'real-stories',
    slug: 'real-stories',
    nameAr: 'قصص سيبرانية واقعية',
    nameEn: 'Real Cybersecurity Stories',
    descriptionAr: 'دروس مستفادة من حوادث رقمية حقيقية بأسلوب توعوي مسؤول.',
    descriptionEn: 'Lessons learned from real-world security incidents explained safely.',
    iconKey: 'auto_stories',
    accentColorKey: 'gold',
    sortOrder: 9,
  },
  {
    id: 'security-alerts',
    slug: 'security-alerts',
    nameAr: 'تنبيهات أمنية مهمة',
    nameEn: 'Important Security Alerts',
    descriptionAr: 'تحذيرات عاجلة وثغرات مؤثرة وتحديثات حماية موثوقة.',
    descriptionEn: 'Timely warnings, critical updates, and verified protection advisories.',
    iconKey: 'notifications_active',
    accentColorKey: 'advanced',
    sortOrder: 10,
  },
] as const;

export const DEFAULT_ALLOWED_IMAGE_MIMES = [
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/avif',
] as const;

export const DEFAULT_ALLOWED_VIDEO_MIMES = [
  'video/mp4',
  'video/webm',
] as const;

export const CLOUDINARY_CLOUD_NAME = 'un4xuu8y';
export const CLOUDINARY_UPLOAD_PRESET = 'cyberelle_media';
export const CLOUDINARY_BASE_DELIVERY_PREFIX =
  `https://res.cloudinary.com/${CLOUDINARY_CLOUD_NAME}/`;

export const CLOUDINARY_HARD_MAX_IMAGE_BYTES = 10 * 1024 * 1024; // 10 MB (Free Plan)
export const CLOUDINARY_HARD_MAX_VIDEO_BYTES = 100 * 1024 * 1024; // 100 MB (Free Plan)

export const ALL_NOTIFICATION_TYPES: readonly NotificationType[] = [
  'new_post',
  'security_alert',
  'featured_content',
  'educational_update',
  'announcement',
] as const;

export const DEFAULT_ADMIN_SETTINGS = {
  schemaVersion: 1 as const,
  maxImageBytes: 8 * 1024 * 1024, // 8 MB safe default
  maxImageMegapixels: 25,
  maxVideoBytes: 50 * 1024 * 1024, // 50 MB safe default
  maxVideoDurationSec: 180,
  allowedImageMimes: [...DEFAULT_ALLOWED_IMAGE_MIMES],
  allowedVideoMimes: [...DEFAULT_ALLOWED_VIDEO_MIMES],
  cloudinaryWarnPercent: 70,
  notificationsEnabled: true,
  enabledNotificationCategories: [...ALL_NOTIFICATION_TYPES],
  maxNotificationsPerHour: 5,
};

export const DEFAULT_PUBLIC_SETTINGS = {
  schemaVersion: 1 as const,
  publishingEnabled: true,
  schedulingEnabled: true,
  featuredPostLimit: 5,
  maintenanceBannerAr: null as string | null,
  maintenanceBannerEn: null as string | null,
};
