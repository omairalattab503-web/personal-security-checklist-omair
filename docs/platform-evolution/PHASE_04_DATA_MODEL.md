# CYBERELLE — Platform Evolution
## Phase 04 (M1): Firestore Data Model & Lifecycle Specification

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Database:** `cyberelle-security` → `(default)` (`STANDARD`, `FIRESTORE_NATIVE`, `me-central1` Doha)  
**Related Documents:** [PHASE_04_ARCHITECTURE_AUDIT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_ARCHITECTURE_AUDIT.md) · [PHASE_04_SECURITY_DESIGN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_SECURITY_DESIGN.md) · [PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md)

---

## 1. Preserved Phase 02 User Documents (Unchanged)

Existing 4 fixed documents remain **byte-for-byte compatible** with Phase 02 & Phase 03:
- `/users/{uid}` — private pseudonymous profile (zero PII, zero role, zero gender, zero birthDate)
- `/users/{uid}/private/preferences` — `themeId` (20 themes), `legacySkin`, `lastLightThemeId`, `lastDarkThemeId`, `fontStyle`, `language`
- `/users/{uid}/private/learning` — lesson/story/threat progress & bookmarks
- `/users/{uid}/private/gamification` — XP, events, achievements, daily results

### New Optional Per-User Document (Zero Breaking Change)
- **`/users/{uid}/private/post_bookmarks`** (literal doc ID `post_bookmarks`, owner-only):
  - `schemaVersion`: `int` (`1`)
  - `postIds`: `string[]` (max `300`, stable post IDs)
  - `updatedAt`: `timestamp` (`== request.time`)
  - *Why separate doc?* Avoids altering the strict Phase 02 `/private/learning` schema validator or breaking existing mobile builds (`mobile-v1.0.53` / Phase 02 / Phase 03). Guest Mode stores bookmarks locally via `SharedPreferences` (scoped via `AccountScopeManager`) and never touches Firestore.

---

## 2. Dynamic Publishing Collections

### 2.1 `posts/{postId}`
Stable auto-generated document ID (never mutates when title/slug changes).

| Field | Type | Constraints / Notes |
| --- | --- | --- |
| `schemaVersion` | `int` | `1` |
| `slug` | `string` | Unique URL-safe slug (`^[a-z0-9]+(?:-[a-z0-9]+)*$`, `3..100` chars) |
| `titleAr` / `titleEn` | `string` | `1..140` chars (at least one required for draft; **both required** for `published`) |
| `summaryAr` / `summaryEn` | `string` | `0..320` chars (both required for `published`) |
| `blocksAr` / `blocksEn` | `ContentBlock[]` | Structured typed blocks (`<= 80` blocks per locale). Allowed types: `heading`, `paragraph`, `bullet_list`, `ordered_list`, `quote`, `callout_warning`, `link_card`, `image`, `video` |
| `markdownAr` / `markdownEn` | `string` | Optional canonical Markdown projection (`<= 40,000` chars) for pure-Flutter `NexaryxMarkdown` rendering |
| `coverMediaId` | `string \| null` | References `/media/{mediaId}` |
| `coverUrls` | `map \| null` | Denormalized public Cloudinary URLs (`thumb400`, `card800`, `hero1200`, `altAr`, `altEn`) so mobile needs **zero extra reads** per post! |
| `galleryMediaIds` | `string[]` | `<= 10` image media IDs |
| `galleryItems` | `map[]` | Denormalized `{ mediaId, thumb400, full1200, altAr, altEn }` |
| `videoMediaId` | `string \| null` | Optional MP4/WebM media ID |
| `videoDelivery` | `map \| null` | Denormalized `{ posterUrl, streamUrl, durationSec, width, height }` |
| `categoryId` | `string` | Must match active `/categories/{categoryId}` |
| `tagIds` | `string[]` | `<= 10` valid tag IDs |
| `authorUid` | `string` | Server-set from creator ID token |
| `authorDisplayName` | `string` | Public editorial attribution (e.g., `"فريق CYBERELLE"` / `"CYBERELLE Editorial"`) — never exposes personal email |
| `status` | `enum` | `draft` \| `in_review` \| `scheduled` \| `published` \| `archived` |
| `visibility` | `enum` | `public` \| `internal` |
| `featured` | `bool` | Highlighted in Home carousel / top banner |
| `readingTimeMin` | `int` | Server-computed (`1..60`) |
| `seo` | `map` | `{ metaTitleAr, metaTitleEn, metaDescAr, metaDescEn, ogImageUrl }` |
| `scheduledAt` | `timestamp \| null` | Required when `status == 'scheduled'` (must be future UTC time) |
| `publishedAt` | `timestamp \| null` | Server-set on transition to `published` |
| `notificationSentAt` | `timestamp \| null` | Server-set once if admin dispatches push alert |
| `createdAt` | `timestamp` | Immutable server timestamp |
| `updatedAt` | `timestamp` | Server timestamp updated on every write |
| `updatedByUid` | `string` | Server-set from actor token |

