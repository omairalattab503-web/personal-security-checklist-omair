# CYBERELLE — Phase 04 / M9-A Repository & Architecture Audit Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Audit Starting HEAD:** `d907eb58244a6a75c7934c82a8d5a81c1709ef65`  
**Untouched Production Baseline:** `origin/master` @ `936b7fb913304df6a7981aedccaf2cef10e7f2a7` · Tag `mobile-v1.0.53`  
**Firebase Project:** `cyberelle-security` (Project Number `573531028027`, region `me-central1` Doha)  
**Firebase Billing Plan:** Spark (Free) — no billing changes, no live deploys, no live broadcasts  
**Cloudinary:** Cloud `un4xuu8y` · Signed preset `cyberelle_media` (Free Plan, 25 credits/month)  
**Admin Portal Target:** `cyberelle-admin` (`admin-portal/dist`)  

> This report was produced from a direct, read-only inspection of the actual repository **prior** to any M9 code modifications. Findings will be reconciled with final remediation statuses in M9-G.

---

## 1. Repository & Working-Tree Baseline

| Check | Verified Value |
| --- | --- |
| Current branch | `feat/phase04-dynamic-publishing-admin` (tracking `origin/feat/phase04-dynamic-publishing-admin`) |
| Starting HEAD | `d907eb58244a6a75c7934c82a8d5a81c1709ef65` (`docs(phase04-m8): add M8 verification reports and 8 rendered mobile screenshots`) |
| Working tree | Clean (zero uncommitted or untracked changes) |
| `origin/master` | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (untouched) |
| Production tag `mobile-v1.0.53` | Present and untouched |
| GitHub Actions workflows | `firebase-backend.yml`, `admin-portal.yml`, `mobile.yml` (plus repo maintenance workflows) |
| M8 Baseline Tests (documented) | Backend: `32/32` unit, `15/15` Emulator, `18/18` Rules · Portal: `26/26` Vitest, `0` TS errors · Flutter: `196/196`, `0` analyzer errors/warnings, `72.0%` LCOV |

---

## 2. Architecture & Component Inventory

### 2.1 Firebase Cloud Functions v2 (`functions/src/` — 19 files)
- **Entrypoint:** `index.ts` (region `me-central1`, `maxInstances: 5`, secrets `CLOUDINARY_API_KEY` & `CLOUDINARY_API_SECRET`, `enforceAppCheck: false` in monitoring mode).
- **Auth & RBAC:** `auth/rbac.ts` (dual-layer check: `email_verified === true` + custom claim `cyberelleRole` + live `/admin_roles/{uid}.active == true && role == claim`).
- **Audit Logging:** `audit/log.ts` (recursive secret redaction, control-char stripping), `audit/query.ts` (severity derivation, editor own-only filter).
- **Cloudinary Integration:** `cloudinary/client.ts`, `cloudinary/signing.ts` (SHA-1 signing, constant-time verification, Free-Plan `private_download_url` with `expires_at`), `cloudinary/service.ts` (tickets, finalize, delete, retry cleanup, 60-min usage cache), `cloudinary/library.ts` (paginated library, metadata updates, bulk delete reusing M3).
- **Publishing & Scheduler:** `publishing/posts.ts`, `publishing/scheduler.ts`, `publishing/taxonomy.ts`, `publishing/transitions.ts`, `publishing/markdown.ts`.
- **Notifications:** `notifications/fcmClient.ts`, `notifications/service.ts`.
- **Shared Services:** `services/platform.ts`, `services/rateLimit.ts`, `types/models.ts`, `validation/schemas.ts`.
- **Test Suites:** 5 unit suites + 5 Emulator suites (`m2`, `m3`, `m5`, `m6`, `m8`).

### 2.2 Firestore Rules & Indexes
- `firestore.rules` (547 lines): Preserves all Phase 02 `/users/{uid}` and private subcollection rules; root default-deny; dual-layer RBAC helpers; backend-only writes on editorial/admin collections.
- `firestore.indexes.json` (193 lines): 22 composite indexes covering `posts` (10), `media` (5), `admin_activity_logs` (3), `publishing_jobs` (1), `notifications` (2), `public_notifications` (1).
- Rules Tests: `firebase/rules-tests/firestore.rules.test.mjs` (658 lines).

