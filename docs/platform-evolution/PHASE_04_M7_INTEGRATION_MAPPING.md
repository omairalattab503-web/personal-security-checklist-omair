# CYBERELLE — Phase 04 / M7
## Mobile Integration Mapping & Legacy Coexistence Specification

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Base Commit:** `8bb3f3f233c7a8bffe1ce317d97214e853469820`  
**Firebase Project:** `cyberelle-security` (Spark — Free, region `me-central1` Doha)  
**Cloudinary Account:** `un4xuu8y` (signed preset `cyberelle_media`)

---

## 1. Existing Mobile Models vs. M5/M3/M6 Backend Schemas

| Existing Mobile Model / Service | Backend Source / Schema | Integration Strategy | Notes / Differences |
| --- | --- | --- | --- |
| `NexaryxBundle` (`assets/data/nexaryx_bundle.json`) — 12 `SecuritySection`, 258 `ChecklistItem`, 5 `GuideArticle` | `/posts/{postId}` (`contentType: 'article' | 'security_alert'`) | **Additive coexistence** — local bundle stays intact in `ContentRepository`; dynamic posts live in `mobile/lib/features/publishing/`. | Zero overwrite or deletion of local lessons/guides. Dynamic articles display alongside offline guides in `ArticlesScreen` and full feed in `PostsFeedScreen`. |
| `CyberStory` (`assets/data/cybersecurity_stories.json`) — 9 curated stories with bundled artwork | `/posts/{postId}` (`contentType: 'story'`) | **Additive coexistence** — curated stories keep their local illustrations & quizzes untouched. | Dynamic stories deduplicated by `id` / `slug` against local `CyberStory.id` list; displayed under a dedicated "Published Stories" section when present. |
| `ProgressRepository` (`nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_read_stories_v1`) | `/users/{uid}/private/learning` (Phase 02) | **Unchanged** — existing lesson/guide/story progress & bookmarks stay in their exact keys & schema. | Legacy bookmark keys (`item:*`, `article:*`, `story:*`) remain untouched. |
| *(New in M7)* Post bookmarks | `/users/{uid}/private/post_bookmarks` (`{schemaVersion: 1, postIds: string[] (<=300), updatedAt}`) | **New `PostBookmarksRepository`** using `nx_post_bookmarks_v1` scoped via `AccountScopeManager`. | Matches `firestore.rules` Phase 04 M2 schema verbatim; deleted atomically in `FirestoreUserRepository.deleteAllUserDocuments`. |
| `ThreatIntelligenceRepository` / `SecurityNotificationCenterScreen` | `/posts` (`contentType: 'security_alert'`) | Security alerts are surfaced in `PostsFeedScreen` & `HomeLatestPostsSection` with severity badges (`info`, `warning`, `critical`). | Existing Threat Radar stays untouched and functional offline. |
| `NexaryxMarkdown` | `PostDocument.blocksAr/En` + `markdownAr/En` | `PostContentBlocksView` renders all 9 structured block types natively and delegates paragraph inline formatting to `NexaryxMarkdown`. | Zero raw HTML rendering; HTML/script tags stripped defensively before display. |
| `LinkLauncher` | `link_card` block URLs, video fallback | Reuses `LinkLauncher.isSafeExternalUrl` and `LinkLauncher.openExternal` (`https`/`http`/`mailto` only). | Rejects `javascript:`, `data:`, `file:`, credentials in URL, control chars. |
| *(New in M7)* Public Cloudinary delivery | `PostCoverUrls`, `PostGalleryItem`, `PostVideoDelivery` | `CloudinaryUrlPolicy` pins `https://res.cloudinary.com/un4xuu8y/` and selects `thumb400` / `card800` / `hero1200`. | Never downloads full-resolution originals unnecessarily. |
| *(New in M7)* Private Cloudinary media | Callable `getPrivateMediaUrl` (M3/M6) | `CloudFunctionsPrivateMediaGateway` calls HTTPS callable protocol with Bearer ID token (+ App Check when available). | In-memory-only TTL cache (10 min, max 40 entries). Cleared on logout; never persisted to disk or logged. |
| `BackupCodec` v1/v2 (`user_state.dart`) | N/A (local export) | **Unchanged** — existing v1/v2 backups continue to work identically. | Zero breaking change to backup codec. |
| Tier 1 (`basirah/`, `protection/`, `core/security/`) | **Forbidden** | **Hard import boundary preserved** — Tier 1 modules never import `features/publishing/` or Firebase. | Enforced by `phase02_auth_privacy_test.dart` and M7 regression checks. |

