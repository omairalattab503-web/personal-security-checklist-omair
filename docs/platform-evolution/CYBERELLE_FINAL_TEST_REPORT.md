# CYBERELLE — Final Test & Artifact Report (Phase 04 / M10-A)

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Code HEAD:** `2cdf03e63ecf0f37af602ef9326d3f7cbbb5fced`  
**App Version:** `1.0.91` (`build 191`, split `arm64-v8a` `versionCode 2191`)  
**Mode:** 100% factual verified local & GitHub Actions results (zero invented numbers)  

---

## 1. GitHub Actions CI Summary (ALL 3 WORKFLOWS GREEN)

| Workflow | Run ID & Link | Head Commit | Status | Duration / Notes |
| --- | --- | --- | :---: | --- |
| **CYBERELLE Admin Portal** | [53342146717](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53342146717) | `90c2de1` *(unchanged by `2cdf03e`)* | **PASS** | `27s` — Typecheck, `27/27` Vitest, Vite build `2.77s`, `PORTAL_SECURITY_CHECK_OK` |
| **CYBERELLE Firebase Backend** | [53342146739](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53342146739) | `90c2de1` *(unchanged by `2cdf03e`)* | **PASS** (`2/2` jobs) | Unit (`24s`), Firestore Rules `18/18`, Emulator integration `22/22` |
| **NEXARYX Mobile** (`build_ios=true`) | [53342975539](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53342975539) | `2cdf03e` | **PASS** (`4/4` jobs) | Analyze & Test `3m19s`, Rules `36s`, Android `13m13s`, iOS `15m54s`, **Release job SKIPPED** |

*(Prior intermediate mobile run `53342155012` timed out in `phase04_m10_spark_readiness_test.dart` due to missing `SharedPreferences.setMockInitialValues({})`; fixed in `2cdf03e` alongside tightening `\bprint\s*\(` regex.)*

---

## 2. Exact Test Counts & Coverage

### 2.1 Firebase Backend & Security Rules (`53342146739` + Local `task-4085`)
| Suite | Command | Passed | Failed | Skipped | Duration |
| --- | --- | :---: | :---: | :---: | :---: |
| Cloud Functions v2 Unit | `npm --prefix functions test` | **`38`** (`16` suites)* | `0` | `0` | `1,347.54 ms` |
| Firestore Security Rules | `npm --prefix firebase/rules-tests test` | **`18`** (`9` suites) | `0` | `0` | `6,109.27 ms` (CI) / `4,507.67 ms` (Mobile CI) |
| Backend Emulator Integration | `npm --prefix functions run test:emulator` | **`22`** (`10` suites) | `0` | `0` | `15,962.95 ms` (CI) / `29,764.26 ms` (local) |

*\*In the non-emulator `npm test` run, 31 unit assertions execute plus 7 emulator-only test files self-exit cleanly; all 22 emulator tests run live in `test:emulator`.*

Local M10-A verification checks (`task-4080`, exit `0`):
- `node functions/scripts/preflight-production-check.mjs`: **`PREFLIGHT_OK` (7/7 checks passed)**.
- `node functions/scripts/publish-text-posts.mjs --fixture functions/fixtures/awareness-posts-12.json --dry-run`: validated **14 tags + 12 text-only posts, zero writes**.

### 2.2 Admin Portal (`53342146717` + Local `task-4081`)
- TypeScript: `tsc --noEmit` — **`0` errors**.
- Vitest: **`27 / 27` PASS** (`5` test files, `6.37s`). *(Up from `26` in M9; includes new `backend_unavailable` auth regression test.)*
- Vite Production Build (`2.77s`, **`0` warnings**):
  - `dist/assets/index-C180omdb.css`: `37.43 kB` (`7.09 kB` gzip)
  - `dist/assets/react-vendor-CZVAUDln.js`: `50.99 kB` (`18.04 kB` gzip)
  - `dist/assets/firebase-core-CT2wjyQ7.js`: `115.04 kB` (`34.90 kB` gzip)
  - `dist/assets/index-BRWNAAAC.js`: `316.93 kB` (`99.29 kB` gzip)
  - `dist/assets/firebase-firestore-DlkKjaaU.js`: `444.09 kB` (`133.56 kB` gzip)
- Security & CSP Check: **`PORTAL_SECURITY_CHECK_OK`**.

