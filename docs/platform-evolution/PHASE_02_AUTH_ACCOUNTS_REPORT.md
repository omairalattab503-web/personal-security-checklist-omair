# CYBERELLE — Platform Evolution
## Phase 02: Privacy-First Authentication, User Accounts & Firebase Backend Report

**Report Date:** 2027-01-02  
**Branch:** `feat/phase02-firebase-auth` (pushed exclusively to `origin/feat/phase02-firebase-auth`)  
**Source Base Branch (`feat/phase01-premium-theme-studio`):** `c1a905dc69e4eac891352a00bfc3085783558b2e` (preserving Phase 00.1 `60c2fff` and Phase 01 `87f1879`)  
**Untouched Production Baseline (`master` / `origin/master`):** `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`mobile-v1.0.53`)  
**CI-Verified Code Commit:** `2aaf9eb681a10074c9a2c0b32131c898040e5319`  
**Latest Public Release (Unchanged):** `mobile-v1.0.53`  
**Official Backend:** Firebase (**Spark plan only — zero billing enabled**)  
**Completion Gate Status:** **`READY WITH CONDITIONS`**

> **Verification Disclaimer:** All Flutter static analysis, unit/widget/privacy test, coverage, Firestore Security Rules Emulator Suite, Android APK/AAB manifest & signing, and unsigned iOS build metrics in this report come directly from authoritative GitHub Actions executions and verified local CLI output. **No live production Firestore rules were deployed, no billing/Blaze plan was enabled, no physical Android/iOS device testing or store submission has been performed, and no public release was created.** `master`, `origin/master`, and `mobile-v1.0.53` remain untouched.

---

## 1. Executive Summary

Phase 02 integrates the approved **Firebase Spark** backend into CYBERELLE while preserving full offline-first **Guest Mode**, all 20 Phase 01 themes and original branding, Arabic RTL / English LTR parity, biometric `AppSecurityGate` independence, and strict Tier 1 / Tier 2 privacy separation:

- **Dedicated Firebase Spark Project Provisioned:** Created `cyberelle-security` (`573531028027`) with billing disabled, registered existing Android (`com.nexaryx.nexaryx_security` + release SHA-1/SHA-256) and iOS (`com.nexaryx.nexaryxSecurity`) app IDs, and left all unrelated projects (`aqliya-app`, `gen-lang-client-0266210677` / `strix`) completely untouched.
- **Hardened 4-Document Firestore Security Rules:** Authored via the `firestore-rules-author` specialist (`firestore.rules`, 369 lines, root default-deny, anti-enumeration, strict create/update symmetry, zero role/gender/email/birthDate/Tier-1 keys, exact enum/bound enforcement), audited at **`5 / 5` (Secure)** against the `firebase-security-rules-auditor` checklist, and verified **`11 / 11` passing** in the Firestore & Auth Emulator Suite both locally and in CI.
- **Privacy-First Authentication & 18+ Neutral Age Gate:** Implemented `AuthGateway`, `FirebaseAuthGateway`, `UnconfiguredAuthGateway`, `InMemoryAuthGateway`, `AuthController`, and bilingual theme-aware `AuthScreen` supporting offline Guest Mode (no anonymous Firebase account), Email/Password sign-up/verification/login/reset/change, `google_sign_in` 7.2.0 wiring (gated cleanly behind `googleConfigured: false` until OAuth client enablement), recent re-authentication, logout, and account deletion.
- **Account Isolation, Transactional Migration & Opt-In Sync:** Implemented `AccountScopeManager` (keeping Guest unprefixed for seamless v1.0.53 upgrades and isolating signed-in accounts under `acct_<sha256_12(uid)>_`), `MigrationService` (exact preview counts, 3 user choices, write-first rollback), `SyncController` (explicit opt-in only, 4s debounce coalescing), `CloudSyncMerger` (deterministic set union / deduped XP / LWW prefs), and **`BackupCodec` v2** (backward-compatible reader for v1 & v2, Tier 1 secrets strictly excluded).
- **Authoritative CI Verification — 100% Green:** GitHub Actions run [`53198488638`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53198488638) passed all 4 active jobs (`Analyze & Test`, `Firestore Security Rules (Emulator Suite)`, `Build Direct APK & Play Store AAB`, `Build iOS (unsigned verification)`) with **`0` analyzer errors, `0` warnings**, **`157 / 157` Flutter tests**, **`13,862 / 18,705` (`74.1%`) LCOV**, **`11 / 11` Emulator Rules tests**, verified Direct APK vs Play AAB manifest separation (`AAB_PROTOBUF_MANIFEST_OK`), and unsigned iOS `Runner.app` (`55.6 MB`). `Publish Signed GitHub Release` was **skipped**.

---

## 2. Git Lineage & Safety Verification

| Ref / Commit | SHA | Role |
| --- | --- | --- |
| `master` / `origin/master` | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` | Untouched production baseline (`mobile-v1.0.53`) |
| `feat/phase01-premium-theme-studio` | `c1a905dc69e4eac891352a00bfc3085783558b2e` | Untouched Phase 01 base commit (verified ancestor of `HEAD`) |
| `feat/phase02-firebase-auth` | `4958a62` | Approved Firebase-backed Phase 02 implementation plan |
| `feat/phase02-firebase-auth` | `e2cc766` | Spark project config, hardened `firestore.rules`, Emulator CI |
| `feat/phase02-firebase-auth` | `7d1328e` | Privacy-first Auth, 18+ age gate, isolation, migration, `BackupCodec` v2 |
| `feat/phase02-firebase-auth` | `a79d379` | Bilingual Auth/Account Center UI & Phase 02 privacy tests |
| `feat/phase02-firebase-auth` | `f81ac6d` | Fixed analyzer getters/imports & `zizmor` `setup-node` cache finding |
| `feat/phase02-firebase-auth` | `0c3277a` | Wrapped age-gate checkbox in `Material` & aligned v2 backup assertion |
| `feat/phase02-firebase-auth` | `f4a6fc5` | Extracted dialog `TextEditingController`s into `StatefulWidget`s for safe disposal |
| `feat/phase02-firebase-auth` | `2aaf9eb681a10074c9a2c0b32131c898040e5319` | JDK 21 for Android `lintVital` & pinned FlutterFire to `firebase-ios-sdk 12.19.3` |