---

## 2. Incompatible / Stripped Fields (Defense-in-Depth)

The following server/editorial fields on `/posts/{postId}` are **never read, stored, cached, or displayed** in Flutter:

- `lastReviewNote`
- `authorUid`
- `updatedByUid`
- `scheduledAt`
- `notificationSentAt`
- `currentVersion`

Client-side `PublishedPost.tryFromMap()` additionally rejects any document where:
- `status != 'published'`
- `visibility != 'public'`
- `publishedAt` is missing/invalid
- `publishedAt` is more than 2 minutes in the future relative to device UTC clock (clock-skew tolerance)

Note: Client filtering is strictly **defense-in-depth**. The authoritative security boundary is `firestore.rules` (which denies client reads of drafts, `in_review`, `scheduled`, `archived`, and `internal` posts) and Admin SDK backend enforcement.

---

## 3. Firestore Query & Index Mapping

| Query | Filter Clauses | Order / Cursor | Index in `firestore.indexes.json` |
| --- | --- | --- | --- |
| Public feed (all) | `status == 'published'`, `visibility == 'public'` | `publishedAt DESC`, `limit(15)` | Existing index #1 |
| By category | `status == 'published'`, `visibility == 'public'`, `categoryId == id` | `publishedAt DESC`, `limit(15)` | Existing index #2 |
| Featured posts | `status == 'published'`, `visibility == 'public'`, `featured == true` | `publishedAt DESC`, `limit(n)` | Existing index #3 |
| By tag | `status == 'published'`, `visibility == 'public'`, `tagIds array-contains id` | `publishedAt DESC`, `limit(15)` | Existing index #4 |
| By contentType | `status == 'published'`, `visibility == 'public'`, `contentType == type` | `publishedAt DESC`, `limit(15)` | **Added in M7** |
| Active categories | `active == true` | Sorted client-side by `sortOrder` | Single-field auto index |
| Active tags | `active == true` | Sorted client-side by name | Single-field auto index |
| Public settings | `doc('platform_settings/public').get()` | Single doc read (no `list`) | N/A |

---

## 4. Minimal Dependency Justification

| Package | Added in M7? | Reason | Security / Manifest Impact |
| --- | :---: | --- | --- |
| `video_player: ^2.9.2` | **Yes (only new package)** | Native in-app MP4/WebM playback for published Cloudinary videos, lazy-loaded after user taps Play on poster frame. | Zero `REQUEST_INSTALL_PACKAGES` and zero `FileProvider` manifest additions; Play AAB security gate verified in CI. |
| `http` *(existing)* | No | Reused for Firebase Callable HTTPS wire protocol (`getPrivateMediaUrl`) with `followRedirects = false`, bounded response size, and timeout. | Already approved in Phase 00.1. |
| `cloud_firestore` *(existing)* | No | Reused from existing `FirebaseBootstrap.initialize()` (25 MiB offline persistence cap). | Zero duplicate Firebase init or new plugin. |
| `shared_preferences` *(existing)* | No | Bounded local cache (`max 30` public posts, zero private signed URLs) and account-scoped `post_bookmarks`. | Already approved. |
| Share action | No (`share_plus` NOT added) | Uses Flutter `Clipboard` + safe `LinkLauncher` bottom sheet to avoid extra `FileProvider` manifest entries that conflict with Play AAB hardening. | Zero new native permissions/providers. |
| Image caching | No (`cached_network_image` NOT added) | Uses Flutter's built-in bounded `ImageCache` + `ResizeImage`/`cacheWidth` + strict `CloudinaryUrlPolicy` breakpoint selection (`w_400`, `w_800`, `w_1200`). | Keeps binary lean and avoids extra transitive `sqflite` / `path_provider` surface. |