### 2.3 Flutter Mobile (`53342975539`)
- Static Analysis (`flutter analyze --no-fatal-infos`): **`0` errors, `0` warnings** (`172` non-fatal Flutter 3.50 `info` hints).
- Unit, Widget, E2E & Security Tests: **`203` passing tests** (`0` failed; includes all 4 new `phase04_m10_spark_readiness_test.dart` tests passing in ~2.05s).
- Screenshot Test Runs: **4/4 suites passed** (`211` total `✅` assertions across the `Analyze & Test` job).
- LCOV Line Coverage: **`16,907 / 23,281` lines (`72.6%`)** *(up from `16,736 / 23,235` / `72.0%` in M9)*.

---

## 3. Verified Build Artifacts & Checksums (`53342975539`)

### 3.1 Built Binaries & Manifest Verification
- **Android Package ID:** `com.nexaryx.nexaryx_security` (`compileSdkVersion 36`, `targetSdkVersion 36`, `versionName 1.0.91`, `buildNumber 191`, split `arm64-v8a` `versionCode 2191`)
- **Android Release Cert SHA-256:** `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda`
- **Direct APK Sizes (signed, `REQUEST_INSTALL_PACKAGES` retained for direct self-update):**
  - `NEXARYX-Security-arm64-v8a.apk`: **`29.5 MB`** *(recommended for modern Android devices)*
  - `NEXARYX-Security-armeabi-v7a.apk`: **`27.3 MB`**
  - `NEXARYX-Security-x86_64.apk`: **`30.9 MB`**
  - `NEXARYX-Security-universal.apk`: **`68.1 MB`**
- **Google Play Store AAB:** **`69.4 MB`** — **`AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`**
- **Unsigned iOS Archive:** `CYBERELLE-iOS-unsigned.zip` — **`23,086,730` bytes (`23M`)**
  - SHA-256: **`8c55ad5d7cb29ee5f669b2a1a5491605cb90cd6bc1208f532a81f7138431301c`**
  - `CFBundleIdentifier`: `com.nexaryx.nexaryxSecurity`
  - `CFBundleDisplayName`: `CYBERELLE`
  - `CFBundleShortVersionString`: `1.0.91` | `CFBundleVersion`: `191`
  - `ITSAppUsesNonExemptEncryption`: `false` | `LSApplicationQueriesSchemes`: `["https","mailto","tel","sms"]`
  - `privacyBlurTag` verified in `ios/Runner/AppDelegate.swift`.

### 3.2 Private GitHub Actions Artifacts (No Public Release Created)
| Artifact Name | Artifact ID | Zip Size (bytes) | Artifact SHA-256 |
| --- | :---: | :---: | --- |
| **`NEXARYX-Security-APK`** | **`18483803436`** | `53,856,594` | `e7669c193e3805ffb1bdd8e13a8b7fa44914e433ece280f35b75584c5129bb0d` |
| `NEXARYX-Security-AAB` | `18484441697` | `69,102,520` | `2bb317de82f67a8d0abccf6e39cf500c48e9d9c54f9d9f4dc17822436489f1be` |
| `NEXARYX-Security-iOS-Unsigned` | `18483863431` | `22,920,210` | *(inner zip SHA-256 above)* |
| `NEXARYX-Security-Debug-Symbols` | `18484037802` | `8,264,708` | `c75612fd0c662934d30845d21475320dbed8e8e233d6ea548279dc9e922c9935` |
| `NEXARYX-Security-Coverage` | `18483957755` | `55,154` | — |
| `NEXARYX-Phase01-Theme-Screenshots` | `18482964079` | `9,160,949` | — |
| `NEXARYX-Phase03-Onboarding-Screenshots` | `18483582771` | `9,205,192` | — |
| `NEXARYX-Phase04-M7-Screenshots` | `18484615035` | `3,554,143` | — |
| `NEXARYX-Phase04-M8-Screenshots` | `18484421219` | `1,845,356` | — |

---

## 4. Not Executed / Blocked Tests
- Physical Android & iOS hardware testing (real biometrics, `FLAG_SECURE` screenshot block, live FCM delivery, codec playback, cold-start timing, battery/memory): **`BLOCKED BY PHYSICAL DEVICE TESTING`**.
- Live Cloud Functions, live Cloudinary API calls, live scheduled publishing, and live Admin Portal Hosting: **`BLOCKED BY BILLING`** / **`BLOCKED BY OWNER CREDENTIALS`**.
- Signed iOS IPA / TestFlight: **`BLOCKED BY STORE ACCOUNT REQUIREMENTS`**.