> **Why Denormalize `coverUrls` / `galleryItems` / `videoDelivery` onto `posts`?** Mobile readers cannot read `/media` directly (keeping private/unverified media metadata hidden), and embedding public approved URLs cuts Firestore reads by **50–80%** per feed page!

### 2.2 `categories/{categoryId}`
Seeded idempotently with the 10 approved bilingual categories (editable & extensible):

| Initial Slug | Arabic Name | English Name |
| --- | --- | --- |
| `digital-safety` | الأمان الرقمي | Digital Safety |
| `cybersecurity-awareness` | التوعية بالأمن السيبراني | Cybersecurity Awareness |
| `privacy-protection` | حماية الخصوصية | Privacy Protection |
| `social-media-safety` | أمان منصات التواصل | Social Media Safety |
| `online-fraud` | الاحتيال الإلكتروني | Online Fraud |
| `phishing-awareness` | التوعية بالتصيد الاحتيالي | Phishing Awareness |
| `account-protection` | حماية الحسابات | Account Protection |
| `ai-safety` | أمان الذكاء الاصطناعي | Artificial Intelligence Safety |
| `real-stories` | قصص سيبرانية واقعية | Real Cybersecurity Stories |
| `security-alerts` | تنبيهات أمنية مهمة | Important Security Alerts |

Fields: `schemaVersion (1)`, `slug`, `nameAr`, `nameEn`, `descriptionAr`, `descriptionEn`, `iconKey`, `accentColorKey`, `sortOrder (int)`, `active (bool)`, `postCount (int, server-maintained)`, `createdAt`, `updatedAt`.

### 2.3 `tags/{tagId}`
Fields: `schemaVersion (1)`, `slug`, `nameAr`, `nameEn`, `active (bool)`, `postCount (int, server-maintained)`, `createdAt`, `updatedAt`.

### 2.4 `media/{mediaId}` *(Staff-Read Only, Backend-Write Only)*
Fields: `schemaVersion (1)`, `cloudinaryPublicId`, `resourceType` (`image | video`), `format` (`jpg | png | webp | avif | mp4 | webm`), `mimeType`, `bytes (int)`, `width (int)`, `height (int)`, `durationSec (number | null)`, `secureUrl` (`https://res.cloudinary.com/un4xuu8y/...`), `deliveryUrls` (`thumb400`, `card800`, `hero1200`, `posterUrl`, `streamUrl`), `folder` (`cyberelle/...`), `altAr`, `altEn`, `status` (`ready | deleting | cleanup_pending | deleted`), `referencedByPostIds (string[])`, `referenceCount (int)`, `uploadedByUid`, `createdAt`, `updatedAt`, `deletedAt`.

### 2.5 `media_upload_tickets/{ticketId}` *(Backend-Only)*
Single-use short-lived authorization ticket: `actorUid`, `resourceType`, `expectedMimeType`, `declaredBytes`, `folder`, `uploadPreset` (`cyberelle_media`), `status` (`pending | consumed | expired | rejected`), `expiresAt` (`createdAt + 10 min`), `consumedMediaId`, `createdAt`.

### 2.6 `notifications/{notificationId}` *(Admin-Read, Backend-Write)*
Fields: `schemaVersion (1)`, `type` (`new_post | security_alert | featured_content | announcement`), `titleAr`, `titleEn`, `bodyAr`, `bodyEn`, `targetPostId (string | null)`, `topic` (`posts_ar | posts_en | security_alerts_ar | security_alerts_en`), `status` (`draft | queued | sent | failed`), `idempotencyKey (string, unique)`, `sentByUid`, `sentAt`, `fcmMessageId`, `errorMessage`, `createdAt`.

### 2.7 `admin_roles/{uid}` *(Own-Read / SuperAdmin-Read, Backend-Write)*
Fields: `schemaVersion (1)`, `uid`, `role` (`editor | admin | super_admin`), `active (bool)`, `displayName`, `assignedByUid`, `createdAt`, `updatedAt`, `revokedAt (timestamp | null)`.  
*(Zero email duplication if not needed, zero passwords, zero secrets.)*