### 2.3 Admin Portal (`admin-portal/src/` — React 19 + TypeScript + Vite)
- Shell & Providers: `App.tsx`, `app/AdminLayout.tsx`, `app/AuthContext.tsx` (30-min idle lock + server-side `getAdminProfile()`), `app/ThemeContext.tsx`, `app/navigation.ts`, `i18n/{ar,en,I18nContext}`.
- Design System: `tokens.css`, `global.css`, `ConfirmDialog.tsx`, `CyberelleLogo.tsx`, `DataTable.tsx`, `States.tsx`, `ToastRegion.tsx`.
- Features: `auth`, `dashboard`, `posts`, `categories`, `tags`, `media`, `notifications`, `users-roles`, `activity-logs`, `settings`, plus unused `placeholders/MilestonePlaceholderPage.tsx`.
- Services: `firebase.ts`, `mediaUpload.ts`, `portalBackend.ts`.
- Baseline Vite Build (`npm --prefix admin-portal run build`, **6.16 s**):
  - `dist/index.html`: `0.65 kB` (`0.36 kB` gzip)
  - `dist/assets/index-DQqPDAgj.css`: `37.19 kB` (`7.04 kB` gzip)
  - `dist/assets/react-vendor-B0gXzESK.js`: `50.99 kB` (`18.04 kB` gzip)
  - `dist/assets/index-CCrbtTNX.js`: **`474.64 kB`** (`130.81 kB` gzip) — all route pages bundled eagerly
  - `dist/assets/firebase-DT59JIeD.js`: **`559.21 kB`** (`168.42 kB` gzip) — **triggers Vite `>500 kB` chunk warning**

### 2.4 Flutter Mobile App (`mobile/lib/`)
- Bootstrap & Root: `main.dart`, `app.dart` (`NexaryxApp` rebuild-scoped strictly to `ThemeController`), `firebase_options.dart`, `core/firebase/firebase_bootstrap.dart`.
- Publishing (M7): `publishing_repository.dart` (currently queries raw `/posts`), `publishing_models.dart` (client-side defense-in-depth parser with `+2m` skew tolerance), `cloudinary_media_service.dart`, `dynamic_posts_controller.dart`, `post_bookmarks_repository.dart`, feed/detail/media widgets.
- Notifications (M8): `notification_controller.dart`, `notification_inbox_repository.dart`, `notification_models.dart`, `push_messaging_gateway.dart`, `notification_inbox_screen.dart`, `notification_settings_screen.dart`, contextual opt-in (no launch prompt).
- Scope & Account Isolation: `account_coordinator.dart` properly calls `reloadForAccountScope` on both `dynamicPostsController` and `notificationController` across sign-in, migration, logout, and account deletion.
- Existing Test Files: 27 files under `mobile/test/`.

### 2.5 Static Secret & XSS Sink Baseline Scan
- Scanned `mobile/lib/**/*.dart`, `admin-portal/src/**/*.{ts,tsx}`, and `functions/src/**/*.ts` for `CLOUDINARY_API_SECRET`, `BEGIN PRIVATE KEY`, `dangerouslySetInnerHTML`, `innerHTML`, `outerHTML`, `eval(`, `new Function`.
- **Result:** **0 active sinks or secrets found.** Only a comment in `admin-portal/src/services/mediaUpload.ts:162` (`* Never handles or expects CLOUDINARY_API_SECRET.`).

---

## 3. Verified Audit Findings (Pre-Remediation)

