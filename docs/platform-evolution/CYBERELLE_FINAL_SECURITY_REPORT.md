# CYBERELLE — Final Security Report (Phase 04 / M10-A)

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin` @ `2cdf03e63ecf0f37af602ef9326d3f7cbbb5fced`  
**Firebase Project:** `cyberelle-security` (**Spark — Free**; zero live deploys, zero live broadcasts)  
**Standards:** STRIDE (M1), OWASP MASVS v2, OWASP ASVS v4  

---

## 1. M10-A Hardening Additions

### 1.1 Notification Retry Rate-Limit & Attempt Cap (`12c352e`)
In [functions/src/notifications/service.ts](file:///e:/personal-security-checklist-omair/functions/src/notifications/service.ts):
- Exported `MAX_NOTIFICATION_RETRY_ATTEMPTS = 5`.
- `retryNotificationDispatchService` now executes **all** of the following atomically inside `db.runTransaction(...)`:
  1. Verifies dispatch status is `failed` or `partial_failure` and claims it (`status: 'queued'`, preventing double-send races).
  2. Rejects retries when `attemptCount >= MAX_NOTIFICATION_RETRY_ATTEMPTS` (`resource-exhausted`).
  3. Consumes **both** rolling 60-minute durable buckets (`/notification_rate_limits/platform` and `/notification_rate_limits/admin_<uid>`), closing the retry quota bypass.
- **Verified in Emulator (`task-4085` & Backend CI `53342146739`):** `Phase 04 M10-A — Retry Rate-Limit & Attempt Cap Enforcement` **PASS**.

### 1.2 Trusted Text-Only Awareness CLI Safety Invariants (`12c352e`)
In [functions/src/publishing/textCli.ts](file:///e:/personal-security-checklist-omair/functions/src/publishing/textCli.ts) and [functions/scripts/publish-text-posts.mjs](file:///e:/personal-security-checklist-omair/functions/scripts/publish-text-posts.mjs):
- Zero hardcoded credentials, UIDs, emails, or service-account keys; uses local ADC only.
- Defaults strictly to `--dry-run` (zero writes).
- Refuses live writes unless **both** `--apply` AND `--confirm CYBERELLE-LIVE-WRITE` are supplied.
- Reuses `postInputSchema` (Zod) and `buildPublicPostProjection`, guaranteeing zero confidential editorial metadata (`authorUid`, `updatedByUid`, `lastReviewNote`, `scheduledAt`, `notificationSentAt`, `currentVersion`) enters `/public_posts`.
- Idempotent on repeat runs (skips existing slugs/IDs without overwriting).
- **Verified in Emulator (`task-4085` & Backend CI `53342146739`):** `Phase 04 M10-A — Trusted Text-Only Awareness Batch Publisher` **PASS**.

### 1.3 Mobile & Android Release Hardening Guards (`90c2de1` + `2cdf03e`)
- [mobile/test/phase04_m10_spark_readiness_test.dart](file:///e:/personal-security-checklist-omair/mobile/test/phase04_m10_spark_readiness_test.dart) asserts automatically in CI:
  - **Zero** raw `\bprint\s*\(` calls anywhere in `mobile/lib/`.
  - **Zero** `CLOUDINARY_API_SECRET` or `BEGIN PRIVATE KEY` strings anywhere in `mobile/lib/`.
  - [mobile/scripts/configure_android.py](file:///e:/personal-security-checklist-omair/mobile/scripts/configure_android.py) enforces `("android:allowBackup", "false")` and `FLAG_SECURE` window flags.
- **Android Manifest Split Re-Verified (`53342975539`):**
  - Direct APK retains `REQUEST_INSTALL_PACKAGES` strictly for authorized direct self-update.
  - Play Store AAB verified via protobuf parser: `AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`
  - Release signing cert SHA-256 unchanged: `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda`.
- **iOS Privacy Veil Re-Verified (`53342975539`):** `privacyBlurTag` verified in `ios/Runner/AppDelegate.swift`; `ITSAppUsesNonExemptEncryption: false`.

### 1.4 Admin Portal `backend_unavailable` Fail-Closed Behavior (`6c209d1`)
- Unreachable/undeployed Cloud Functions route strictly to an honest `backend_unavailable` screen with Retry & Sign Out — **never** grants client-side access or falls back to cached/mock roles.
- Portal security scan (`53342146717`): `PORTAL_SECURITY_CHECK_OK: zero secrets, zero src XSS sinks, cyberelle-admin target & CSP headers verified.` (only `CLOUDINARY_API_SECRET` occurrence in source is a doc comment in `admin-portal/src/services/mediaUpload.ts:162`).

---

## 2. Updated 20-Point STRIDE / OWASP Verification Matrix

| # | Security Control | Status | Verified Evidence |
| :---: | --- | :---: | --- |
| 1 | Authentication bypass attempts | **PASS** | `requireActiveRole` rejects missing auth; Rules deny anon on private/staff collections |
| 2 | Privilege escalation | **PASS** | Rules block `role`/`isAdmin`/`permissions` writes; `/admin_roles` client-read-only even to `super_admin` |
| 3 | Unauthorized admin access | **PASS** | Unverified email, normal users, and editors blocked (`m2`, `m8`, `auth_and_routes.test.tsx`) |
| 4 | Revoked admin access | **PASS** | Dual-layer live `/admin_roles/{uid}.active === true` + `revokeRefreshTokens(uid)`; last-2 `super_admin` race safe |
| 5 | Cross-user data access | **PASS** | Strict owner isolation on `/users`, `preferences`, `learning`, `gamification`, `post_bookmarks` |
| 6 | Unauthorized Firestore reads/writes | **PASS** | `18/18` Rules tests PASS (`53342146739` + `53342975539`) |
| 7 | Stored XSS & unsafe content | **PASS** | Zod rejects HTML/scripts/event handlers; zero XSS sinks in `admin-portal/src`; pure-Flutter rendering |
| 8 | Malicious URL injection | **PASS** | `safeHttpsUrlSchema` allows HTTPS only; rejects `javascript:`, `data:`, `vbscript:`, creds |
| 9 | Cloudinary signature manipulation | **PASS** | Constant-time `timingSafeEqual` SHA-1 verification (`m3` unit + Emulator) |
| 10 | Upload ticket replay | **PASS** | Single-use 10-min ticket, server-locked `expectedPublicId`, `overwrite: 'false'` |
| 11 | MIME spoofing | **PASS** | Authoritative Cloudinary `format` checked server-side; destroys mismatches |
| 12 | Oversized media | **PASS** | Caps enforced server-side (10 MB / 25 MP image; 100 MB / 1080p / 300s video) |
| 13 | Unauthorized private media access | **PASS** | `deliveryUrls: null` when private; `+15m` signed `private_download_url`; staff-only callable |
| 14 | Deletion of referenced media | **PASS** | Reference guard blocks delete until post refs removed (`m3`, `m6`, `m9` Emulator) |
| 15 | Notification replay / double-send | **PASS** | SHA-256 `/notification_idempotency/{hash}` + atomic retry claim (`m8`, `m9`, `m10a`) |
| 16 | Notification spam & retry quota bypass | **PASS** | Dual-scope rolling 60m buckets + **`MAX_NOTIFICATION_RETRY_ATTEMPTS = 5`** (`m9`, `m10a` Emulator) |
| 17 | Sensitive data exposure in logs | **PASS** | `redactSensitiveData` server-side + zero raw `print()` in `mobile/lib/` (`m10a`) |
| 18 | Secret leakage in source & bundles | **PASS** | Zero hits across `functions/src`, `admin-portal/src`, `admin-portal/dist`, `mobile/lib` |
| 19 | Direct protected Portal route access | **PASS** | `RoleGate`, server-side `getAdminProfile()`, fail-closed `backend_unavailable`, 30m idle lock |
| 20 | Deep-link manipulation | **PASS** | `parseCyberelleNotificationRoute` strict allowlist; queues behind Cyber Guardian lock |

---

## 3. Tier 1 Privacy Boundary (Device-Only Forever)
Confirmed zero imports of `firebase_messaging` or `features/publishing/` inside BASIRAH AI, Protection Center, Cyber SOS, Trusted Contacts, or local encryption modules. Tier 1 data (BASIRAH chats, Gemini API keys, Cyber SOS incident notes, trusted contacts, local AES keys) never leaves the device automatically.

---

## 4. Safe Migration & 4-Stage App Check Rollout Plan

1. **Stage 1 — Pre-Activation (Current):** `enforceAppCheck: false`, monitoring mode only; Direct APK & Play AAB verified.
2. **Stage 2 — Post-Blaze API Enablement:** Enable `firebaseappcheck.googleapis.com`; register Android Play Integrity, iOS App Attest (with DeviceCheck fallback), and Admin Portal reCAPTCHA v3/Enterprise.
3. **Stage 3 — 14-Day Telemetry Observation:** Verify `>95%` verified request share across real Android (Direct APK + Play AAB), iOS TestFlight, and Admin Portal traffic; resolve any emulator/older-device fallback gaps.
4. **Stage 4 — Progressive Enforcement:** Enable enforcement first on privileged media/notification callables, then remaining Cloud Functions, then Firestore once unverified legitimate traffic is `<1%`. Always retain rollback toggle to monitoring mode.

---

## 5. Residual Accepted / Deferred Items
- **Firestore `list` Query Analyzer:** `/public_posts` `allow list` validates `status == 'published' && visibility == 'public'` without `publishedAt <= request.time`; mitigated by atomic Admin SDK projection invariant (now shared by `textCli.ts`).
- **Phase 02 Client-Writable Gamification:** `/users/{uid}/private/gamification` bounds values/sizes; full server-authoritative XP calculation deferred beyond Phase 04.
- **GitHub Actions `setup-java@v4` Node 20 Notice:** Non-blocking deprecation warning on CI runner; scheduled for `setup-java@v5` SHA bump in future CI maintenance.
- **Live Cloud/Device Verification:** Live Cloudinary Admin API calls, live FCM push delivery, APNs `.p8` verification, and real-device biometric/screenshot checks remain pending M10-B.