### 2.8 `admin_activity_logs/{logId}` *(Append-Only Audit Trail)*
Fields: `schemaVersion (1)`, `actorUid`, `actorRole`, `action` (e.g., `post.publish`, `media.upload`, `media.delete`, `role.grant`, `notification.send`), `targetType`, `targetId`, `summary` (`<= 240` chars), `diffKeys (string[])`, `createdAt`.

### 2.9 `publishing_jobs/{jobId}` *(Backend-Only / Admin-Read)*
Fields: `schemaVersion (1)`, `jobType` (`scheduled_publish | media_cleanup | notification_dispatch | counter_reconcile`), `targetId`, `status` (`pending | running | completed | failed`), `runAt`, `attempts (int)`, `maxAttempts (int, default 5)`, `lastError`, `idempotencyKey`, `createdAt`, `updatedAt`.

### 2.10 `platform_settings/public` & `platform_settings/admin`
- `public`: `{ publishingEnabled: bool, featuredPostLimit: int, maintenanceBannerAr: string | null, maintenanceBannerEn: string | null, updatedAt }`
- `admin`: `{ maxImageBytes: 8388608, maxImageMegapixels: 25, maxVideoBytes: 52428800, maxVideoDurationSec: 180, allowedImageMimes: [...], allowedVideoMimes: [...], cloudinaryWarnPercent: 70, updatedAt, updatedByUid }`

---

## 3. Content Lifecycle State Machine

```mermaid
stateDiagram-v2
    [*] --> draft: Create Post
    draft --> in_review: Submit (Editor / Admin)
    in_review --> draft: Request Changes (Admin)
    draft --> scheduled: Schedule (Admin+)
    in_review --> scheduled: Approve & Schedule (Admin+)
    draft --> published: Publish Now (Admin+)
    in_review --> published: Approve & Publish (Admin+)
    scheduled --> published: Cron / Publish Now (System / Admin+)
    scheduled --> draft: Cancel Schedule (Admin+)
    published --> draft: Unpublish (Admin+)
    published --> archived: Archive (Admin+)
    draft --> archived: Archive (Admin+)
    in_review --> archived: Archive (Admin+)
    archived --> draft: Restore (Admin+)
    archived --> [*]: Permanent Delete (Admin+)
```

**Transition Invariants:**
- Only `published` + `visibility == 'public'` + `publishedAt <= request.time` is visible to mobile users.
- Permanent deletion is permitted **only from `archived`** (prevents accidental deletion of live posts) and automatically decrements `media.referencedByPostIds` and category/tag `postCount`.
- Moving a post from `published → draft` or `archived` decrements `postCount` atomically inside a Firestore transaction.

---

## 4. Required Composite Indexes (`firestore.indexes.json` — Added in M2)

| Collection | Indexed Fields | Query Purpose |
| --- | --- | --- |
| `posts` | `status ASC`, `visibility ASC`, `publishedAt DESC` | Mobile paginated latest feed |
| `posts` | `status ASC`, `visibility ASC`, `categoryId ASC`, `publishedAt DESC` | Mobile category-filtered feed |
| `posts` | `status ASC`, `visibility ASC`, `featured ASC`, `publishedAt DESC` | Mobile Home featured posts |
| `posts` | `status ASC`, `visibility ASC`, `tagIds CONTAINS`, `publishedAt DESC` | Mobile tag-filtered feed |
| `posts` | `status ASC`, `scheduledAt ASC` | Scheduled publishing cron query |
| `posts` | `status ASC`, `updatedAt DESC` | Admin portal status filter + sort |
| `posts` | `categoryId ASC`, `updatedAt DESC` | Admin category filter |
| `media` | `status ASC`, `resourceType ASC`, `createdAt DESC` | Media library grid filtering |
| `admin_activity_logs` | `actorUid ASC`, `createdAt DESC` | Editor own-activity filter |
| `admin_activity_logs` | `targetType ASC`, `createdAt DESC` | Admin audit filtering |
| `publishing_jobs` | `status ASC`, `runAt ASC` | Retry/scheduler job polling |

---

## 5. Free-Tier Quota Budget (`50,000` reads / `20,000` writes per day)

- **Mobile Home:** Fetches at most `5` featured/latest posts (`limit(5)`) cached locally in Firestore 25 MiB persistence → `~0–5` reads per cold session.
- **Mobile Feed Page:** `limit(15)` with cursor pagination → `~15` reads per page scroll (never downloads the whole collection!).
- **Categories & Tags:** Small list (`<= 30` docs), cached in memory & refreshed at most every `30 min`.
- **Example Scale:** Even at **1,000 DAU** refreshing Home + 1 feed page once/day with offline caching, total reads stay well under **`20,000 / day` (< 40% of the free quota)**; writes occur only on editorial actions and rare bookmark toggles (< 1% of free quota).
