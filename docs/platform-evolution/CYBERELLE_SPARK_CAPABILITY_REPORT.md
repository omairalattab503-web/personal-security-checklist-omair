# CYBERELLE — Spark Capability & Readiness Matrix (Phase 04 / M10-A)

**Date:** 2027-01-02  
**Firebase Project:** `cyberelle-security` (`573531028027`, Firestore `me-central1` Doha)  
**Active Billing Plan:** **Spark (Free)** — zero billing methods attached, zero paid APIs enabled  

---

## 1. Service-by-Service Spark vs. Production Matrix

| Capability | Works Now on Spark (No Billing) | Emulator Verified | Live Verified on `cyberelle-security` | Requires Blaze Billing | Requires Owner Credentials | Pending Physical Device / Store | Honest Runtime State |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | --- |
| Offline library (258 lessons, 5 guides, 9 stories), Security Score, Checklists, XP, Achievements | YES | N/A (local) | YES (bundled) | NO | NO | Device QA | `available` |
| 20 Premium Themes, Theme Studio, BackupCodec v1/v2, AR RTL / EN LTR | YES | N/A (local) | YES (bundled) | NO | NO | Device QA | `available` |
| BASIRAH AI (BYOK Gemini key in secure storage) | YES | N/A (BYOK) | User key req. | NO | User Gemini key | Device QA | `awaitingConfiguration` (until key set) |
| Cyber Guardian biometric lock, `FLAG_SECURE`, iOS veil, Cyber SOS | YES | N/A (local) | N/A (local) | NO | NO | Device QA | `available` / `temporarilyUnavailable` |
| Guest Mode (no anonymous Firebase Auth account created) | YES | YES | YES | NO | NO | Device QA | `available` |
| Firebase Auth (Email/Password, verification, reset, logout) | YES | YES | Phase 02 verified | NO | NO | Device QA | `available` |
| Google Sign-In | YES (free quota) | Mocked | Partial (`googleConfigured`) | NO | OAuth SHA-1/256 & iOS plist check | Device QA | `awaitingConfiguration` (iOS/prod SHA) |
| Cloud Firestore Tier 2 user sync (`/users/{uid}/private/*`) | YES (Spark quotas) | YES (`18/18` Rules) | Database `(default)` exists | NO | NO | Device QA | `available` (opt-in only) |
| Dynamic `/public_posts` read feed (mobile) | YES (once Rules/Indexes deployed) | YES (`22/22` + `18/18`) | **NO** (Rules/Indexes NOT yet deployed) | NO (read-only) | Owner deploy approval | Device QA | `temporarilyUnavailable` / `awaitingConfiguration` |
| Text-only 12 awareness posts seeding (`publish-text-posts.mjs`) | YES (owner ADC dry-run/apply) | YES (idempotent) | **NO** (zero live writes performed) | NO (Admin SDK local) | Owner approval + ADC | Device QA | Ready for `--dry-run` → `--apply` |
| Cloud Functions v2 callables (CMS, RBAC, Media, Notifications, Stats) | **NO** | YES (`22/22`) | **NO** | **YES** (`BLOCKED BY BILLING`) | Owner Blaze approval | — | Portal shows `backend_unavailable` |
| Scheduled Publishing Worker (`scheduledPublishWorker`) | **NO** | YES (M9 boundary tests) | **NO** | **YES** (Cloud Scheduler + Functions) | Owner Blaze approval | — | `BLOCKED BY BILLING` |
| Cloudinary signed uploads / verify / safe delete (`un4xuu8y`) | **NO** (backend signer req.) | YES (mocked M3/M6) | **NO** | **YES** (Functions + Secret Manager) | `CLOUDINARY_API_KEY` + `CLOUDINARY_API_SECRET` | — | `BLOCKED BY OWNER CREDENTIALS` + `BILLING` |
| Private media signed URLs (`getPrivateMediaUrl`) | **NO** | YES (M3/M6) | **NO** | **YES** (Functions + Secret Manager) | Cloudinary secrets | — | `awaitingConfiguration` |
| Admin Portal Hosting (`cyberelle-admin.web.app`) | Local / Preview ready | N/A | **NO** (site NOT deployed) | Free tier Hosting, backend callables need Blaze | Owner deploy approval | — | Local build verified (`27/27` Vitest) |
| FCM Push Notification broadcasts (Android + iOS) | **NO** (Admin send callable) | YES (mocked M8/M9) | **NO** | **YES** (Functions trigger) | Android live + Apple APNs `.p8` | Physical device receipt | `awaitingConfiguration` |
| App Check Enforcement (`enforceAppCheck: true`) | Monitoring only | N/A | **NO** (monitoring mode) | NO | Enable API + 14-day telemetry | Real device tokens | Monitoring planned (M10-B) |
| Signed iOS build & TestFlight distribution | **NO** | Unsigned zip built | **NO** | NO | Apple Team ID, `.p8`, provisioning | Store account | `BLOCKED BY STORE ACCOUNT REQUIREMENTS` |
| Public Google Play / App Store release | **NO** | Manifest verified (`AAB`) | **NO** | NO | Play Console / App Store Connect | Store accounts + device sign-off | `BLOCKED BY STORE ACCOUNT REQUIREMENTS` |