| ID | Severity | Area | Finding & Evidence | Planned M9 Resolution |
| --- | :---: | --- | --- | --- |
| **M9-AUD-01** | **High** | Security — Finding A (Rate Limiting) | `functions/src/notifications/service.ts` checks recent notification count via a **non-transactional** query (`notifications.where('dispatchedAt', '>=', oneHourAgo).get()`) **before** `db.runTransaction(...)`. Concurrent multi-admin requests can race past `maxNotificationsPerHour`. Additionally, M1 policy (`5/hr` in unused `RATE_LIMIT_RULES.sendNotification`) diverges from M8 (`maxNotificationsPerHour` default 5, hard cap 20 platform-wide). `retryNotificationDispatchService` also lacks a transactional claim guard against concurrent double-retry. | Reconcile M1 + M8 explicitly (platform default `5/hr`, super_admin configurable `1–20/hr`, per-admin cap `5/hr`), enforce **both** rolling 60-min windows atomically inside `db.runTransaction` via `/notification_rate_limits/{platform|admin_<uid>}`, add transactional claim in retry, and add concurrent race tests. |
| **M9-AUD-02** | **High** | Security — Finding B (Scheduled Posts) | `firestore.rules` exposes `/posts/{postId}` to public reads (`allow get` checks `publishedAt is timestamp`, **not** `publishedAt <= request.time`; `allow list` checks only `status` & `visibility` due to Firestore static query analyzer limitation). If a malformed or prematurely-stamped document ever had `status == 'published'` with a future `publishedAt`, Firestore rules would serve it to any user (relying solely on Flutter client filtering). | Introduce dedicated, backend-projected `/public_posts/{postId}` containing **only** sanitized public published posts with `publishedAt <= nowMs`. Lock `/posts/{postId}` strictly to `isEditorialStaff()`. Enforce `publishedAt <= request.time` on `/public_posts` `get`, update scheduler & all post mutations transactionally, add 5 composite indexes, point mobile to `/public_posts`, and verify all 7 test vectors in Emulator. |
| **M9-AUD-03** | Medium | Backend Consistency | `functions/src/notifications/service.ts` writes `publishing_jobs` docs with `type: 'notification_dispatch'` instead of `jobType: 'notification_dispatch'`, `targetId`, `runAt`, `maxAttempts` used by `posts.ts` and `cloudinary/service.ts`. | Align notification retry job schema with the unified `publishing_jobs` schema. |
| **M9-AUD-04** | Medium | Mobile Async Safety | `DynamicPostsController` (`refresh`/`loadMore`) and `NotificationController` (`refreshInbox` vs `reloadForAccountScope`) lack request-epoch guards; out-of-order responses can overwrite fresh filtered/scoped state. | Add `_fetchEpoch` / `_scopeEpoch` cancellation guards and regression tests. |
| **M9-AUD-05** | Medium | Portal Performance | Eager route imports in `admin-portal/src/App.tsx` produce `index-*.js` = `474.64 kB`; combined `firebase` chunk = `559.21 kB` (Vite `>500 kB` warning). | Lazy-load authenticated route pages with `React.lazy` + `Suspense`; split `firebase-core` and `firebase-firestore` chunks; record before/after measurements. |
| **M9-AUD-06** | Low | Audit Accuracy | `functions/src/audit/query.ts` checks `a.includes('role.set')` whereas `functions/src/auth/rbac.ts` emits `'role.assign'`, classifying role grants as `info` instead of `warning`. | Add `a.includes('role.assign')` to `'warning'` severity classification. |
| **M9-AUD-07** | Low | Dead Code / Metadata | `admin-portal/src/features/placeholders/MilestonePlaceholderPage.tsx` has zero source imports. `functions/src/index.ts` `healthCheck` still reports `phase: '04-m8'`. *(Note: `uploadTicketRequestSchema` and `notificationDraftSchema` are actively tested in `functions/test/m2_unit.test.ts` and are retained.)* | Delete unused `MilestonePlaceholderPage.tsx`; update `healthCheck` phase to `'04-m9'`. |
| **M9-AUD-08** | Low | Mobile Visual Polish | At `390px` Arabic, `NotificationInboxScreen` truncates `صندوق الإشعارات العامة` beside `تحديد الكل كمقروء`; `HomeScreen` categories row (`تصنيفات الأمان` + count + `استكشفي المكتبة`) can crowd on narrow screens. | Tighten AppBar/TextButton spacing and typography sizing without altering colors, labels, or brand identity; re-capture and inspect PNGs. |
| **M9-AUD-09** | Low | Rules Explicitness | `/notification_idempotency` and `/notification_rate_limits` rely on root default-deny instead of explicit deny match blocks. | Add explicit `allow read, write: if false;` match blocks for audit clarity. |

