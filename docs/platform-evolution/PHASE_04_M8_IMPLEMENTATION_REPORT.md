# CYBERELLE — Phase 04 / M8 Implementation Report

**Milestone:** Phase 04 / M8 — Smart Notifications, Administration & Platform Governance  
**Project:** CYBERELLE (`nexaryx_security` — Android `com.nexaryx.nexaryx_security`, iOS `com.nexaryx.nexaryxSecurity`)  
**Identity:** **م. عمير العطاب**  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Implementation Commits:**
- `4a0ebc4188526a5608fe610dc226745b98d3c88a` — M8 backend, rules, indexes, Admin Portal governance console, 10 portal screenshots, mobile FCM/inbox/settings/deep-link foundation
- `a7e867e3ac058aa5dc9a66c3cc42f60fa3533983` — Dart analyzer fixes + `PHASE_04_M8_NOTIFICATION_ARCHITECTURE.md`
- `172ed7e7b1fa4672898404fbe24d508509adfeb7` — M8 test synchronous bundle loading & teardown ordering
- `6679dbf9312cb14ced1a223bae6aed11aa8b6e40` — M8 screenshot `setUpAll` font & `MaterialIcons` loading

**Firebase Project:** `cyberelle-security` (`573531028027`, region `me-central1` Doha)  
**Billing Plan:** **Spark (Free)** — unchanged. No live deploys, Blaze upgrades, live FCM pushes, or release publications performed.

---

## 1. Delivered Scope