- `master` and `origin/master` verified at `936b7fb913304df6a7981aedccaf2cef10e7f2a7`.
- `gh release list --limit 3` confirms Latest remains **`mobile-v1.0.53`** (`2027-01-01T15:07:04Z`).
- Zero force-pushes, zero merges into `master`, zero public releases, zero production rules deployments.

---

## 3. Firebase Project Configuration Summary

### Project Selection & Spark Billing Status

| Item | Value |
| --- | --- |
| Authenticated CLI Account | `omairalattab503@gmail.com` (`firebase-tools@16.0.1` for admin; `@14.27.0` for Emulator compatibility) |
| Existing Unrelated Projects (Untouched) | `aqliya-app` (`989103078055`), `gen-lang-client-0266210677` / `strix` (`437909980765`) |
| **Dedicated CYBERELLE Project** | **`cyberelle-security`** (`projectNumber: 573531028027`, `displayName: "CYBERELLE"`) |
| Billing Plan | **Spark (free tier)** — billing **NOT** enabled, zero paid services activated |
| Default `.firebaserc` Project | `cyberelle-security` |

### Registered Mobile Applications & Native Injection

| Platform | Identifier | Firebase App ID | Fingerprints / Config File |
| --- | --- | --- | --- |
| Android | `com.nexaryx.nexaryx_security` | `1:573531028027:android:dcac020901b9062f223a1e` | Release SHA-1 `58f0e692e72fdd7425fb2840b383e77162c0e9f2` & SHA-256 `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda` registered · `mobile/firebase/google-services.json` |
| iOS | `com.nexaryx.nexaryxSecurity` | `1:573531028027:ios:07a328a0647ca599223a1e` | `mobile/firebase/GoogleService-Info.plist` (`CLIENT_ID` / `REVERSED_CLIENT_ID` absent until Google Sign-In OAuth client is enabled in Console) |
| Dart Options | Android + iOS only (`kIsWeb` returns `null`) | `DefaultFirebaseOptions.isConfigured = true` | `mobile/lib/firebase_options.dart` |

**Ephemeral CI Native Injection Strategy:** Existing scripts deterministically inject Firebase configs during native scaffolding while preserving `CYBERELLE_PLAY_BUILD` separation and existing security hardening:
- `mobile/scripts/configure_android.py`: copies `google-services.json`, wires `com.google.gms.google-services` `4.4.2`, adds Firebase / App Check / Play Integrity / Google Sign-In ProGuard keep rules, and preserves Direct APK vs Play AAB manifest policies.
- `mobile/scripts/configure_ios.py`: copies `GoogleService-Info.plist` into `ios/Runner/`, wires `GIDClientID` and `CFBundleURLTypes` automatically once present in the plist, and preserves the `privacyBlurTag` task-switcher privacy veil in `AppDelegate.swift`.

