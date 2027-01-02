# CYBERELLE — Final Engineering Report (Phase 04 / M10-A)

**Date:** 2027-01-02  
**Product:** CYBERELLE (`nexaryx_security`) — *Her Digital World. Her Power.*  
**Developer:** م. عمير العطاب (Cybersecurity & Artificial Intelligence Specialist)  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Code HEAD:** `2cdf03e63ecf0f37af602ef9326d3f7cbbb5fced`  
**Testing Build Version:** `1.0.91` (`build 191`, split `arm64-v8a` `versionCode 2191`)  
**Untouched Production Baseline:** `origin/master` @ `936b7fb913304df6a7981aedccaf2cef10e7f2a7` | tag `mobile-v1.0.53` @ `5427e0d6d45222a2863bacbcb56dba1e1c96d64f`  
**Firebase Project:** `cyberelle-security` (`573531028027`, Firestore `me-central1` Doha, **Spark — Free**)  
**Cloudinary Account:** `un4xuu8y` / signed preset `cyberelle_media` (**Free Plan**)  
**Overall Verdict:** **PRE-PRODUCTION READY ON SPARK — AWAITING BILLING ACTIVATION, OWNER CREDENTIALS & PHYSICAL DEVICE TESTING**  

---

## 1. Executive Summary

Milestone **M10-A** completes all remaining unblocked engineering, hardening, design polish, automated testing, and pre-production readiness tasks while keeping Firebase strictly on the **Spark (Free)** plan. Zero billing changes, zero live Cloud Functions/Rules/Indexes/Hosting deployments, zero live Firestore writes, zero live FCM broadcasts, zero merges into `master`, and zero public GitHub Releases were performed.

All three GitHub Actions CI pipelines are **GREEN** on `feat/phase04-dynamic-publishing-admin` @ `2cdf03e`, including signed private Android Direct APKs (`v1.0.91` / build `191`), a manifest-verified Google Play AAB, and an obfuscated unsigned iOS build (`CYBERELLE-iOS-unsigned.zip`).

---

## 2. Full Platform Roadmap Audit & Classification

Classification taxonomy: `READY` | `IMPLEMENT NOW` (completed in M10-A) | `TEST NOW` | `BLOCKED BY BILLING` | `BLOCKED BY OWNER CREDENTIALS` | `BLOCKED BY PHYSICAL DEVICE TESTING` | `BLOCKED BY STORE ACCOUNT REQUIREMENTS`.

