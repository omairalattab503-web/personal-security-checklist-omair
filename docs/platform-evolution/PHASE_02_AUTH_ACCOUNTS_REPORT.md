# CYBERELLE — Platform Evolution
## Phase 02: Privacy-First Authentication, User Accounts & Firebase Backend Report (Finalized)

**Report Date:** 2027-01-02  
**Branch:** `feat/phase02-firebase-auth` (pushed exclusively to `origin/feat/phase02-firebase-auth`)  
**Source Base Branch (`feat/phase01-premium-theme-studio`):** `c1a905dc69e4eac891352a00bfc3085783558b2e` (preserving Phase 00.1 `60c2fff` and Phase 01 `87f1879`)  
**Untouched Production Baseline (`master` / `origin/master`):** `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`mobile-v1.0.53`)  
**Prior Phase 02 Implementation Commit:** `2aaf9eb681a10074c9a2c0b32131c898040e5319` (Run [`53198488638`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53198488638))  
**CI-Verified Finalized Code Commit:** `7c38509e0a16aecb1e7904e668fcd74ecb0c0228` (Run [`53205322145`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53205322145))  
**Latest Public Release (Unchanged):** `mobile-v1.0.53`  
**Official Backend:** Firebase — **`cyberelle-security`** (`573531028027`), **Spark plan only (zero billing enabled)**  
**Live Firestore Database:** `(default)` · **`STANDARD`** (`FIRESTORE_NATIVE`) · **`me-central1` (Doha)** · `POINT_IN_TIME_RECOVERY_DISABLED`  
**Live Firestore Security Rules:** **Compiled & released** (`firestore.rules`, 369 lines, audited `5 / 5`, Emulator `11 / 11`, Live REST `24 / 24`)  
**Completion Gate Status:** **`READY WITH CONDITIONS`** *(cloud backend & CI 100% live and verified; App Check API enablement and physical Android/iOS device testing remain owner actions)*

> **Verification Disclaimer:** All Flutter static analysis, unit/widget/privacy test, coverage, Firestore Security Rules Emulator Suite, Android APK/AAB manifest & signing, unsigned iOS build, live Firebase provisioning, and 24/24 live REST verification results in this report come directly from authoritative GitHub Actions executions and verified CLI/API output. **No billing/Blaze plan was enabled, no physical Android or iOS device testing has been performed, no store submission occurred, and no public release was created.** `master`, `origin/master`, and `mobile-v1.0.53` remain completely untouched.

---

## 1. Mandatory 12-Item Final Completion Checklist

| # | Area | Status | Evidence & Notes |
| ---: | --- | :---: | --- |
| 1 | **Firebase project status** | **`COMPLETED AND VERIFIED`** | Dedicated project `cyberelle-security` (`573531028027`, displayName `"CYBERELLE"`) ACTIVE; Android (`1:573531028027:android:dcac020901b9062f223a1e`, `com.nexaryx.nexaryx_security`, release SHA-1 & SHA-256 registered) and iOS (`1:573531028027:ios:07a328a0647ca599223a1e`, `com.nexaryx.nexaryxSecurity`) verified. Unrelated projects (`aqliya-app`, `gen-lang-client-0266210677` / `strix`) untouched. |
| 2 | **Billing plan verification** | **`COMPLETED AND VERIFIED`** | Strictly **Spark (free tier)**. No billing account linked, Blaze never activated, zero Cloud Functions, zero Cloud Storage uploads, zero SMS Auth, PITR disabled. |
| 3 | **Firestore API and database region** | **`COMPLETED AND VERIFIED`** | `firestore.googleapis.com` enabled; `me-central1` (**Doha**) confirmed available in `firestore:locations`; `(default)` created `2027-01-01T21:48:46.018385Z` as `FIRESTORE_NATIVE`, `STANDARD`, `DELETE_PROTECTION_DISABLED`, `POINT_IN_TIME_RECOVERY_DISABLED`. |
| 4 | **Authentication providers** | **`COMPLETED AND VERIFIED`** | Deployed via `firebase deploy --only auth` from `firebase.json`: `anonymous: false`, `emailPassword: true`, `googleSignIn` (`oAuthBrandDisplayName: "CYBERELLE"`, `supportEmail: "omairalattab503@gmail.com"`, `authorizedRedirectUris: ["https://cyberelle-security.firebaseapp.com/__/auth/handler"]`). Live Email/Password `signUp`, `signIn`, `VERIFY_EMAIL`, `PASSWORD_RESET`, and `accounts:delete` verified (`HTTP 200`). |
| 5 | **OAuth configuration** | **`CONFIGURED BUT NOT PHYSICALLY VERIFIED`** | Refreshed via `apps:sdkconfig`: Android `google-services.json` includes `client_type: 1` (`573531028027-9bg2p80l1ulrf6jaik6q4ae9huahq4o8.apps.googleusercontent.com`, `com.nexaryx.nexaryx_security`, SHA-1 `58f0e692e72fdd7425fb2840b383e77162c0e9f2`) & Web `client_type: 3` (`573531028027-7a70b1qidaha0hin694oj4a2kha4g3hr.apps.googleusercontent.com`). iOS `GoogleService-Info.plist` includes `CLIENT_ID` (`573531028027-vr5dlakmstqe4d6iaii03qtm8c97mebf.apps.googleusercontent.com`) & `REVERSED_CLIENT_ID`; `iosClientId` added to `firebase_options.dart`; `configure_ios.py` confirmed injecting `GIDClientID` & `CFBundleURLTypes` into `ios/Runner/Info.plist` in CI run `53205322145`; `googleConfigured: true` in `main.dart`. End-to-end Google Sign-In UI consent flow awaits real devices. |
| 6 | **Security Rules deployment** | **`COMPLETED AND VERIFIED`** | Full 369-line `firestore.rules` inspected; audited **`5 / 5`**; re-tested in Emulator Suite (`11 / 11` local + CI); compiled & released via `firebase deploy --only firestore:rules --project cyberelle-security`; verified live via **`24 / 24`** REST checks (default-deny, anti-enumeration, cross-user denial, forbidden `role`/`gender`/`apiKey` denial, invalid enum denial, atomic 4-doc CRUD, Spark self-service deletion). |
| 7 | **App Check monitoring** | **`OWNER ACTION REQUIRED`** | SDK wired in monitoring mode in `firebase_bootstrap.dart` (`AndroidPlayIntegrityProvider` / `AppleAppAttestWithDeviceCheckFallbackProvider` in release; debug provider strictly behind `!kReleaseMode \|\| kUseAppCheckDebug`). Live CLI registration returned `HTTP 403` because `firebaseappcheck.googleapis.com` is not yet enabled on `cyberelle-security` (CLI does not auto-enable it). Enable API at `https://console.developers.google.com/apis/api/firebaseappcheck.googleapis.com/overview?project=cyberelle-security`, then register Play Integrity (`--allow-unrecognized-version --no-require-licensed`) and iOS App Attest / DeviceCheck (Apple Team ID / `.p8` key). **Enforcement remains OFF.** |
| 8 | **Cloud synchronization** | **`CONFIGURED BUT NOT PHYSICALLY VERIFIED`** | Live atomic 4-doc batch create, owner GET, enum rejection, and delete verified via REST against `me-central1`. Opt-in-only `SyncController` (4s debounce) and deterministic `CloudSyncMerger` (set union / deduped XP / LWW prefs) verified in automated tests. Real-device offline→online reconnect sync awaits physical testing. |
| 9 | **Account lifecycle** | **`CONFIGURED BUT NOT PHYSICALLY VERIFIED`** | Live Email/Password create, sign-in, `VERIFY_EMAIL` / `PASSWORD_RESET` OOB, 4-doc deletion & `accounts:delete` verified with zero residue. Guest isolation, `AccountScopeManager` A/B/Guest prefixes, 3-choice Migration Preview + rollback, `BackupCodec` v1/v2, and partial-failure deletion recovery verified in automated tests. End-to-end UI flow awaits physical testing. |
| 10 | **Physical device testing** | **`OWNER ACTION REQUIRED`** | `adb devices -l` returned **0 devices**; host OS is Windows (`Microsoft Windows NT 10.0.22621.0`) with no iOS device/Xcode. See Section 9 for the complete step-by-step Owner Physical-Device Execution Checklist. |
| 11 | **CI/CD results** | **`COMPLETED AND VERIFIED`** | `NEXARYX Mobile` (`build_ios=true`) run [`53205322145`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53205322145) on `7c38509` passed all 4 active jobs (**`success`** in `12m46s`); `Publish Signed GitHub Release` **`skipped`**. Workflow review (`🚦 CI` run [`53195208402`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53195208402)) passed (`actionlint` + `zizmor`). |
| 12 | **Remaining limitations** | **`OWNER ACTION REQUIRED`** | App Check API enablement + Apple Team ID / `.p8` key; physical Android (Direct APK + Play AAB) & iOS testing; legal review of the `18+` threshold; deferred Phase 00.1 findings (`F-05`, `F-08`, `F-11`, `F-12`, `F-15`); binary size growth; non-blocking `setup-java@v4` Node 20 deprecation warning; unrelated pre-existing `web/` `Format` / sitemap `Build` failures. |