> **Note on `google-services.json` / `GoogleService-Info.plist` / `firebase_options.dart`:** These files contain standard Firebase client identifiers (API key, App ID, Project Number) and **not** privileged service-account credentials. Authorization is enforced exclusively by Firestore Security Rules and App Check. No service-account keys exist in the repository.

### Services & Firestore Region Evaluation

| Service | Status | Notes |
| --- | --- | --- |
| Firebase Authentication | SDK & UI complete; Console providers pending owner enablement | Email/Password + Google Sign-In (`googleConfigured: false` until OAuth client enabled) |
| Cloud Firestore Standard | Schema, repository & Rules complete; **API enablement pending** | `firestore.googleapis.com` returned HTTP `403` (disabled on brand-new project). Requires 1-click owner enablement before creating the `(default)` Standard database |
| Firestore Security Rules | Authored, audited (`5/5`), Emulator-tested (`11/11`) | **NOT deployed to production** (awaiting explicit owner approval after DB creation) |
| Firebase App Check | Monitoring-mode SDK wired (`FirebaseBootstrap`) | Release uses `AndroidPlayIntegrityProvider` / `AppleAppAttestWithDeviceCheckFallbackProvider`; debug strictly behind `!kReleaseMode \|\| kUseAppCheckDebug`. Do **not** enforce until real-device verification |
| Firebase Emulator Suite | Verified locally & in CI | `firebase.json`: Auth `9099`, Firestore `8080`, UI `4000`, `singleProjectMode: true` |

**Recommended Live Firestore Region:** **`eur3` (Europe multi-region)** for high availability and GDPR-aligned residency, or **`me-central1` (Doha)** if lowest Middle East / Gulf single-region latency is prioritized over multi-region SLA. Verify region selection carefully before creating `(default)` because Firestore location is immutable after creation.

### FlutterFire Dependency Pinning (Verified for Android & iOS CI)

In `mobile/pubspec.yaml`:
- `firebase_core: ^4.15.2`
- `firebase_auth: ^6.7.1`
- `cloud_firestore: ^6.10.2`
- `firebase_app_check: ^0.4.9`
- `google_sign_in: ^7.2.0`

> **Why pinned:** Newer FlutterFire majors (`firebase_core 5.3.0` / `firebase_auth 7.2.0`) pull `firebase-ios-sdk 13.3.0+` (`swift-tools-version: 6.2.0`), which fails SPM resolution on `macos-15-intel` Xcode. The pinned versions resolve cleanly to `firebase-ios-sdk 12.19.3` (`swift-tools-version: 5.9`) and compile on both Android (Temurin JDK 21) and iOS.

---

## 4. Firestore Schema & Deterministic Conflict Resolution

Exactly **4 fixed documents per authenticated user** — zero public collections, zero user discovery, zero role fields, zero gender/birthDate/email fields, zero Tier 1 data:

| Document Path | Fields & Strict Constraints | Conflict Strategy (`CloudSyncMerger`) |
| --- | --- | --- |
| `/users/{uid}` | `schemaVersion == 1`, `uid == {uid}` (immutable), `displayName` (`0..60`, no control chars), `avatarPresetId` (`null` or `0..40`), `syncEnabled` (`bool`), `ageGateConfirmedAt` (`timestamp \| null`), `createdAt` (`request.time`, immutable), `updatedAt` (`request.time`), `lastSyncAt` (`timestamp \| null`) | Preserves `createdAt` via `.update()` when already created; `updatedAt` set by server timestamp |
| `/users/{uid}/private/preferences` | `schemaVersion == 1`, `themeId` (exact 20 `CyberelleThemeId`), `legacySkin` (exact 4 `NexaryxSkin`), `lastLightThemeId` / `lastDarkThemeId` (exact 20), `fontStyle` (exact 4 `['editorial','alexandria','tajawal','cairo']`), `language` (`['ar','en']`), `updatedAt` | Last-Write-Wins (LWW) by timestamp |
| `/users/{uid}/private/learning` | `schemaVersion == 1`, `completedLessonIds` (`<=500`), `ignoredLessonIds` (`<=500`), `viewedLessonIds` (`<=500`), `bookmarkedIds` (`<=500`), `readStoryIds` (`<=100`), `threatBookmarkedIds` (`<=200`), `threatReadIds` (`<=500`), `updatedAt` | Deterministic **set union** (never loses completed lessons/bookmarks across devices) |
| `/users/{uid}/private/gamification` | `schemaVersion == 1`, `totalXp` (`int 0..1000000`), `awardedEventIds` (`<=1000`), `recentTransactions` (`<=200`), `achievements` (`map <=50`), `dailyResults` (`map <=365`), `lastLessonId` (`null` or `0..100`), `updatedAt` | Deduplicated event-ID union & deterministic XP recomputation |