| Roadmap Area | Component / Capability | Current Status | Notes / Evidence |
| --- | --- | :---: | --- |
| Original Platform | Offline educational library (~258 lessons, 5 guides, 9 stories), Security Score, Checklists, XP, Achievements | **READY** | 100% offline-bundled; zero regression across M7–M10-A |
| Original Platform | BASIRAH AI + encrypted local Gemini API key storage | **READY** | AES-256-GCM encrypted storage; zero publishing/notification imports |
| Original Platform | Cyber Guardian biometric app lock, Cyber SOS, Trusted Contacts | **READY** | Global gate, `FLAG_SECURE`, iOS privacy veil; physical biometrics pending |
| Original Platform | Threat Radar & Developer Profile | **READY** | Preserved intact |
| Phase 00 / 00.1 | Security remediation (F-01..F-05, pinned CI SHAs, Direct APK vs Play AAB split) | **READY** | `AAB_PROTOBUF_MANIFEST_OK` re-verified on `53342975539` |
| Phase 01 | Premium Theme Studio (20 themes: 8 Light / 12 Dark, 5 collections, isolated preview, BackupCodec v1/v2) | **READY** | All 4 originals byte-for-byte unchanged |
| Phase 02 | Firebase Auth (Email/Password, verification, reset, Guest Mode), Firestore `me-central1`, Spark baseline | **READY** | Live `cyberelle-security` `(default)` database exists on Spark |
| Phase 02 | Google Sign-In live OAuth verification | **BLOCKED BY OWNER CREDENTIALS** | Requires live SHA-1/SHA-256/iOS OAuth client check on real devices |
| Phase 02 | Live physical-device Auth, sync, conflict & account deletion smoke tests | **BLOCKED BY PHYSICAL DEVICE TESTING** | Covered in [CYBERELLE_ANDROID_DEVICE_TEST_GUIDE_AR.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/CYBERELLE_ANDROID_DEVICE_TEST_GUIDE_AR.md) |
| Phase 03 | 6-step animated onboarding, youth/feminine adaptive presentation, AR RTL / EN LTR | **READY** | Screenshot suite green in `53342975539` |
| Phase 04 / M1–M2 | STRIDE threat model, Cloud Functions v2 TS RBAC, Firestore Rules, 27 composite indexes | **READY** (live deploy **BLOCKED BY BILLING**) | `18/18` Rules & `22/22` Emulator integration green |
| Phase 04 / M3 | Signed Cloudinary upload ticket, finalize, private URL, safe two-phase delete, usage monitor | **READY** (live calls **BLOCKED BY OWNER CREDENTIALS** + **BILLING**) | Mocked/Emulator verified; live secret population in M10-B |
| Phase 04 / M4 | React 19 + TS + Vite Admin Portal (`cyberelle-admin`), CSP/HSTS headers, `React.lazy` chunks | **READY** (Hosting deploy **BLOCKED BY BILLING** / owner approval) | `27/27` Vitest, `PORTAL_SECURITY_CHECK_OK`, `0` warnings |
| Phase 04 / M5–M6 | Editorial CMS, version history, scheduler, Media Library & video preview | **READY** (live deploy **BLOCKED BY BILLING**) | Verified in Emulator & Portal screenshots |
| Phase 04 / M7 | Flutter dynamic `/public_posts` feed, structured blocks, lazy video, legacy coexistence | **READY** (live data **BLOCKED BY BILLING** / rules deploy) | Tested offline, in-memory, and screenshot suites |
| Phase 04 / M8 | FCM topic architecture, Notification Center, Staff/Audit/Settings governance | **READY** (live push **BLOCKED BY BILLING** + APNs) | Mobile inbox, prefs, deep-link allowlist verified |
| Phase 04 / M9 | Atomic dual-scope rate limits, `/public_posts` projection, Portal `390px` & chunk optimization | **READY** | All M9 Findings A & B resolved and re-tested |
| Phase 04 / M10-A | Retry rate-limit & `MAX_NOTIFICATION_RETRY_ATTEMPTS = 5` hardening | **READY** *(Implemented Now)* | Commit `12c352e`; Emulator proof passing |
| Phase 04 / M10-A | 12 bilingual text-only awareness posts + zero-write dry-run CLI + preflight script | **READY** *(Implemented Now)* | Commit `12c352e`; `PREFLIGHT_OK` (7/7), zero live writes |
| Phase 04 / M10-A | Admin Portal honest `backend_unavailable` state + Retry/Sign Out UX | **READY** *(Implemented Now)* | Commit `6c209d1`; `27/27` Vitest PASS |
| Phase 04 / M10-A | Flutter `ServiceCapabilityRegistry`, 5 AR/EN status labels, coverless text post polish | **READY** *(Implemented Now)* | Commit `90c2de1` + `2cdf03e`; `203` unit/widget tests PASS |
| Phase 04 / M10-A | Private signed Android testing APK + Play AAB + unsigned iOS verification | **TEST NOW** | Run `53342975539` artifacts ready for private download |
| Phase 04 / M10-B | Blaze billing, Secret Manager, `bootstrap-super-admin.mjs`, live rules/indexes/functions/hosting deploy | **BLOCKED BY BILLING** | Executable sequence in [CYBERELLE_PRODUCTION_ACTIVATION_RUNBOOK.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/CYBERELLE_PRODUCTION_ACTIVATION_RUNBOOK.md) |
| Phase 04 / M10-B | Apple APNs `.p8`, Team ID, provisioning profile, TestFlight signing | **BLOCKED BY STORE ACCOUNT REQUIREMENTS** | Required for iOS signed build & push delivery |
| Phase 05–06 | Physical-device sign-off, 14-day App Check telemetry, Play Store / App Store submission | **BLOCKED BY PHYSICAL DEVICE TESTING** + **STORE ACCOUNT REQUIREMENTS** | Do not publish before completing runbook gate |

