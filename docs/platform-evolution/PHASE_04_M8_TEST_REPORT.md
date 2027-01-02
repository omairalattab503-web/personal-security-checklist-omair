# CYBERELLE — Phase 04 / M8 Test Report

**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Code Commit:** `6679dbf9312cb14ced1a223bae6aed11aa8b6e40` (portal/backend commit `4a0ebc4188526a5608fe610dc226745b98d3c88a`)

---

## 1. GitHub Actions CI Summary (ALL GREEN)

| Workflow | Run ID & Link | Result | Key Verified Evidence |
| --- | --- | --- | --- |
| **CYBERELLE Firebase Backend** | [53328435408](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53328435408) | **PASS** | Cloud Functions v2 typecheck/build/unit (`21s`) + Firestore Rules & Backend Emulator (`56s`) |
| **CYBERELLE Admin Portal** | [53328435488](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53328435488) | **PASS** | `tsc --noEmit` + Vitest (`26/26`) + Vite production build |
| **NEXARYX Mobile** | [53330976962](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53330976962) | **PASS (4/4 jobs)** | `Analyze & Test` (`3m23s`), `Firestore Rules` (`42s`), `Direct APK & Play AAB` (`8m37s`), `iOS unsigned` (`17m20s`), `Release` **skipped** |

---

## 2. Exact Test & Coverage Results

| Suite | Passed | Failed | Skipped | Notes |
| --- | ---: | ---: | ---: | --- |
| **Cloud Functions Unit** (`npm --prefix functions test`) | **32** | 0 | 0 | Covers M2, M3, M5, M6, M8 (topics, routes, idempotency hash, schemas, expiring download URLs, audit severity) |
| **Cloud Functions Emulator** (`npm --prefix functions run test:emulator`) | **15** | 0 | 0 | Covers M2 RBAC, M3 Cloudinary locked `public_id` & expiring URLs, M5 publishing, M6 library, M8 notifications/retry/rate-limit/kill-switch/concurrent last-2 super_admin/audit/settings |
| **Firestore Security Rules** (`firebase/rules-tests`) | **18** | 0 | 0 | 9 suites; includes M8 `publishedAt is timestamp` on `get`, staff-only `/posts/{id}/editorial/meta`, public-only `/public_notifications/{id}`, zero client writes |
| **Admin Portal Vitest** (`admin-portal`) | **26** | 0 | 0 | 5 files (M4 auth/dashboard, M5 publishing, M6 media library, M8 governance notifications/RBAC/logs/settings/RTL) |
| **Flutter Mobile (`mobile/`)** | **196** | 0 | 0 | Up from `186` in M7; includes M8 route allowlist, topic sync, dedup, permission-denied, scope isolation, Tier 1 static check, Cyber Guardian lock-queue gate, zero `MaterialApp` rebuilds |

- **Flutter Static Analysis:** **0 errors, 0 warnings** (`flutter analyze --no-fatal-infos`).
- **Flutter LCOV Line Coverage:** **16,706 / 23,210 (`72.0%`)**.
- **Screenshot Capture Steps (CI):** Phase 01, Phase 03, Phase 04 M7, and **Phase 04 M8 (8 PNGs)** all captured and uploaded cleanly.

---

## 3. Build Artifacts (`NEXARYX Mobile` Run `53330976962` — v`1.0.87` / build `187`)

| Artifact | Size | Digest / Verification |
| --- | --- | --- |
| `NEXARYX-Security-arm64-v8a.apk` (Direct) | `29.5 MB` | Signed (`7C:9F:93:B0:...EF:DA`) |
| `NEXARYX-Security-universal.apk` (Direct) | `68.1 MB` | Signed (`7C:9F:93:B0:...EF:DA`) |
| `NEXARYX-Security-APK` (CI zip) | `53,847,085` bytes | SHA-256 `f88b883688358bde8b4d97a42018644f50833f92309f611be174905595a8fd41` |
| `NEXARYX-Security-release.aab` (Google Play) | `69.4 MB` | **`AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`** |
| `NEXARYX-Security-AAB` (CI zip) | `69,094,603` bytes | SHA-256 `463df1f144f4e0811a25cf7b9ec84050071153dc1c41c1b9fb348ff12a709bac` |
| `NEXARYX-Security-iOS-Unsigned` (CI zip) | `22,919,479` bytes | SHA-256 `5518661c8a293a6c993a5f4408f6d3a3dacb7a3a5cc0499c24f5462b7f844687` |
| `NEXARYX-Security-Debug-Symbols` | `8,264,427` bytes | SHA-256 `fffb6540a29c12370b2fe7eb1c64f008d9dcb50d1dd2d2ad1c57780f15815b64` |
| `NEXARYX-Phase04-M8-Screenshots` | `1,843,982` bytes | 8 verified PNGs under `docs/platform-evolution/screenshots/phase04-m8/mobile/` |
| `admin-portal/dist/` (Vite prod build) | `1,082 kB` JS / `37.19 kB` CSS | Clean production bundle (`index-CCrbtTNX.js` 474.64 kB, `firebase-DT59JIeD.js` 559.21 kB, `react-vendor-B0gXzESK.js` 50.99 kB) |

---

## 4. Iterative CI Fixes Applied During Verification
1. `a7e867e`: Added missing `animated_ui.dart` import (`GradientMedallion`) in `notification_inbox_screen.dart` & `notification_settings_screen.dart`, mapped `AuthorizationStatus.deniedPermanently` introduced in `firebase_messaging 16.7.0`, and removed 5 unused test warnings.
2. `172ed7e`: Loaded `NexaryxBundle` synchronously in `phase04_m8_notifications_test.dart` and unmounted widget trees before disposing controllers.
3. `6679dbf`: Moved font + `MaterialIcons-Regular.otf` loading into `setUpAll` (outside `FakeAsync`) in `phase04_m8_screenshots_test.dart`, matching the passing M7 pattern.

## 5. Remaining Owner-Side Verification
- Real-device testing on physical Android 13+ (runtime `POST_NOTIFICATIONS` + Play Integrity) and physical iPhone (APNs `.p8` key + App Attest + background/terminated tap delivery) remains pending Blaze upgrade and owner Apple Developer setup.