---

## 2. Executive Summary

Phase 02 and its **Phase 02 Finalization** pass deliver a fully live, zero-billing **Firebase Spark** backend for CYBERELLE while preserving offline-first **Guest Mode**, all 20 Phase 01 themes and approved branding, Arabic RTL / English LTR parity, biometric `AppSecurityGate` independence, and strict Tier 1 / Tier 2 privacy isolation:

- **Provisioned & Live (`cyberelle-security` / `573531028027`):** `firestore.googleapis.com` enabled, `(default)` **Standard** Firestore database created in **`me-central1` (Doha)**, **Email/Password** & **Google Sign-In** enabled (`anonymous: false`), native Android & iOS OAuth client configs refreshed and wired (`googleConfigured: true`), and audited `firestore.rules` **deployed live**.
- **Verified Live (`24 / 24` checks, zero residue):** Temporary REST verification confirmed default-deny, anti-enumeration, cross-user rejection, forbidden `role` / `gender` / `apiKey` rejection, invalid `themeId` rejection, Email/Password signUp/signIn/`VERIFY_EMAIL`/`PASSWORD_RESET`, atomic 4-doc CRUD, Spark self-service deletion, and full `accounts:delete` cleanup.
- **Verified in CI (Run [`53205322145`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53205322145), `7c38509`):** **`0` analyzer errors, `0` warnings**, **`157 / 157` Flutter tests**, **`11 / 11` Firestore Emulator tests**, **`13,862 / 18,705` (`74.1%`) LCOV**, Direct APK + Play AAB (`AAB_PROTOBUF_MANIFEST_OK`, unchanged signing cert), and unsigned iOS `Runner.app` (`55.6 MB`) with confirmed `GoogleService-Info.plist` + `Info.plist` OAuth injection. `Publish Signed GitHub Release` was **skipped**.