---

## 2. How M10-A Handles Unavailable Backend Services Honestly

### Flutter Mobile — `ServiceCapabilityRegistry`
Defined in [mobile/lib/core/capabilities/service_capabilities.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/capabilities/service_capabilities.dart):
- Evaluates 8 services (`offlineLibrary`, `basirahAi`, `cyberGuardian`, `firebaseAuth`, `cloudSync`, `publicPosts`, `pushNotifications`, `privateMedia`).
- Emits 5 honest statuses (`available`, `temporarilyUnavailable`, `awaitingConfiguration`, `offline`, `failed`) with bilingual labels in [app_strings.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/l10n/app_strings.dart).
- Never hardcodes `"Spark"` assumptions inside UI widgets; when Blaze & Cloud Functions go live in M10-B, statuses flip automatically based on actual runtime reachability and authorization results.
- Never simulates successful cloud sync, account deletion, push delivery, or publishing.

### Admin Portal — `backend_unavailable` Auth State
Implemented in [admin-portal/src/app/AuthContext.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/app/AuthContext.tsx) and [admin-portal/src/features/auth/UnauthorizedPage.tsx](file:///e:/personal-security-checklist-omair/admin-portal/src/features/auth/UnauthorizedPage.tsx):
- Distinguishes network/undeployed-callable errors (`functions/unavailable`, `functions/not-found`, `functions/internal`, `functions/deadline-exceeded`, `network-request-failed`) from genuine `permission-denied` / unauthorized roles.
- Displays a clear bilingual **Backend Temporarily Unavailable** card with `CloudOff` icon, **Retry** (`retryVerification()`), and **Sign Out** actions.
- Fails closed — **never** falls back to local role claims or mock data in production builds.

---

## 3. Confirmed Live Firebase State (Read-Only Check)
- `firebase-tools firestore:databases:list --project cyberelle-security` confirmed `projects/cyberelle-security/databases/(default)` exists in `me-central1` on **Spark (Free)**.
- **Zero** live writes, **zero** rule/index deploys, **zero** Functions deploys, **zero** Hosting deploys, **zero** Secret Manager uploads, and **zero** billing mutations were performed during M10-A.

---

## 4. Spark Cost & Quota Summary (Temporary Pre-Production Period)
- **Firestore Spark Free Quotas:** Sufficient for physical-device testing and private alpha accounts (`50k` reads / `20k` writes / `20k` deletes per day, `1 GiB` storage).
- **Firebase Auth Spark Free Quotas:** Email/Password & Google Sign-In free without SMS billing.
- **Cloudinary Free Plan:** `25` monthly credits (unused in text-only M10-A testing; `w_400`/`w_800`/`w_1200` transforms and 60-min usage cache protect budget post-activation).