---

## 4. M9 Remediation Status Summary

| Finding | Severity | Status | Evidence |
| --- | :---: | :---: | --- |
| **M9-AUD-01 (Finding A)** | High | **RESOLVED** | Atomic dual-scope rolling 60m buckets at `/notification_rate_limits/{platform\|admin_<uid>}` inside `db.runTransaction` + transactional retry claim + reconciled M1/M8 constants (`5` default platform, `20` hard cap, `5` per-admin). Proven in `m9_security_integration.emulator.test.ts` (4-admin concurrent race, rolling window, replay, retry race). |
| **M9-AUD-02 (Finding B)** | High | **RESOLVED** | Dedicated `/public_posts/{postId}` projection synced atomically across `posts.ts` and `scheduler.ts`; raw `/posts/{postId}` locked strictly to `isEditorialStaff()`; `publishedAt is timestamp && publishedAt <= request.time` enforced on `/public_posts` `get`; 5 composite indexes added; mobile queries `public_posts`. Proven in `firestore.rules.test.mjs` (`18/18` PASS) + `m9_security_integration.emulator.test.ts`. |
| **M9-AUD-03** | Medium | **RESOLVED** | `notifications/service.ts` retry jobs unified to `jobType: 'notification_dispatch'`, `targetId`, `runAt`, `maxAttempts: 5`. |
| **M9-AUD-04** | Medium | **RESOLVED** | Added `_fetchEpoch` / `_scopeEpoch` cancellation guards in `DynamicPostsController` and `NotificationController` + regression tests. |
| **M9-AUD-05** | Medium | **RESOLVED** | Route-level `React.lazy` + `Suspense` in `admin-portal/src/App.tsx` and split `firebase-core` / `firebase-firestore` chunks; `index-*.js` dropped `474.64 kB -> 314.80 kB` (**−33.7%**) with zero Vite `>500 kB` warnings. |
| **M9-AUD-06** | Low | **RESOLVED** | `role.assign` added to `'warning'` severity in `functions/src/audit/query.ts` (verified in unit tests and `06-activity-logs-desktop-en.png`). |
| **M9-AUD-07** | Low | **RESOLVED** | Deleted unused `admin-portal/src/features/placeholders/MilestonePlaceholderPage.tsx`; updated `healthCheck` phase to `'04-m9'`. |
| **M9-AUD-08** | Low | **RESOLVED (CI-verifying)** | Tightened `NotificationInboxScreen` AppBar/TextButton and `HomeScreen` categories row for `390px` AR; also fixed Admin Portal `390px` grid overflow (`minmax(0, 1fr)` -> `{ inner: 390, scroll: 390 }`). |
| **M9-AUD-09** | Low | **RESOLVED** | Added explicit `allow read, write: if false;` match blocks for `/notification_idempotency/{keyHash}` and `/notification_rate_limits/{bucketId}`. |
| **M9-AUD-10** *(discovered in M9-C)* | Low | **RESOLVED** | `postTransitionSchema.scheduledAtIso` changed from `z.string().datetime()` to `z.string().datetime({ offset: true })` so ISO-8601 timestamps with timezone offsets (e.g. `+03:00`) validate and normalize cleanly to UTC. |

---

## 5. Non-Negotiable Preservation Checklist
- **CYBERELLE Brand & Assets:** Unchanged (name, logo, icon, mascot, approved gradients, fonts, onboarding, 20 themes).
- **Tier 1 Privacy Isolation:** BASIRAH AI conversations, Gemini API keys, Cyber SOS notes, trusted contacts, and encryption keys remain strictly device-only with zero publishing/notification imports.
- **Billing & Production:** `cyberelle-security` remains on **Spark (Free)**; zero production rules, functions, indexes, Hosting, secrets, or FCM broadcasts executed.
- **Git Safety:** Work isolated to `feat/phase04-dynamic-publishing-admin`; `origin/master` and `mobile-v1.0.53` untouched.