---

## 3. Git Lineage & Safety Verification

| Ref / Commit | SHA | Role |
| --- | --- | --- |
| `master` / `origin/master` | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` | Untouched production baseline (`mobile-v1.0.53`) |
| `feat/phase01-premium-theme-studio` | `c1a905dc69e4eac891352a00bfc3085783558b2e` | Untouched Phase 01 base commit |
| `feat/phase02-firebase-auth` | `4958a62` | Approved Firebase-backed Phase 02 implementation plan |
| `feat/phase02-firebase-auth` | `e2cc766` | Spark project config, hardened `firestore.rules`, Emulator CI |
| `feat/phase02-firebase-auth` | `7d1328e` | Privacy-first Auth, 18+ age gate, isolation, migration, `BackupCodec` v2 |
| `feat/phase02-firebase-auth` | `a79d379` | Bilingual Auth/Account Center UI & Phase 02 privacy tests |
| `feat/phase02-firebase-auth` | `f81ac6d` | Fixed analyzer getters/imports & `zizmor` `setup-node` cache finding |
| `feat/phase02-firebase-auth` | `0c3277a` | Wrapped age-gate checkbox in `Material` & aligned v2 backup assertion |
| `feat/phase02-firebase-auth` | `f4a6fc5` | Extracted dialog `TextEditingController`s into `StatefulWidget`s for safe disposal |
| `feat/phase02-firebase-auth` | `2aaf9eb681a10074c9a2c0b32131c898040e5319` | JDK 21 for Android `lintVital` & pinned FlutterFire (`firebase-ios-sdk 12.19.3`) — Run `53198488638` |
| `feat/phase02-firebase-auth` | `2f7b28f7afe8b63d25471ce92d66df53c594c072` | Initial Phase 02 report |
| `feat/phase02-firebase-auth` | `7c38509e0a16aecb1e7904e668fcd74ecb0c0228` | **Finalization:** `firebase.json` auth block, refreshed Android/iOS OAuth configs, `iosClientId`, `googleConfigured: true` — Run `53205322145` |

- Zero force-pushes, zero merges into `master`, zero public releases; Latest release remains **`mobile-v1.0.53`**.

---

## 4. Firebase Project, Firestore DB & OAuth Configuration

### Project & Billing Status

| Item | Value |
| --- | --- |
| Authenticated CLI Account | `omairalattab503@gmail.com` (`firebase-tools@16.0.1` admin; `@14.27.0` Emulator) |
| Unrelated Projects (Untouched) | `aqliya-app` (`989103078055`), `gen-lang-client-0266210677` / `strix` (`437909980765`) |
| **Dedicated Project** | **`cyberelle-security`** (`573531028027`, `"CYBERELLE"`) |
| Billing Plan | **Spark (free tier)** — zero billing account linked, Blaze never activated |
| `(default)` Firestore DB | `FIRESTORE_NATIVE` · `STANDARD` · **`me-central1` (Doha)** · Created `2027-01-01T21:48:46.018385Z` · `POINT_IN_TIME_RECOVERY_DISABLED` |
| Live Security Rules | `firestore.rules` (369 lines) deployed via `firebase deploy --only firestore:rules --project cyberelle-security` |

### Registered Apps & OAuth Clients

| Platform | Identifier | Firebase App ID | Verified OAuth / Config Details |
| --- | --- | --- | --- |
| Android | `com.nexaryx.nexaryx_security` | `1:573531028027:android:dcac020901b9062f223a1e` | Release SHA-1 `58f0e692e72fdd7425fb2840b383e77162c0e9f2` & SHA-256 `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda` registered · Android OAuth `573531028027-9bg2p80l1ulrf6jaik6q4ae9huahq4o8.apps.googleusercontent.com` (`client_type: 1`) · Web OAuth `573531028027-7a70b1qidaha0hin694oj4a2kha4g3hr.apps.googleusercontent.com` (`client_type: 3`) · `mobile/firebase/google-services.json` |
| iOS | `com.nexaryx.nexaryxSecurity` | `1:573531028027:ios:07a328a0647ca599223a1e` | `CLIENT_ID`: `573531028027-vr5dlakmstqe4d6iaii03qtm8c97mebf.apps.googleusercontent.com` · `REVERSED_CLIENT_ID`: `com.googleusercontent.apps.573531028027-vr5dlakmstqe4d6iaii03qtm8c97mebf` · `mobile/firebase/GoogleService-Info.plist` + `iosClientId` in `mobile/lib/firebase_options.dart` |
| Dart Config | Android + iOS only (`kIsWeb` returns `null`) | `DefaultFirebaseOptions.isConfigured = true` | `googleConfigured: true` in `mobile/lib/main.dart` |

**Ephemeral CI Native Injection:**
- `mobile/scripts/configure_android.py`: copies `google-services.json`, wires `com.google.gms.google-services` `4.4.2`, adds Firebase / App Check / Play Integrity / Google Sign-In ProGuard keep rules, preserves `CYBERELLE_PLAY_BUILD` manifest policy.
- `mobile/scripts/configure_ios.py`: copies `GoogleService-Info.plist`, confirmed in CI run `53205322145` patching `ios/Runner/Info.plist` with `GIDClientID` & `CFBundleURLTypes` (`REVERSED_CLIENT_ID`), preserves `privacyBlurTag` in `AppDelegate.swift`.

### FlutterFire Dependency Pinning (`mobile/pubspec.yaml`)
- `firebase_core: ^4.15.2`, `firebase_auth: ^6.7.1`, `cloud_firestore: ^6.10.2`, `firebase_app_check: ^0.4.9`, `google_sign_in: ^7.2.0` (resolves cleanly to `firebase-ios-sdk 12.19.3` / `swift-tools-version: 5.9` on `macos-15-intel` Xcode and builds cleanly on Android Temurin JDK 21).

---

## 5. Firestore Schema, Rules Audit & Live 24/24 Verification

### 4-Document Fixed Schema (Zero Public Collections / Zero Tier 1 Data)

| Document Path | Fields & Strict Constraints | Conflict Strategy (`CloudSyncMerger`) |
| --- | --- | --- |
| `/users/{uid}` | `schemaVersion == 1`, `uid == {uid}` (immutable), `displayName` (`0..60`, no control chars), `avatarPresetId` (`null` or `0..40`), `syncEnabled` (`bool`), `ageGateConfirmedAt` (`timestamp \| null`), `createdAt` (`request.time`, immutable), `updatedAt` (`request.time`), `lastSyncAt` (`timestamp \| null`) | Preserves `createdAt` via `.update()`; server timestamp `updatedAt` |
| `/users/{uid}/private/preferences` | `schemaVersion == 1`, `themeId` (exact 20 `CyberelleThemeId`), `legacySkin` (exact 4 `NexaryxSkin`), `lastLightThemeId` / `lastDarkThemeId` (exact 20), `fontStyle` (exact 4 `['editorial','alexandria','tajawal','cairo']`), `language` (`['ar','en']`), `updatedAt` | Last-Write-Wins (LWW) |
| `/users/{uid}/private/learning` | `schemaVersion == 1`, `completedLessonIds` (`<=500`), `ignoredLessonIds` (`<=500`), `viewedLessonIds` (`<=500`), `bookmarkedIds` (`<=500`), `readStoryIds` (`<=100`), `threatBookmarkedIds` (`<=200`), `threatReadIds` (`<=500`), `updatedAt` | Deterministic **set union** |
| `/users/{uid}/private/gamification` | `schemaVersion == 1`, `totalXp` (`int 0..1000000`), `awardedEventIds` (`<=1000`), `recentTransactions` (`<=200`), `achievements` (`map <=50`), `dailyResults` (`map <=365`), `lastLessonId` (`null` or `0..100`), `updatedAt` | Deduplicated event-ID union & deterministic XP recomputation |

### Security Rules Audit & Deployment
- **Authored by:** `firestore-rules-author` subagent → [firestore.rules](file:///e:/personal-security-checklist-omair/firestore.rules) (369 lines, `rules_version = '2'`).
- **Audit Score (`firebase-security-rules-auditor`):** **`5 / 5` (Secure)** — root catch-all deny, `isOwner(uid)`, `allow list: if false` on `/users` & `/users/{uid}/private`, create/update symmetry, `keys().hasOnly(...)` blocking `role`/`isAdmin`/`permissions`/`gender`/`sex`/`pronouns`/`email`/`birthDate`/`birthYear`/`phoneNumber`/Tier-1 keys, immutable `uid`/`createdAt`, integer-only XP bounds, Spark owner `allow delete: if isOwner(uid)`.
- **Emulator Re-Verification (after `firebase.json` `"auth"` block):** `firebase-tools@14.27.0` passed **`11 / 11`, `0` failed** locally (`7,960.8 ms`) and in CI (`3,269.88 ms`).
- **Live Release:** `firebase deploy --only firestore:rules --project cyberelle-security` → compiled & released cleanly to `cloud.firestore`.
- **Spark CEL Limitation:** Dynamic list/map element-level validation relies on cardinality caps + Firestore's 1 MiB document ceiling until server-side Cloud Functions are approved in a future phase.

### Live Production REST Smoke Verification (`24 / 24` Passed, Zero Residue)

Executed against live `cyberelle-security` (`me-central1`) using a disposable `cyberelle-smoke-<ts>@example.invalid` account (script not committed, zero secrets logged, **full cleanup verified**):

| Category | Check | Result |
| --- | --- | :---: |
| Default-Deny | Unauthenticated `GET /users/probe` & `LIST /users` | `HTTP 403` (**PASS**) |
| Auth Lifecycle | Email/Password `signUp`, `signIn`, `VERIFY_EMAIL` `sendOobCode`, `PASSWORD_RESET` `sendOobCode` | `HTTP 200` × 4 (**PASS**) |
| Anti-Enumeration | Authenticated `LIST /users` & `LIST /users/{uid}/private` | `HTTP 403` × 2 (**PASS**) |
| Isolation | Cross-user `GET /users/other-user-id-probe` | `HTTP 403` (**PASS**) |
| Prohibited Fields | Writes with `role`, `gender`, and Tier-1 `apiKey` | `HTTP 403` × 3 (**PASS**) |
| Atomic 4-Doc CRUD | Atomic `:commit` create of all 4 valid docs + owner `GET` × 4 | `HTTP 200` × 5 (**PASS**) |
| Enum Enforcement | Invalid `themeId: "notARealTheme"` on `preferences` update | `HTTP 403` (**PASS**) |
| Deletion & Cleanup | Owner `DELETE` all 4 docs (`HTTP 200` × 4), post-delete `GET` (`HTTP 404`), `accounts:delete` (`HTTP 200`) | **PASS** (zero residue) |

---

## 6. Privacy, Account Lifecycle & Tier 1 / Tier 2 Separation

- **Guest Mode:** Zero Firebase calls, zero anonymous accounts (`anonymous: false`), 100% offline functionality.
- **Neutral 18+ Age Gate (`AgeEligibilityGuard`):** RAM-only evaluation; **never stores birth year or birth date**. Under-18 users retain full Guest Mode.
- **Account Isolation & Migration:** `AccountScopeManager` preserves unprefixed legacy keys for `guest` (`mobile-v1.0.53` upgrade compatibility) and isolates signed-in accounts under `acct_<sha256_12(uid)>_`. `MigrationPreviewSheet` shows exact counts, lists Tier 1 staying device-only, offers 3 explicit choices (merge & sync / cloud only / sign in without sync), and uses write-first rollback.
- **Opt-In Cloud Sync & `BackupCodec` v2:** Sync disabled until explicitly enabled (`4s` debounce, `25 MiB` bounded cache). `BackupCodec` emits `version: 2`, reads v1 & v2, excludes all Tier 1 secrets.
- **Logout & Account Deletion:** Optional shared-device Tier 1 local wipe on logout; ordered recent re-auth → 4-doc cloud delete → `user.delete()` → local scope cleanup, with clear partial-failure retry recovery.
- **Biometric Independence:** `AppSecurityGate`, `FLAG_SECURE`, and iOS `UIVisualEffectView` privacy veil remain independent of Firebase Auth.
- **Tier 1 Automated Guard:** Static test confirms `basirah/`, `protection/`, and `core/security/` **never** import Firebase or Sync; zero `gender`/`birthDate` fields in auth models or Firestore payloads.

---

## 7. Authoritative CI Verification & Build Artifacts

### Workflow Runs

| Workflow | Run ID | Commit SHA | Result | Notes |
| --- | :---: | :---: | :---: | --- |
| **`NEXARYX Mobile` (`build_ios=true`) — Final** | [`53205322145`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53205322145) | `7c38509e0a16aecb1e7904e668fcd74ecb0c0228` | **`success`** | All 4 active jobs green (`12m46s`); **`Publish Signed GitHub Release` skipped** |
| `NEXARYX Mobile` (`build_ios=true`) — Baseline | [`53198488638`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53198488638) | `2aaf9eb681a10074c9a2c0b32131c898040e5319` | **`success`** | Prior verified build before OAuth config refresh |
| `🚦 CI` (Workflow review) | [`53195208402`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53195208402) | `f81ac6de6f482f369f563d30842569ba2c5e2139` | `failure` (unrelated `web/` only) | `⚙️ Workflow review` (`actionlint` + `zizmor`), `🛡️ Lint`, `🦴 Typecheck`, `☑️ Checklist data` all **`success`** |

### Quality Metrics Progression

| Metric | Phase 00.1 (`60c2fff`) | Phase 01 (`87f1879`) | Phase 02 Final (`7c38509`) | Delta vs Phase 01 |
| --- | :---: | :---: | :---: | :---: |
| Analyzer errors / warnings | `0` / `0` | `0` / `0` | **`0` / `0`** *(137 Flutter 3.50.4 deprecation infos)* | Unchanged |
| Flutter unit / widget / privacy tests | `134 / 134` | `145 / 145` | **`157 / 157`** | `+12` |
| Firestore Rules Emulator tests | — | — | **`11 / 11`** (`3,269.88 ms`) | New |
| Live REST production smoke checks | — | — | **`24 / 24`** (zero residue) | New |
| LCOV line coverage | `12,104 / 15,890` (`76.2%`) | `12,840 / 16,759` (`76.6%`) | **`13,862 / 18,705` (`74.1%`)**\* | `+1,022` covered lines |
| Direct universal APK size | — | `61.7 MB` | **`65.3 MB`** | `+3.6 MB` |
| Direct `arm64-v8a` APK size | — | `25.2 MB` | **`27.9 MB`** | `+2.7 MB` |
| Direct `armeabi-v7a` APK size | — | `22.9 MB` | **`25.7 MB`** | `+2.8 MB` |
| Direct `x86_64` APK size | — | `26.6 MB` | **`29.3 MB`** | `+2.7 MB` |
| Google Play AAB size | — | `61.1 MB` | **`65.8 MB`** | `+4.7 MB` |
| Unsigned iOS `Runner.app` size | `28.4 MB` | `28.4 MB` | **`55.6 MB`** | `+27.2 MB` |

> **\*Coverage Ratio Note:** Covered lines grew `+1,022` (`12,840 → 13,862`); ratio shifted `76.6% → 74.1%` because `FirebaseBootstrap`, `FirebaseAuthGateway`, and `FirestoreUserRepository` bind directly to Firebase SDK singletons exercised via the Emulator Suite, live REST checks, and native builds.

### Uploaded CI Artifacts (Run `53205322145`)

| Artifact | Size (bytes) | SHA-256 Digest |
| --- | ---: | --- |
| `NEXARYX-Security-APK` | `50,936,718` | `49e8a196402c9b85d7e5003682d9507e70c4cd867cb54d451cd3ee62c4b50c61` |
| `NEXARYX-Security-AAB` | `65,462,733` | `297d2396d4d6b88f6a822c4957a27d195652da99fed17187498081ce5aee26be` |
| `NEXARYX-Security-iOS-Unsigned` (`CYBERELLE-iOS-unsigned.zip`: `22,405,371` bytes) | `22,249,080` | `cea80d75b6ad6b650c4c70bacc805466820b7d4333760d51fe2d3be7794dce09` |
| `NEXARYX-Security-Debug-Symbols` | `7,676,305` | `3046df4ed781d473953c63ff505b37e7a68debbd962dfb697dbf677d9f2d7b42` |
| `NEXARYX-Phase01-Theme-Screenshots` | `9,321,244` | `3061aa42ed935943ba2b264d5fee7bceb23b769ac5e5bbe21a5c1d0613ee69b1` |
| `NEXARYX-Security-Coverage` | `44,318` | `73b75e861d3a785adfb3187a26dfbaa961a91b0fb4645f4f7ae9f676df151fc2` |

### Verified Manifest Permissions & Signing Identity (`1.0.70` / `2170`)
- **Direct APK:** `com.nexaryx.nexaryx_security`, `versionCode='2170'`, `versionName='1.0.70'`, `compileSdkVersion='36'`, `android.permission.REQUEST_INSTALL_PACKAGES` **present**.
- **Play Store AAB (`CYBERELLE_PLAY_BUILD=true`, `DISTRIBUTION_CHANNEL=play`):** **`AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`**
- **Signing Certificate (unchanged, identical on APK & AAB):** SHA-1 `58:F0:E6:92:E7:2F:DD:74:25:FB:28:40:B3:83:E7:71:62:C0:E9:F2` · SHA-256 `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`.
- **Unsigned iOS (`Runner.app` `55.6 MB`):** `CFBundleIdentifier: com.nexaryx.nexaryxSecurity`, `CFBundleDisplayName: CYBERELLE`, `CFBundleShortVersionString: 1.0.70`, `CFBundleVersion: 170`, `firebase=[GoogleService-Info.plist, Info.plist]` confirming OAuth injection, `privacyBlurTag` verified, Xcode `272.6s`.

---

## 8. Changed-File Inventory (Phase 02 + Finalization vs `c1a905d`)

- **Core Phase 02 (`c1a905d..2aaf9eb`, `49` files):** `.firebaserc`, `firebase.json`, `firestore.indexes.json`, `firestore.rules`, `firebase/rules-tests/{package.json,package-lock.json,firestore.rules.test.mjs}`, `mobile/firebase/{google-services.json,GoogleService-Info.plist}`, `.github/workflows/mobile.yml`, `.gitignore`, `mobile/pubspec.yaml`, `mobile/scripts/{configure_android.py,configure_ios.py}`, `mobile/lib/firebase_options.dart`, `mobile/lib/core/firebase/firebase_bootstrap.dart`, `mobile/lib/features/auth/*` (6 files), `mobile/lib/features/account/*` (5 files), `mobile/lib/features/sync/*` (4 files), scoped repositories/controllers/BackupCodec v2/UI wiring (15 files), `mobile/test/{phase01_theme_studio_test.dart,phase02_auth_privacy_test.dart}`, `docs/platform-evolution/PHASE_02_IMPLEMENTATION_PLAN.md`.
- **Finalization delta (`2f7b28f..7c38509`, `5` files, `+51 / -5`):** `firebase.json`, `mobile/firebase/google-services.json`, `mobile/firebase/GoogleService-Info.plist`, `mobile/lib/firebase_options.dart`, `mobile/lib/main.dart`.
- **Updated report:** `docs/platform-evolution/PHASE_02_AUTH_ACCOUNTS_REPORT.md`.

---

## 9. Owner Physical-Device Execution Checklist & Remaining Actions

### A. Firebase App Check (Monitoring Mode Only — Owner Action)
1. Open `https://console.developers.google.com/apis/api/firebaseappcheck.googleapis.com/overview?project=cyberelle-security` and enable **Firebase App Check API**.
2. Register Android **Play Integrity** (monitoring-compatible with Direct APK & Play AAB):
   ```powershell
   npx -y firebase-tools@16.0.1 appcheck:providers:set play-integrity --app 1:573531028027:android:dcac020901b9062f223a1e --token-ttl 1h --allow-unrecognized-version --no-require-licensed --project cyberelle-security
   ```
3. Register iOS **App Attest** (requires Apple Team ID linked to the iOS app in Console) and optional **DeviceCheck** fallback (Apple `.p8` key + Key ID):
   ```powershell
   npx -y firebase-tools@16.0.1 appcheck:providers:set app-attest --app 1:573531028027:ios:07a328a0647ca599223a1e --token-ttl 1h --project cyberelle-security
   ```
4. **Do NOT enforce App Check** until real-device monitoring confirms clean token delivery on Direct APK, Play AAB, and iOS.

### B. Android Physical Device Checklist (Direct APK & Play AAB)
1. **Upgrade path (`mobile-v1.0.53` → `1.0.70` Direct APK):** Install over existing `mobile-v1.0.53` data; verify all lessons, bookmarks, XP, achievements, theme, and encrypted BASIRAH/SOS records remain intact in Guest Mode (offline, airplane mode).
2. **Play AAB check (internal test track):** Confirm no self-update UI or `REQUEST_INSTALL_PACKAGES` permission appears.
3. **18+ Age Gate & Auth:** Test under-18 input (blocked with Guest Mode intact, zero persistence on relaunch); Email/Password registration, verification email receipt/refresh, password reset email, logout, login; **Google Sign-In** end-to-end consent flow with release-signed APK.
4. **Migration & Account Isolation:** Trigger 3-choice Migration Preview with local Guest progress; verify merge & cloud sync in `me-central1` Firestore Console; sign into a second account and verify zero cross-account local leakage.
5. **Offline → Online Sync & Tier 1 Exclusion:** Complete a lesson in airplane mode, reconnect, tap **Sync Now**, confirm Firestore `learning` doc updates and **zero** BASIRAH/API key/SOS/trusted-contact fields appear in Firestore.
6. **Account Deletion:** Re-authenticate and delete the test account; confirm all 4 Firestore docs + Auth account are deleted cleanly.
7. **Security, UX & A11y:** Verify `AppSecurityGate` biometric lock on pushed routes/dialogs, `FLAG_SECURE` screenshot/recents blocking, `BackupCodec` v2 export & import, AR RTL & EN LTR across light/dark themes, TalkBack, and `2.0×` system font scaling.

### C. iOS Physical Device Checklist (Signed Archive / TestFlight)
1. Configure Apple Developer signing, Team ID, and provisioning for `com.nexaryx.nexaryxSecurity`.
2. Verify **Google Sign-In** OAuth callback via `REVERSED_CLIENT_ID` URL scheme (`com.googleusercontent.apps.573531028027-vr5dlakmstqe4d6iaii03qtm8c97mebf`).
3. Verify Email/Password flows, Guest Mode offline, Migration Preview, opt-in Cloud Sync, Account Deletion, and `BackupCodec` v2.
4. Verify Face ID / Touch ID `AppSecurityGate`, `UIVisualEffectView` task-switcher privacy veil, `KeychainInstallGuard` fresh-install wipe vs upgrade preservation, VoiceOver, and SafeArea layout.

### D. Legal & Deferred Phase 00.1 Items (Still Tracked)
- Confirm **`18+`** self-service age threshold with legal review prior to public launch.
- **`F-05`** (hardware Keystore binding), **`F-08`** (Ed25519/SPKI threat manifest pinning), **`F-11`** (`ci.yml` / `osv-scanner` / `defusedxml`), **`F-12`** (`PrivacyInfo.xcprivacy` including Firebase required-reason APIs), **`F-15`** (stream cancel hygiene & ProGuard log stripping) → *Phases 04–06*.
- Non-blocking CI notices: `actions/setup-java@v4` Node 20 deprecation warning; unrelated pre-existing `web/` `Format` / sitemap `Build` failures.

---

## 10. Completion Gate

### Status: **`READY WITH CONDITIONS`**

All Phase 02 implementation, Firebase Spark provisioning (`cyberelle-security`, `me-central1` Doha), Auth provider enablement, OAuth config refresh, live `firestore.rules` deployment, `24 / 24` live REST verification checks (zero residue), and full GitHub Actions validation (Run [`53205322145`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53205322145), `157/157` Flutter, `11/11` Emulator, `0` errors/warnings, APK/AAB/iOS green, `release` skipped) are **complete and verified**.

Conditions remaining before public launch / merging into `master`:
1. Enable `firebaseappcheck.googleapis.com` and register Play Integrity + App Attest/DeviceCheck in **monitoring mode only** (Section 9A).
2. Execute the **Owner Physical-Device Execution Checklist** on real Android and iOS devices (Sections 9B & 9C).
3. Complete legal review of the `18+` threshold and continue tracking deferred Phase 00.1 items (`F-05`, `F-08`, `F-11`, `F-12`, `F-15`).

**Stopping here — awaiting project-owner review and explicit approval before merging into `master`, publishing a release, or starting Phase 03.**
