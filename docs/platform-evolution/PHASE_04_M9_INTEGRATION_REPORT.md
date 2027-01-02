# CYBERELLE — Phase 04 / M9 Integration Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Mode:** Firebase Emulator Suite + Deterministic Mocks (Spark — Free; zero live production writes)  

---

## 1. End-to-End Platform Flows Verified

### Flow 1 — Editorial Publishing Pipeline
`Admin Portal -> Firebase Auth (verified email + claim) -> Cloud Functions v2 -> /posts (staff-only) -> /public_posts (sanitized) -> Flutter Mobile`
- **Verified Steps (Emulator `m9_security_integration.emulator.test.ts` + `m5` + `m8`):**
  1. Seed 10 bilingual categories idempotently.
  2. Editor creates `draft` (`posts/{id}` + `posts/{id}/editorial/meta` + `versions/v0001`). `/public_posts/{id}` does **not** exist.
  3. Editor submits `in_review` (cannot publish/schedule/archive).
  4. Admin schedules with timezone offset (`+03:00` normalized to UTC). `/public_posts/{id}` remains **absent**.
  5. Scheduler runs at `scheduledAt - 1ms` → 0 promoted; runs at `scheduledAt + 4 min` → atomically promotes `/posts/{id}` and writes sanitized `/public_posts/{id}` (`publishedAt <= nowMs`).
  6. Visibility toggled to `internal` → `/public_posts/{id}` removed immediately; restored to `public` → re-projected.
  7. Archived & permanently deleted → `/public_posts/{id}`, `versions/*`, `editorial/meta`, and job doc removed atomically.
- **Mobile Contract Alignment:**
  - `FirestorePublishingRepository` strictly queries `public_posts` with `status == 'published'` and `visibility == 'public'`.
  - All 5 composite indexes for `public_posts` declared in `firestore.indexes.json` (`status+visibility+publishedAt`, `+categoryId`, `+featured`, `+tagIds arrayContains`, `+contentType`).
  - Existing 258 offline lessons, 5 guides, and 9 stories preserved with deterministic story deduplication.

### Flow 2 — Secure Cloudinary Media Pipeline
`Admin Portal -> createMediaUploadTicket -> Cloudinary (un4xuu8y / cyberelle_media) -> finalizeMediaUpload -> /media -> Post Cover/Video/Gallery -> Flutter Display`
- **Verified Steps (`m3` + `m6` + `m9` Emulator):**
  - Signed ticket locks `expectedPublicId` (`cyberelle_<24 hex>`), `asset_folder: cyberelle/<visibility>/<type>s`, `overwrite: 'false'`, 10-min TTL.
  - `finalizeMediaUpload` verifies SHA-1 response signature (constant-time), fetches authoritative metadata, rejects & destroys spoofed MIME / oversized / high-MP / long-duration assets.
  - Public assets expose strictly 3 locked breakpoints (`thumb400`, `card800`, `hero1200`) / video (`posterUrl`, `streamUrl`).
  - Private assets strip `deliveryUrls` & `secureUrl` unconditionally and mint expiring Free-Plan `private_download_url` (`+15 min`) only via authenticated staff callable `getPrivateMediaUrl`.
  - Deletion is blocked (`failed-precondition`) while referenced by any post; succeeds via two-phase delete once unreferenced; transient Cloudinary errors queue unified `media_cleanup` retry jobs.

### Flow 3 — Smart Notification & Safe Deep-Link Pipeline
`Admin Portal -> saveNotificationDraft / dispatchNotification -> Dual-Scope Rate Limit + Idempotency Tx -> FCM Topic -> /public_notifications -> Flutter Inbox -> Safe Deep Link`
- **Verified Steps (`m8` + `m9` Emulator + Flutter tests):**
  - Language-aware topics (`posts_ar/en`, `security_alerts_ar/en`, `announcements_ar/en`); zero gender or PII fields.
  - Unpublished or future-dated target posts rejected (`failed-precondition`).
  - Atomic idempotency (`/notification_idempotency/{hash}`) + rolling 60m platform & per-admin rate limits (`/notification_rate_limits/*`).
  - Partial topic failure queues unified `publishing_jobs` record (`jobType: 'notification_dispatch'`, `targetId`, `runAt`, `maxAttempts: 5`).
  - Transactional retry sends **only** failed topics at most once.
  - Mobile `NotificationController` loads prefs without launch-time permission prompts, queues deep links behind Cyber Guardian lock, discards stale `refreshInbox()` responses across account switches (`_scopeEpoch`), and validates routes strictly via `parseCyberelleNotificationRoute`.

### Flow 4 — Governance, RBAC, Audit & Settings
- Dual-layer RBAC (`email_verified` + `cyberelleRole` claim + live `/admin_roles/{uid}.active`).
- Self-revocation and last-2 `super_admin` concurrent revocation race verified safely (1 active `super_admin` preserved).
- `role.assign` properly classified as `warning` severity in `admin_activity_logs`; editor reads scoped strictly to own `actorUid`.
- Platform kill-switches (`publishingEnabled`, `schedulingEnabled`, `notificationsEnabled`) enforced server-side in Cloud Functions v2.

---

## 2. Live Integrations Classified as `BLOCKED BY OWNER ACTION`
| Integration | Current Tested Mode | Blocker |
| --- | --- | --- |
| Cloud Functions v2 & Scheduler deployment | Local Emulator + unit tests | Firebase Blaze billing not enabled (owner-held decision) |
| Live Firestore rules & 27 composite indexes | Local Emulator (`18/18` rules) | Awaiting controlled M10 deploy approval |
| Admin Portal Hosting (`cyberelle-admin.web.app`) | Local Vite build + headless Chrome | Awaiting controlled M10 deploy approval |
| Live Cloudinary signed uploads & usage API | Deterministic `MockCloudinaryClient` | `CLOUDINARY_API_KEY` / `CLOUDINARY_API_SECRET` not yet in Secret Manager |
| Live FCM broadcasts (Android & iOS APNs) | `MockFcmTransport` | Blaze upgrade + Apple `.p8` APNs key required |
| App Check enforcement | Monitoring mode (`enforceAppCheck: false`) | Requires `firebaseappcheck.googleapis.com` + 14-day device telemetry |
