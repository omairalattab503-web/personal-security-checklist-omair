# CYBERELLE — Phase 04 / M9 Test Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Code Commits:** `77e1b1f` (backend+rules) · `d9d2202` (admin-portal) · `0743600` + `7841c36` (mobile)  

---

## 1. GitHub Actions CI Summary (All 3 Workflows GREEN)

| Workflow | Run ID | Status | Jobs / Details |
| --- | :---: | :---: | --- |
| **CYBERELLE Admin Portal** | [53336567440](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53336567440) | **PASS** | `1/1` job — typecheck, `26/26` Vitest (`6.32 s`), Vite build (`2.50 s`), `PORTAL_SECURITY_CHECK_OK` |
| **CYBERELLE Firebase Backend** | [53336567477](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53336567477) | **PASS** | `2/2` jobs — Unit (`19 s`) + Firestore Rules (`18/18`) & Emulator Suite (`20/20`) (`1m12s`) |
| **NEXARYX Mobile** *(v`1.0.89`, build `189`)* | [53336897410](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53336897410) | **PASS** | `4/4` jobs (`Analyze & Test` `3m25s`, `Firestore Rules` `44s`, `Android Direct APK & Play AAB` `12m6s`, `Unsigned iOS` `16m29s`); `Publish Signed GitHub Release` **SKIPPED** |

---

## 2. Exact Commands & Verified Test Counts

### Backend (`functions/`)
- **Commands:**
  - `npm --prefix functions run typecheck` → **0 errors**
  - `npm --prefix functions run build` → **0 errors**
  - `npm --prefix functions test` → **34 passed, 0 failed** *(28 real unit tests + 6 emulator test files cleanly self-skipped outside Emulator env)*
  - `npx -y firebase-tools@14.27.0 emulators:exec --only firestore,auth --project cyberelle-security "npm --prefix firebase/rules-tests test && npm --prefix functions run test:emulator"` →
    - **Firestore Rules (`firebase/rules-tests/firestore.rules.test.mjs`):** **`18 / 18` PASS** (`0` fail, `0` skipped)
    - **Backend Emulator Suite (`functions/test/*.emulator.test.ts`):** **`20 / 20` PASS** (`0` fail, `0` skipped — includes new M9 Finding A concurrent 4-admin race, per-admin 5/hr rolling 60m window, concurrent retry claim, Finding B `-1ms` / `+03:00` / `+4m` delayed scheduler boundaries & cleanup, and full E2E Upload → Publish → Notify → Safe Media Cleanup → Audit lifecycle)

### Admin Portal (`admin-portal/`)
- **Commands:**
  - `npm --prefix admin-portal run typecheck` → **0 errors**
  - `npx --prefix admin-portal vitest run --no-file-parallelism --root admin-portal` (local Windows) / `npm test` (Linux CI) → **`5` test files, `26 / 26` PASS** (`0` fail, `0` skipped)
  - `npm --prefix admin-portal run build` → **PASS** (`0` warnings, `index-*.js` `314.80 kB`)
  - Static secret, XSS-sink & Hosting header scan → **`PORTAL_SECURITY_CHECK_OK`**

### Flutter Mobile (`mobile/` — CI Flutter `3.50.4`)
- **Static Analysis:** `flutter analyze --no-fatal-infos` → **PASS** (`0` errors, `0` warnings)
  - *Note:* First push (`0743600`, run `53336622465`) caught 1 missing required `route:` named arg in the new M9 test in `test/phase04_m8_notifications_test.dart:472`. Fixed in `7841c36`; re-run `53336897410` passed completely.
- **Offline Content Bundle:** `node mobile/scripts/build_bundle.mjs` → `12 sections, 258 items, 5 articles`
- **Test Suite:** `flutter test --coverage --timeout 60s` → **`198` tests passed** (`0` failed)
- **Screenshot Capture Tests:** Phase 01 (`1` passed), Phase 03 (`1` passed), Phase 04 M7 (`1` passed), Phase 04 M8 (`1` passed)
- **Coverage (LCOV):** **`16,736 / 23,235` lines (`72.0%`)**
- **Tier 1 Boundary Tests:** Zero `firebase_messaging` and zero `features/publishing/` imports in `lib/features/basirah`, `lib/features/protection`, `lib/core/security`; `FirestorePublishingRepository` strictly queries `'public_posts'`.

---

## 3. Verified Build Artifacts (`53336897410` — v`1.0.89` / Build `189`)
- **Manifest Policy Assertion:** `AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`
- **Android Release Signing SHA-256 (preserved):** `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`
- **Direct APKs:** `armeabi-v7a` `27.3 MB` · `arm64-v8a` `29.5 MB` · `x86_64` `30.9 MB` · universal `68.1 MB`
- **Google Play AAB:** `69.4 MB`
- **Unsigned iOS (`CYBERELLE-iOS-unsigned.zip`):** `23,086,494 B` (`23M`), SHA-256 `97964c95790c27f5dfc9037d33238e1c60ed9480e46b1b3f2737b02ce639257c` (`CFBundleIdentifier: com.nexaryx.nexaryxSecurity`, `ITSAppUsesNonExemptEncryption: false`; uploaded artifact ID `18481139314`, `22,920,195 B`, SHA-256 `e674789b4aa8de4c52d4fdbab6ef53bdef5f16bf9a8fb2547584aadf704b7826`)

---

## 4. Tests Not Executed (Honest Classification)
- Live FCM push receipt on physical Android/iOS devices → **`BLOCKED BY OWNER ACTION`** (Blaze + APNs `.p8` + real devices)
- Live Cloudinary signed upload/download/usage calls → **`BLOCKED BY OWNER ACTION`** (secrets not yet uploaded)
- Live deployed Firestore rules/indexes & Admin Portal Hosting checks → **`BLOCKED BY OWNER ACTION`** (no production deploys authorized in M9)
- Signed iOS TestFlight / App Store archive → **`BLOCKED BY OWNER ACTION`** (Apple Developer credentials)