### A. Backend Cloud Functions v2, Rules & Indexes (`functions/`, `firestore.rules`, `firestore.indexes.json`)
- **FCM Transport & Notification Governance** ([fcmClient.ts](file:///e:/personal-security-checklist-omair/functions/src/notifications/fcmClient.ts), [service.ts](file:///e:/personal-security-checklist-omair/functions/src/notifications/service.ts)):
  - Exported `listNotifications`, `saveNotificationDraft`, `dispatchNotification`, `retryNotificationDispatch` (all `admin` / `super_admin` only).
  - Supports `new_post`, `security_alert`, `featured_content`, `educational_update`, and `announcement` across approved public topics (`posts_ar`/`posts_en`, `security_alerts_ar`/`security_alerts_en`, `announcements_ar`/`announcements_en`).
  - Atomic idempotency deduplication (`/notification_idempotency/{sha256}`), durable Firestore hourly rate limit (`maxNotificationsPerHour`, hard cap 20/hr), kill-switch enforcement, published+public target-post verification, honest topic-level status (`draft`/`queued`/`accepted`/`partial_failure`/`failed`), partial-failure retry limited to `failedTopics`, and strictly non-PII `/public_notifications/{id}` inbox mirror.
- **Public Post Projection Hardening** (`posts.ts`, `scheduler.ts`):
  - Moved `authorUid`, `updatedByUid`, `lastReviewNote`, and `notificationSentAt` out of publicly readable `/posts/{postId}` into confidential staff-only `/posts/{postId}/editorial/meta`.
- **Cloudinary Replay & Expiring Private URL Hardening** (`cloudinary/signing.ts`, `cloudinary/service.ts`, `admin-portal/src/services/mediaUpload.ts`):
  - Locked server-generated random `expectedPublicId` (`cyberelle_<24 hex>`) inside `signedParams` + `overwrite: 'false'`, verified on `finalizeMediaUpload`.
  - Defaulted `getPrivateMediaUrl` to Cloudinary Free-Plan `private_download_url` (`https://api.cloudinary.com/v1_1/un4xuu8y/<type>/download`) with server-enforced `expires_at` (`+15 min`, `timestamp <= expires_at`).
- **Staff Directory & Audit Logs** (`auth/rbac.ts`, `audit/query.ts`):
  - Added self-revocation block (`targetUid === actor.uid`) in `revokeAdminRoleService` and `listStaffDirectoryService` (`super_admin` only, zero PII, enriched with `lastActivityAt`).
  - Exported `listActivityLogs` (editor sees own `actorUid` only; admin+ sees all with category, date range, severity derivation, and cursor pagination `<= 50`).
- **Platform Settings** (`services/platform.ts`, `index.ts`):
  - Exported `getPlatformSettings` and expanded `updatePlatformSettings` with `schedulingEnabled`, `notificationsEnabled`, `enabledNotificationCategories`, and `maxNotificationsPerHour` (all enforced server-side with hard Zod bounds).
- **Firestore Rules & Composite Indexes**:
  - Updated `firestore.rules` (authored via `firestore-rules-author`): split `/posts/{postId}` `allow get` (`publishedAt is timestamp`) vs `allow list` (static query analyzer compatibility), added staff-only `/posts/{postId}/editorial/{metaDoc}`, and added read-only `/public_notifications/{notificationId}` when `published == true`.
  - Added 4 composite indexes in `firestore.indexes.json` (`notifications`, `public_notifications`, `admin_activity_logs`).

### B. Admin Portal Governance Console (`admin-portal/`)
- Replaced all 4 M8 placeholder routes in `App.tsx` and removed `milestoneBadge: 'M8'` in `app/navigation.ts`:
  - **Notification Center** (`features/notifications/{NotificationsPage,NotificationComposerModal,MobileNotificationPreview}.tsx`): honest status KPIs, filters, bilingual composer, live AR/EN phone preview with deep-link & topic badges, explicit confirmation modal, partial-failure retry, and "Send Notification" action from published public posts in `PostsPage.tsx` and `PostEditorPage.tsx`.
  - **Users & Permissions** (`features/users-roles/{UsersRolesPage,RoleManagementDialog}.tsx`): `super_admin` dual-layer RBAC console with self-revocation & last-super-admin UI guards (mirroring backend transaction guards).
  - **Audit Log Center** (`features/activity-logs/ActivityLogsPage.tsx`): immutable log browser with category/date/search filters, severity badges, and expandable `diffKeys`/target inspection.
  - **Platform Settings** (`features/settings/SettingsPage.tsx`): read-only environment card, native `<input type="checkbox" role="switch">` operational toggles with confirmation on kill-switches, notification limits/categories, and Cloudinary Free-Plan media caps.

### C. Flutter Mobile Integration (`mobile/`)
- Added `firebase_messaging: ^16.7.0` (compatible with `firebase_core: ^4.15.2`); preserved `video_player: ^2.9.2` and `video_player_avfoundation: '>=2.9.0 <2.12.0'`.
- Created `mobile/lib/features/notifications/`:
  - `notification_models.dart`, `push_messaging_gateway.dart`, `notification_inbox_repository.dart`, `notification_controller.dart`, `notification_scope.dart`, `notification_settings_screen.dart`, `notification_inbox_screen.dart`.
- Added bilingual `m8*` strings (zero emojis — native Material icons only) in `mobile/lib/core/l10n/app_strings.dart`.
- Wired cleanly into `main.dart`, `app.dart` (`NotificationScope` outside `MaterialApp` rebuild listener), `account_coordinator.dart` (scope-isolated reload on sign-in/logout/delete), `settings_screen.dart` (Smart Notifications card), and `app_shell.dart` (language topic sync, foreground banner when unlocked, and Cyber Guardian lock-gated `cyberelle://` deep-link routing).

---

## 2. Preserved Boundaries & Unchanged Refs
- `master` / `origin/master`: untouched at `936b7fb913304df6a7981aedccaf2cef10e7f2a7`
- `mobile-v1.0.53`: untouched
- All 20 themes, CYBERELLE logo/branding, 258+ local lessons, 5 guides, 9 stories, BASIRAH AI, Cyber Guardian, and Tier 1 local privacy isolation preserved identically.
- Live Cloud Functions deployment, Secret Manager values, Firestore live rules/indexes deploy, Cloudinary live API calls, live FCM sends, iOS APNs key upload, and `cyberelle-admin.web.app` Hosting remain **BLOCKED BY BILLING / OWNER ACTION REQUIRED** (Spark plan untouched).

---

## 3. Related M8 Documents
- [PHASE_04_M8_NOTIFICATION_ARCHITECTURE.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M8_NOTIFICATION_ARCHITECTURE.md)
- [PHASE_04_M8_SECURITY_REPORT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M8_SECURITY_REPORT.md)
- [PHASE_04_M8_TEST_REPORT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M8_TEST_REPORT.md)
- [PHASE_04_M8_DESIGN_REVIEW.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M8_DESIGN_REVIEW.md)