---

## 3. M10-A Engineering Deliverables

### Backend (`12c352e`)
- [functions/src/notifications/service.ts](file:///e:/personal-security-checklist-omair/functions/src/notifications/service.ts): Exported `MAX_NOTIFICATION_RETRY_ATTEMPTS = 5`; `retryNotificationDispatchService` now atomically enforces both rolling 60-minute rate-limit buckets (`platform` and `admin_<uid>`) **and** retry attempt cap inside `db.runTransaction(...)`.
- [functions/fixtures/awareness-posts-12.json](file:///e:/personal-security-checklist-omair/functions/fixtures/awareness-posts-12.json): 12 verified bilingual text-only awareness posts (11 `article`, 1 `security_alert/warning`), 14 tags, zero media IDs, referencing official HTTPS documentation (CISA, NIST, FTC, WhatsApp, Instagram, Facebook, Telegram, Google).
- [functions/src/publishing/textCli.ts](file:///e:/personal-security-checklist-omair/functions/src/publishing/textCli.ts): `validateTextPostFixture` and `publishTextPostsBatch` reusing `postInputSchema` & `buildPublicPostProjection` with zero-write dry-run, idempotent duplicate skip, and zero confidential metadata leakage into `/public_posts`.
- [functions/scripts/publish-text-posts.mjs](file:///e:/personal-security-checklist-omair/functions/scripts/publish-text-posts.mjs): Owner ADC-only CLI defaulting strictly to `--dry-run`; refuses live write unless **both** `--apply` and `--confirm CYBERELLE-LIVE-WRITE` are supplied.
- [functions/scripts/preflight-production-check.mjs](file:///e:/personal-security-checklist-omair/functions/scripts/preflight-production-check.mjs): Read-only 7-check prerequisite verifier (`PREFLIGHT_OK`).
- [functions/test/m10_spark_unit.test.ts](file:///e:/personal-security-checklist-omair/functions/test/m10_spark_unit.test.ts) & [functions/test/m10_spark_readiness.emulator.test.ts](file:///e:/personal-security-checklist-omair/functions/test/m10_spark_readiness.emulator.test.ts).

### Admin Portal (`6c209d1`)
- [admin-portal/src/app/AuthContext.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/app/AuthContext.tsx): Added `'backend_unavailable'` auth state, `isBackendUnavailableError()`, and `retryVerification()` so unreachable/undeployed Cloud Functions never masquerade as unauthorized access or grant fake access.
- [admin-portal/src/App.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/App.tsx), [admin-portal/src/features/auth/UnauthorizedPage.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/features/auth/UnauthorizedPage.tsx) (`CloudOff` icon + Retry + Sign Out), [admin-portal/src/i18n/ar.ts](file:///e:/personal-security-checklist-omair/admin-portal/src/i18n/ar.ts), [admin-portal/src/i18n/en.ts](file:///e:/personal-security-checklist-omair/admin-portal/src/i18n/en.ts), and regression coverage in [admin-portal/src/test/auth_and_routes.test.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/test/auth_and_routes.test.tsx).

### Flutter Mobile (`90c2de1` + `2cdf03e`)
- [mobile/lib/core/capabilities/service_capabilities.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/capabilities/service_capabilities.dart): Unified `ServiceCapabilityRegistry.evaluate(...)` reporting honest runtime states (`available`, `temporarilyUnavailable`, `awaitingConfiguration`, `offline`, `failed`) across all 8 platform services without hardcoding Spark assumptions.
- [mobile/lib/core/l10n/app_strings.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/l10n/app_strings.dart): Added 5 bilingual capability status labels (`m10StatusAvailable`, `m10StatusTempUnavailable`, `m10StatusAwaitingConfig`, `m10StatusOffline`, `m10StatusFailed`).
- [mobile/lib/features/publishing/widgets/post_card.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/publishing/widgets/post_card.dart) & [mobile/lib/features/publishing/post_detail_screen.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/publishing/post_detail_screen.dart): Added intentional top gradient accent ribbons (`4px` card / `5px` detail header) for coverless text-only posts, using semantic palette tokens (`p.brandGradient` / `p.gold` / `p.optional` / `p.advanced`).
- [mobile/test/phase04_m10_spark_readiness_test.dart](file:///e:/personal-security-checklist-omair/mobile/test/phase04_m10_spark_readiness_test.dart): Capability evaluator tests, 5-theme `320×568` `1.3x` AR/EN coverless post widget tests, and static hardening guards (zero raw `\bprint\s*\(`, zero secrets, `allowBackup="false"`, `FLAG_SECURE`).

---

## 4. Firestore Rules, Indexes & Backward Compatibility

- **Rules file:** [firestore.rules](file:///e:/personal-security-checklist-omair/firestore.rules) — last modified in M9 (`77e1b1f`); unchanged in M10-A. Root default-deny, strict owner isolation on `/users/{uid}/private/*`, staff-only `/posts/{postId}`, sanitized read-only `/public_posts/{postId}`, client-denied `/notification_rate_limits` and `/notification_idempotency`.
- **Composite Indexes:** [firestore.indexes.json](file:///e:/personal-security-checklist-omair/firestore.indexes.json) — **27 total composite indexes** (including 5 dedicated `/public_posts` mobile query indexes).
- **Backward Compatibility:**
  - `origin/master` (`936b7fb`) and `mobile-v1.0.53` (`5427e0d`) remain untouched.
  - Existing `BackupCodec` v1 and v2 schemas, all 4 original palettes, all 258 local lessons / 5 guides / 9 stories, and Android/iOS package IDs (`com.nexaryx.nexaryx_security` / `com.nexaryx.nexaryxSecurity`) and signing cert (`7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda`) are preserved.
  - In-place upgrade on existing Android installations is supported cleanly (`versionCode 2191` monotonic bump).
  - Controlled rollback steps for rules, indexes, functions, hosting, and seeded posts are documented in [CYBERELLE_PRODUCTION_ACTIVATION_RUNBOOK.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/CYBERELLE_PRODUCTION_ACTIVATION_RUNBOOK.md).

---

## 5. Curated 12 Text-Only Bilingual Awareness Posts (`awareness-posts-12.json`)

1. `recognizing-phishing-messages` (`article` / `phishing-awareness`)
2. `whatsapp-account-protection` (`article` / `account-protection`)
3. `instagram-account-security` (`article` / `social-media-safety`)
4. `facebook-account-security` (`article` / `social-media-safety`)
5. `telegram-privacy-guide` (`article` / `privacy-protection`)
6. `strong-unique-passwords` (`article` / `account-protection`)
7. `two-factor-authentication-passkeys` (`article` / `account-protection`)
8. `preventing-digital-blackmail` (`article` / `digital-safety`)
9. `recognizing-online-impersonation` (`article` / `online-fraud`)
10. `secure-mobile-app-permissions` (`article` / `privacy-protection`)
11. `public-wifi-safety-guide` (`article` / `cybersecurity-awareness`)
12. `compromised-account-recovery-steps` (`security_alert/warning` / `security-alerts`)

Tags (14): `phishing`, `whatsapp`, `instagram`, `facebook`, `telegram`, `passwords`, `two-factor`, `passkeys`, `blackmail`, `impersonation`, `permissions`, `public-wifi`, `account-recovery`, `privacy`.