---

## 5. Firestore Security Rules Audit & Emulator Verification

### Specialist Authoring & Audit Summary
- **Authored by:** `firestore-rules-author` subagent → [firestore.rules](file:///e:/personal-security-checklist-omair/firestore.rules) (`rules_version = '2'`, 369 lines).
- **Red-Team Audit (`firebase-security-rules-auditor` checklist):** **Score `5 / 5` (Secure)**
  - Root catch-all `match /{document=**} { allow read, write: if false; }`.
  - Strict owner isolation `isOwner(uid)` (`request.auth != null && request.auth.uid == uid`).
  - Anti-enumeration: `allow list: if false;` on `/users` and `/users/{uid}/private/{privateDoc}` with zero wildcard grants.
  - Create/update symmetry, `keys().hasOnly(...)` allow-listing blocking privilege escalation (`role`, `isAdmin`, `permissions`), prohibited identity fields (`gender`, `sex`, `pronouns`, `email`, `birthDate`, `birthYear`, `phoneNumber`), and Tier 1 keys (`apiKey`, `conversations`, `analysisHistory`, `trustedContact`, `incidents`).
  - Immutable `uid` and `createdAt`, `request.time` timestamp integrity, exact enum allow-lists matching Dart models, integer-only XP bounds (`0..1000000`), and Spark owner `allow delete: if isOwner(uid)` for self-service account deletion.
- **Documented Spark CEL Limitation:** Without server-side Cloud Functions (Blaze), Firestore Security Rules CEL cannot deeply validate every individual element inside arbitrary-length dynamic lists/maps; rules mitigate abuse via strict cardinality caps + Firestore's 1 MiB document ceiling. Server-authoritative XP anti-cheat remains a future Phase 04+ / Blaze enhancement if needed.

### Emulator Suite Test Results (`firebase-tools@14.27.0`, Temurin JDK 21)

Verified both locally and in CI job **`Firestore Security Rules (Emulator Suite, Zero Secrets)`** (`164739943504`):

- **Result:** **`11 / 11` passed, `0` failed, `0` skipped (`2,572.95 ms`)**
- Suites verified:
  1. **Default-Deny & Anti-Enumeration (3 tests):** unauthenticated read/write denial, `list` query denial on `/users` & `/users/{uid}/private`, unknown collections/doc IDs denied.
  2. **Strict Owner Isolation (1 test):** User A blocked from reading, updating, or deleting User B's documents.
  3. **`/users/{uid}` Profile Validation (3 tests):** valid owner CRUD, rejection of escalation/gender/email/birthDate/Tier-1 fields, rejection of `uid` mismatch / immutable `createdAt` mutation / forged `updatedAt` / control chars.
  4. **Private Preferences, Learning & Gamification (4 tests):** strict enum validation on create/update, learning cardinality caps & extra keys blocked, gamification XP bounds / no-float / map limits, atomic 4-document `WriteBatch` creation & Spark self-service deletion.

---

## 6. Authentication, Privacy, Isolation & Account Lifecycle

### Authentication (`mobile/lib/features/auth/`)
- **Clean abstractions:** `AuthGateway` interface, `FirebaseAuthGateway` (production/emulator), `UnconfiguredAuthGateway` (offline/unconfigured fallback), `InMemoryAuthGateway` (deterministic tests), `AuthController` (`ChangeNotifier`), and premium theme-aware AR/EN `AuthScreen`.
- **Guest Mode:** Zero Firebase calls, zero anonymous accounts, 100% app functionality offline.
- **Email/Password:** Registration, email verification banner & refresh, login, non-enumerating password reset, password change with recent re-authentication.
- **Google Sign-In:** Uses `google_sign_in` `7.2.0` (`initialize()` / `authenticate()` / `idToken`-only / `!kIsWeb`). Currently wired with `googleConfigured: false` in `main.dart` until the Google Sign-In OAuth client is enabled in Firebase Console and SDK config files are refreshed.
- **Neutral 18+ Age Gate (`AgeEligibilityGuard`):** RAM-only evaluation from birth year & birthday-passed confirmation; **never stores birth year or birth date** anywhere. Users under 18 retain full Guest Mode access.
- **Safe Dialog Disposal:** `_ChangePasswordDialog` and `_DeleteAccountDialog` are dedicated `StatefulWidget`s disposing `TextEditingController`s inside `State.dispose()`.

### Account Isolation, Migration & `BackupCodec` v2 (`mobile/lib/features/account/`, `mobile/lib/features/sync/`)
- **`AccountScopeManager`:** Unprefixed keys for `guest` (100% backward-compatible with `mobile-v1.0.53` upgrades) and `acct_<sha256_12(uid)>_` prefixes for signed-in accounts across `ThemeRepository`, `ProgressRepository`, `GamificationRepository`, and `ThreatContentCache`.
- **`MigrationService` & `MigrationPreviewSheet`:** Shows exact counts of eligible Tier 2 data and explicitly lists Tier 1 data staying device-only. Offers **3 explicit choices**: (1) Merge & enable cloud sync, (2) Use cloud data only, (3) Sign in without cloud sync. Write-first semantics preserve all original local data on failure so users can safely retry.
- **Opt-In Cloud Sync (`SyncController` & `FirestoreUserRepository`):** Disabled until explicitly enabled by the user; debounces coalesced updates (4s); atomic `WriteBatch` writes; 25 MiB bounded offline Firestore cache; `terminate()` + `clearPersistence()` on cleanup.
- **`BackupCodec` v2 (`user_state.dart`, `app_controller.dart`):** Emits `version: 2`, reads both v1 and v2 seamlessly, adds optional `displayName`, `readStories`, `viewedItems`, `threatBookmarks`, `threatReadIds`, and `gamification`, and strictly excludes all Tier 1 secrets.
- **Logout & Account Deletion (`AccountCenterScreen`):**
  - Logout clears active session scope and offers optional shared-device Tier 1 local wipe (`clearAllConversations()`, `removeApiKey()`, `clearHistory()`, `deleteTrustedContact()`, `deleteAllIncidentData()`).
  - Account deletion requires recent re-authentication → deletes all 4 Firestore docs → calls `user.delete()` → cleans local account scope. Partial failures are surfaced clearly with retry recovery; the UI never claims deletion succeeded until required steps complete.
- **Biometric Independence:** `AppSecurityGate`, `FLAG_SECURE`, and iOS `UIVisualEffectView` privacy veil remain completely independent of Firebase auth state.

### Data Classification Verification (Tier 1 vs. Tier 2)

| Tier | Data Categories | Cloud Upload | Automated Guard |
| --- | --- | :---: | --- |
| **Tier 1 (Device-Only)** | BASIRAH conversations, analysis history, Gemini API keys, trusted contacts, Cyber SOS incident notes, private protection records, device encryption keys | **Never** | Static test asserts `basirah/`, `protection/`, and `core/security/` **never** import Firebase or Sync |
| **Tier 2 (Opt-In Sync)** | Completed/ignored/viewed lessons, bookmarks, read stories, threat bookmarks/read IDs, XP & achievements, theme/font/language prefs, pseudonymous `displayName` / `avatarPresetId` | Only with explicit opt-in | Firestore Rules `keys().hasOnly(...)` + unit tests verifying zero `gender` / `birthDate` fields |

---

## 7. Cost & Billing Verification (Firebase Spark Only)

- **Active Plan:** Firebase Spark (no billing account linked, Blaze **never** activated).
- **Zero Paid Services Used:** No Cloud Functions, no Cloud Storage bucket uploads, no Phone/SMS Auth, no paid third-party auth add-ons, no weakened Security Rules.
- **Spark Daily Quotas Note:** Free-tier limits apply to reads/writes/deletes and Auth MAUs once launched publicly. Because sync is opt-in, debounced (`4s`), batched into 4 bounded documents, and cached offline (`25 MiB`), per-user Firestore operation volume stays minimal. Re-evaluate quotas during Phase 04/06 launch planning before enabling any paid tier.

---

## 8. Authoritative CI Verification & Build Artifacts

### Workflow Runs

| Workflow | Run ID | Commit SHA | Result | Notes |
| --- | :---: | :---: | :---: | --- |
| `NEXARYX Mobile` (`build_ios=true`) | [`53198488638`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53198488638) | `2aaf9eb681a10074c9a2c0b32131c898040e5319` | **`success`** | All 4 active jobs green; **`Publish Signed GitHub Release` skipped** |
| `🚦 CI` (Workflow review) | [`53195208402`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53195208402) | `f81ac6de6f482f369f563d30842569ba2c5e2139` | `failure` (unrelated `web/` only) | `⚙️ Workflow review` (`actionlint` + `zizmor`), `🛡️ Lint`, `🦴 Typecheck`, `☑️ Checklist data` all **`success`**; only pre-existing unrelated `web/` `Format` and sitemap `Build` failed |

### Quality Metrics Progression

| Metric | Phase 00.1 (`60c2fff`) | Phase 01 (`87f1879`) | Phase 02 (`2aaf9eb`) | Delta vs Phase 01 |
| --- | :---: | :---: | :---: | :---: |
| Analyzer errors / warnings | `0` / `0` | `0` / `0` | **`0` / `0`** *(137 Flutter 3.50.4 deprecation infos)* | Unchanged |
| Flutter unit / widget / privacy tests | `134 / 134` | `145 / 145` | **`157 / 157`** | `+12` |
| Firestore Rules Emulator tests | — | — | **`11 / 11`** (`2,572.95 ms`) | New |
| LCOV line coverage | `12,104 / 15,890` (`76.2%`) | `12,840 / 16,759` (`76.6%`) | **`13,862 / 18,705` (`74.1%`)**\* | `+1,022` covered lines (`-2.5%` ratio) |
| Direct universal APK size | — | `61.7 MB` | **`65.3 MB`** | `+3.6 MB` |
| Direct `arm64-v8a` APK size | — | `25.2 MB` | **`27.9 MB`** | `+2.7 MB` |
| Direct `armeabi-v7a` APK size | — | `22.9 MB` | **`25.6 MB`** | `+2.7 MB` |
| Direct `x86_64` APK size | — | `26.6 MB` | **`29.3 MB`** | `+2.7 MB` |
| Google Play AAB size | — | `61.1 MB` | **`65.8 MB`** | `+4.7 MB` |
| Unsigned iOS `Runner.app` size | `28.4 MB` | `28.4 MB` | **`55.6 MB`** | `+27.2 MB` *(Firebase / Firestore / GoogleSignIn SPM frameworks)* |

> **\*Coverage Ratio Note:** Covered lines grew by `+1,022` (`12,840 → 13,862`), while percentage shifted `76.6% → 74.1%` because `FirebaseBootstrap`, `FirebaseAuthGateway`, and `FirestoreUserRepository` bind directly to native Firebase SDK singletons tested through the Emulator Suite and native builds rather than mocked line-by-line in headless `flutter test`. No existing tests were removed or weakened.

### Uploaded CI Artifacts (Run `53198488638`)

| Artifact | Size (bytes) | SHA-256 Digest |
| --- | ---: | --- |
| `NEXARYX-Security-APK` | `50,928,747` | `ccb78c521882cfb0d249c15b7445eda684d15a999f1f1d3e57434b0ac83aac04` |
| `NEXARYX-Security-AAB` | `65,451,204` | `7513e694867715651bab5c8fbaede3cc6bc76fbeccf4f77caaf452ea2d09a630` |
| `NEXARYX-Security-iOS-Unsigned` (`CYBERELLE-iOS-unsigned.zip`: `22,405,361` bytes) | `22,249,676` | `fc42d951ae728af71e7e1d7dc9e5b49e7f1daece8418de6ea632a7db77bd2809` |
| `NEXARYX-Security-Debug-Symbols` | `7,674,258` | `bb45998d237febc57399b1b65eda506753f0f7288d35ada7442a3da8fdceb8fc` |
| `NEXARYX-Phase01-Theme-Screenshots` | `9,321,244` | `651f209684c74acbcefc7ecbbf16f9abaef98fd1c2ae5fdda7e6e998d7a66a16` |
| `NEXARYX-Security-Coverage` | `44,263` | `dc2b4d6eaa435aeca9af2715f3b648a32fd6f1117e229a528a9175d05bb374ae` |

### Verified Manifest Permissions & Signing Identity
- **Package / Version:** `com.nexaryx.nexaryx_security` · `versionName='1.0.69'` · `versionCode='2169'` (`minSdkVersion='24'`, `compileSdkVersion='36'`, `targetSdkVersion='36'`, `application-label:'CYBERELLE'`).
- **Direct APK:** `android.permission.REQUEST_INSTALL_PACKAGES` **present** (authorized self-update retained).
- **Play Store AAB (`CYBERELLE_PLAY_BUILD=true`, `DISTRIBUTION_CHANNEL=play`):** **`AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`** Verified merged manifest permissions: `ACCESS_NETWORK_STATE`, `INTERNET`, `USE_BIOMETRIC`, `USE_FINGERPRINT`.
- **Signing Certificate (identical on both Direct APK & Play AAB, unchanged from baseline):** `CN=NEXARYX Security, OU=Mobile, O=NEXARYX, L=Riyadh, C=SA` (4096-bit RSA, `SHA384withRSA`, SHA-1 `58:F0:E6:92:E7:2F:DD:74:25:FB:28:40:B3:83:E7:71:62:C0:E9:F2`, SHA-256 `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`).
- **Unsigned iOS (`Runner.app`):** `CFBundleIdentifier: com.nexaryx.nexaryxSecurity`, `CFBundleDisplayName: CYBERELLE`, `CFBundleShortVersionString: 1.0.69`, `CFBundleVersion: 169`, `privacyBlurTag` verified in `ios/Runner/AppDelegate.swift`, `GoogleService-Info.plist` bundled, Xcode build `677.9s`.

### Phase 02 Automated Test Inventory (`mobile/test/phase02_auth_privacy_test.dart`, 12 tests)
1. Static Tier 1 import guard (`basirah/`, `protection/`, `core/security/` never import Firebase or Sync)
2. Zero `gender` or `birthDate` fields in auth models & Firestore payloads
3. `UnconfiguredAuthGateway` offline Guest Mode boot
4. `AgeEligibilityGuard` 18+ boundary accuracy with zero persistence
5. `AuthScreen` blocks `<18` users, leaves Guest Mode open, stores nothing
6. Email sign-up, verification refresh, non-enumerating reset, password change, Google, and delete
7. `AccountScopeManager` isolation across Account A, Account B, and unprefixed legacy Guest keys
8. Migration supports all 3 choices and rolls back safely on cloud write failure
9. `CloudSyncMerger` deterministic conflict resolution & opt-in-only `SyncController`
10. `BackupCodec` v2 roundtrip, v1 backward-compat read, Tier 1 secret exclusion
11. `AccountCenterScreen` partial-failure recovery when `user.delete()` fails after cloud wipe
12. `AuthScreen`, `MigrationPreviewBody`, and `AccountCenterScreen` zero overflow at `320×568 @ 1.4×` (AR RTL & EN LTR across 5 themes)

---

## 9. Complete Changed-File Inventory (`c1a905d..2aaf9eb`)

`49 files changed, 8,437 insertions(+), 96 deletions(-)` (plus this report):

- **Firebase Config, Rules & Emulator Tests (9):** `.firebaserc`, `firebase.json`, `firestore.indexes.json`, `firestore.rules`, `firebase/rules-tests/package.json`, `firebase/rules-tests/package-lock.json`, `firebase/rules-tests/firestore.rules.test.mjs`, `mobile/firebase/google-services.json`, `mobile/firebase/GoogleService-Info.plist`
- **CI, Ignore & Native Injection (5):** `.github/workflows/mobile.yml`, `.gitignore`, `mobile/pubspec.yaml`, `mobile/scripts/configure_android.py`, `mobile/scripts/configure_ios.py`
- **Docs (1 + this report):** `docs/platform-evolution/PHASE_02_IMPLEMENTATION_PLAN.md`, `docs/platform-evolution/PHASE_02_AUTH_ACCOUNTS_REPORT.md`
- **Firebase Bootstrap & Auth (8):** `mobile/lib/firebase_options.dart`, `mobile/lib/core/firebase/firebase_bootstrap.dart`, `mobile/lib/features/auth/auth_models.dart`, `mobile/lib/features/auth/auth_gateway.dart`, `mobile/lib/features/auth/firebase_auth_gateway.dart`, `mobile/lib/features/auth/age_eligibility_guard.dart`, `mobile/lib/features/auth/auth_controller.dart`, `mobile/lib/features/auth/auth_screen.dart`
- **Account Isolation, Migration & Center UI (5):** `mobile/lib/features/account/account_scope_manager.dart`, `mobile/lib/features/account/migration_service.dart`, `mobile/lib/features/account/migration_preview_sheet.dart`, `mobile/lib/features/account/account_center_screen.dart`, `mobile/lib/features/account/account_coordinator.dart`
- **Cloud Sync (4):** `mobile/lib/features/sync/cloud_sync_models.dart`, `mobile/lib/features/sync/cloud_sync_gateway.dart`, `mobile/lib/features/sync/firestore_user_repository.dart`, `mobile/lib/features/sync/sync_controller.dart`
- **Scoped Repositories, Controllers, Backup v2 & App Wiring (15):** `mobile/lib/core/l10n/app_strings.dart`, `mobile/lib/core/theme/theme_controller.dart`, `mobile/lib/core/theme/theme_repository.dart`, `mobile/lib/data/models/user_state.dart`, `mobile/lib/data/repositories/progress_repository.dart`, `mobile/lib/features/gamification/gamification_controller.dart`, `mobile/lib/features/gamification/gamification_repository.dart`, `mobile/lib/features/threat_intel/threat_content_cache.dart`, `mobile/lib/features/threat_intel/threat_intelligence_repository.dart`, `mobile/lib/features/threat_intel/threat_radar_controller.dart`, `mobile/lib/features/settings/settings_screen.dart`, `mobile/lib/features/shell/app_shell.dart`, `mobile/lib/state/app_controller.dart`, `mobile/lib/app.dart`, `mobile/lib/main.dart`
- **Tests (2):** `mobile/test/phase01_theme_studio_test.dart`, `mobile/test/phase02_auth_privacy_test.dart`

---

## 10. Known Limitations, Remaining Owner Actions & Deferred Findings

### Remaining Project-Owner Actions (Firebase Console & Approvals)
1. **Enable Cloud Firestore API (1-click):** Open `https://console.developers.google.com/apis/api/firestore.googleapis.com/overview?project=cyberelle-security` and enable `firestore.googleapis.com`, then create the `(default)` **Standard** database in **`eur3`** (Europe multi-region) or **`me-central1`** (Doha).
2. **Enable Auth Providers in Firebase Console:** Enable **Email/Password** and **Google Sign-In** (configure OAuth consent screen & support email). Download refreshed `google-services.json` and `GoogleService-Info.plist` (containing `CLIENT_ID` / `REVERSED_CLIENT_ID`), then flip `googleConfigured: true` in `mobile/lib/main.dart`.
3. **Approve Live `firestore.rules` Deployment:** Only after `(default)` DB creation and explicit owner sign-off, run `firebase deploy --only firestore:rules --project cyberelle-security`.
4. **Configure App Check in Monitoring Mode:** Register Play Integrity (Android) and App Attest / DeviceCheck (iOS) in Firebase Console in **monitoring mode only** (do not enforce until physical Direct APK, Play AAB, and iOS testing confirm token delivery).
5. **Physical Device Validation:** Verify real-device Email/Password & Google Sign-In, email verification links, offline/online sync recovery, Guest-to-Account migration from `mobile-v1.0.53`, biometric `AppSecurityGate` + `FLAG_SECURE`, iOS privacy veil, TalkBack/VoiceOver, and `2.0×` text scaling.
6. **Legal Review (Age Threshold):** Confirm whether `18+` remains the launch threshold or whether a future legal review defines regional parental-consent handling.

### Known Technical Limitations
- **Android APK / iOS binary size growth:** Firebase Auth, Cloud Firestore, App Check, and Google Sign-In add `+2.7 MB` (`arm64-v8a`), `+4.7 MB` (AAB), and `+27.2 MB` (uncompressed unsigned iOS `Runner.app`).
- **Node 20 deprecation notice in CI:** `actions/setup-java@cf277c60eb25467037889841efdb72551f06f6c3` emits a non-blocking GitHub Actions warning noting forced Node 24 execution; monitor upstream upgrade.
- **Unrelated pre-existing `web/` CI failures:** `🎨 Format` and sitemap `Build` in `ci.yml` remain outside Phase 02 mobile scope.

### Deferred Phase 00.1 Security Findings (Still Tracked)
- **`F-05` (Medium — partial):** Biometric lock remains an app-level UI gate rather than hardware Keystore `setUserAuthenticationRequired` key binding → *Phase 05*.
- **`F-08` (Medium — deferred):** Threat manifest `contentSha256` fails open when empty; no Ed25519 signing or SPKI pinning → *Phase 04 / 05*.
- **`F-11` (Medium — partial):** `ci.yml` `--only-verified`, Dart `osv-scanner`, and `collect_threat_drafts.py` `defusedxml` / pre-redirect checks → *Phase 05*.
- **`F-12` (Low — partial):** iOS `PrivacyInfo.xcprivacy` manifest (now also covering Firebase SDK required-reason APIs) → *Phase 05 / 06*.
- **`F-15` (Info — partial):** Stream cancel hygiene & ProGuard log-stripping verification → *Phase 05*.

---

## 11. Completion Gate

### Status: **`READY WITH CONDITIONS`**

Phase 02 implementation, Firebase Spark project setup, hardened Firestore Security Rules, Emulator Suite testing, Android Direct APK + Play AAB manifest verification, and unsigned iOS compilation are **complete and 100% green on GitHub Actions** (`157/157` Flutter tests, `11/11` Emulator Rules tests, `0` analyzer errors/warnings, `AAB_PROTOBUF_MANIFEST_OK`, `Publish Signed GitHub Release` skipped).

Conditions before enabling live cloud accounts for end users or merging into `master`:
1. Complete the Firebase Console owner steps (Section 10: enable `firestore.googleapis.com` + `(default)` DB, enable Email/Password + Google Sign-In & refresh SDK configs, approve live `firestore.rules` deploy, enable App Check monitoring).
2. Perform physical Android & iOS device verification (Section 10).
3. Keep deferred Phase 00.1 findings (`F-05`, `F-08`, `F-11`, `F-12`, `F-15`) tracked through Phases 04–06.

**Stopping here per instructions — awaiting project-owner review and explicit approval before proceeding to Phase 03, deploying live production rules, or merging.**
