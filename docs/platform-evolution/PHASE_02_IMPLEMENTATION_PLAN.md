# CYBERELLE — Platform Evolution
## Phase 02: Privacy-First Authentication & User Accounts — Implementation Plan (Firebase Backend)

**Plan Date:** 2027-01-01  
**Status:** **REVISED — AWAITING PROJECT-OWNER APPROVAL (NO IMPLEMENTATION STARTED)**  
**Current Branch:** `feat/phase01-premium-theme-studio` (`c1a905dc69e4eac891352a00bfc3085783558b2e`)  
**Phase 00.1 Hardened Ancestor:** `60c2fffa2919bc2d5bc4ebe6abec83039b169625`  
**Untouched Production Baseline (`master` / `origin/master`):** `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`mobile-v1.0.53`)  
**Official Backend Decision:** **Firebase** (Authentication · Cloud Firestore · Security Rules · App Check · Emulator Suite)

> [!IMPORTANT]
> **Architecture Correction:** This revised plan supersedes any prior draft that omitted Firebase or treated it as optional. **Firebase is the officially approved primary backend for CYBERELLE** throughout Platform Evolution. No production code, dependencies, native files, Git branches, or live Firebase resources have been created or modified during planning.

---

## 1. Executive Summary & Official Backend Decision

### 1.1 Approved Primary Backend
CYBERELLE adopts the following official Firebase stack for Phase 02 (targeting **Firebase Spark — zero billing**):

| Service | Role in Phase 02 |
| --- | --- |
| **Firebase Authentication** | User identity (Email/Password + Google Sign-In where configured). Pure local Guest Mode remains the default with zero forced registration. |
| **Cloud Firestore (Standard Edition)** | Optional cloud database for private user profiles and opt-in **Tier 2** cross-device synchronization. |
| **Firebase Security Rules** | Server-enforced default-deny authorization, strict schema validation, anti-enumeration, and per-user data isolation. |
| **Firebase App Check** | Application attestation (Play Integrity on Android, App Attest / DeviceCheck on iOS, Debug provider strictly for dev/test) rolled out metrics-first. |
| **Firebase Emulator Suite** | Local and automated GitHub Actions backend & Security Rules testing with zero production credentials or billing. |

### 1.2 Phase 02 Scope (All 12 Required Deliverables)
1. **Firebase Authentication** integration behind testable `AuthGateway` abstractions.
2. **Guest access** without mandatory cloud registration (offline-first default).
3. **Email/password authentication** (sign-up, email verification, sign-in, non-enumerating password reset, password change, re-authentication).
4. **Google Sign-In** (`google_sign_in` 7.x+) where configured and supported.
5. **Private pseudonymous user profiles** (no public discovery, no gender fields, no client-writable roles).
6. **Secure authentication state management** (`AuthController` cleanly decoupled from `BiometricAuthenticationController` and `ThemeController`).
7. **Optional local-to-cloud account migration** with an explicit **Guest-to-Account Migration Preview** modal.
8. **Firestore data models and repository architecture** (Spark-efficient 4-document layout per user).
9. **Default-deny Firestore Security Rules** (`rules_version = '2'`, authored via `firestore-rules-author` and audited via `firebase-security-rules-auditor`).
10. **Account-specific data isolation** (`AccountScopeManager` namespacing local caches per `uid` hash vs `guest`).
11. **Secure logout and in-app account deletion** (mandatory Play Store / App Store compliance + `BackupCodec` v2 data export).
12. **Optional cross-device synchronization** (opt-in only, debounced writes, deterministic conflict resolution, offline persistence).

### 1.3 Non-Negotiable Preservation Constraints
Phase 02 must preserve verbatim:
- **CYBERELLE** brand name, official logo artwork, fixed 5-stop `brandGradient`, app icon, and approved original mascot.
- All **20 themes (8 Light · 12 Dark)** including the **4 byte-for-byte original palettes** (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`) and isolated Theme Studio previews.
- All **258 educational lessons (12 sections), 9 curated stories, 5 guides**, learning pathways, XP, achievements, and bookmarks.
- **BASIRAH AI** (BYOK Gemini, `LocalEncryptedStore` AES-256-GCM, `BasirahPrivacyGuard`, hardened `GeminiApiClient`).
- **Protection Center, Cyber SOS, trusted contact vault**, and **Threat Radar**.
- **Cyber Guardian** (`AppSecurityGate`, `FLAG_SECURE`, iOS task-switcher blur veil, biometric-gated disable).
- **Arabic RTL and English LTR** full parity and offline-first usability.
- **Existing Android package ID (`com.nexaryx.nexaryx_security`), iOS bundle ID (`com.nexaryx.nexaryxSecurity`), and release signing identity.**
- **Zero gender fields** in any auth, profile, Firestore, or backup schema.
- **Zero premature Phase 03/04 features** (no personalized onboarding overhaul, no avatar packs, no Admin Portal, no publishing CMS, no FCM).

---

## 2. Repository & Existing Firebase Configuration Inspection

Verified directly against `e:\personal-security-checklist-omair` on `feat/phase01-premium-theme-studio` (`c1a905dc69e4eac891352a00bfc3085783558b2e`):

| Check | Verified Result |
| --- | --- |
| `firebase.json` / `.firebaserc` | **Absent** |
| `firestore.rules` / `firestore.indexes.json` | **Absent** |
| `mobile/lib/firebase_options.dart` | **Absent** |
| `google-services.json` / `GoogleService-Info.plist` | **Absent** |
| `mobile/pubspec.yaml` Firebase deps | **None** (only `shared_preferences`, `url_launcher`, `http`, `crypto`, `local_auth`, `flutter_secure_storage`, `image_picker`, `cryptography`) |
| Repo mentions of `firebase` (outside `docs/platform-evolution/` & `web/node_modules/@builder.io/qwik*` starter templates) | **None** |
| Local Firebase CLI config (`~/.config/configstore/firebase-tools.json`) | **Absent** (`node`/`npx` present; `firebase` not globally installed) |
| Local env vars (`FIREBASE_TOKEN`, `GOOGLE_APPLICATION_CREDENTIALS`) | **Not set** |
| GitHub Actions secrets | Only `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` — **zero Firebase secrets** |
| GitHub Actions variables | **None** |
| Existing Android `applicationId` | `com.nexaryx.nexaryx_security` (release keystore SHA-256: `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`) |
| Existing iOS `CFBundleIdentifier` | `com.nexaryx.nexaryxSecurity` |
| Native `mobile/android/` & `mobile/ios/` folders | **Ephemeral** — generated on CI via `flutter create --platforms=android,ios` and patched by `mobile/scripts/configure_android.py` and `mobile/scripts/configure_ios.py` |

### 2.1 Existing Project Reuse Rule
- Before provisioning any new Firebase project, the project owner must confirm whether an existing CYBERELLE / NEXARYX Firebase project already exists in Google Cloud / Firebase Console.
- **Never create a duplicate production Firebase project unnecessarily.**
- Register **both** existing platform IDs (`com.nexaryx.nexaryx_security` on Android, `com.nexaryx.nexaryxSecurity` on iOS) inside that single project.
- **Credential Hygiene:** Client configuration files (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`) identify the app project and API key used for client SDK routing; they are **not** privileged admin secrets (data protection is enforced by Firestore Security Rules + App Check). **Service-account JSON keys, private signing keys, and admin credentials must NEVER be committed to Git, embedded in the app, or uploaded in client artifacts.**

### 2.2 Native Project Configuration Strategy (Owner Decision `D-03`)
Because Firebase requires Gradle Google Services plugin wiring, `google-services.json`, `GoogleService-Info.plist`, `REVERSED_CLIENT_ID` URL scheme (for Google Sign-In on iOS), and App Check native providers:

| Option | Approach | Pros | Cons | Recommendation |
| --- | --- | --- | --- | --- |
| **Option A (Recommended)** | Commit minimal tracked `mobile/android/` and `mobile/ios/` once generated & hardened by existing scripts | Clean, deterministic native builds; native Firebase/Play Integrity/App Attest/iOS `PrivacyInfo.xcprivacy` config stays auditable in Git diffs; eliminates brittle regex patching | Slightly larger repo diff once committed; must preserve Play vs Direct build flag (`CYBERELLE_PLAY_BUILD`) in `build.gradle.kts` / manifest flavors | **Recommended** |
| **Option B** | Keep ephemeral `flutter create` on CI and inject Firebase config from `configure_android.py` / `configure_ios.py` + GitHub Secrets | Smaller repo | Increasingly fragile with Google Services Gradle plugins, Kotlin DSL changes, iOS `Pods`/`Runner.xcodeproj` XML edits, `REVERSED_CLIENT_ID`, and `AppAttest` entitlements | Fallback only if owner rejects tracking native dirs |

---

## 3. Firebase Integration Architecture

```mermaid
flowchart TD
    subgraph UI["Flutter Presentation Layer"]
        Settings["Settings / Account Card"]
        AuthUI["Auth Screens (Sign In / Sign Up / Reset / Age Gate)"]
        MigUI["Guest-to-Account Migration Preview Modal"]
        ProfileUI["Private Profile & Sync Controls"]
        DeleteUI["In-App Account Deletion & Export Sheet"]
    end

    subgraph Security["Local Device Protection (Unchanged & Separate)"]
        BioGate["AppSecurityGate + BiometricAuthenticationController"]
        Vault["LocalEncryptedStore & FlutterSecureStorage (Tier 1)"]
    end

    subgraph State["Phase 02 State & Coordination Layer"]
        AuthC["AuthController (Guest / Email / Google)"]
        SyncC["SyncController (Tier 2 Opt-In Only)"]
        Scope["AccountScopeManager (guest vs acct_<hash>)"]
        AppC["AppController / Gamification / ThreatRadar"]
        ThemeC["ThemeController (20 Themes)"]
    end

    subgraph Gateways["Testable Abstractions"]
        AuthGW["AuthGateway (FirebaseAuthGateway | Unconfigured | Fake)"]
        SyncGW["CloudSyncGateway (FirestoreSyncGateway | Noop | Fake)"]
    end

    subgraph Firebase["Firebase Backend (Spark Plan) / Emulator Suite"]
        FAuth["Firebase Authentication"]
        FS["Cloud Firestore (Standard, Offline Cache)"]
        Rules["Firestore Security Rules (Default-Deny)"]
        AppCheck["Firebase App Check (Play Integrity / App Attest)"]
    end

    UI --> AuthC & SyncC
    AuthC --> AuthGW
    SyncC --> SyncGW
    AuthC --> Scope
    Scope --> AppC & ThemeC
    AuthGW --> FAuth
    SyncGW --> FS
    AppCheck -.->|"Attests requests (metrics-first)"| FAuth & FS
    Rules -->|"Enforces owner isolation & schema"| FS
    BioGate -.->|"Protects entire UI tree independently"| UI
    Vault -.->|"STRICTLY ISOLATED — zero imports to Firebase"| AppC
```

### 3.1 Clear Separation of Responsibilities
- **Local App Lock (`BiometricAuthenticationController` + `AppSecurityGate`):** Remains purely a device-level screen privacy gate protecting all screens and Tier 1 secrets. It does **not** authenticate to Firebase or act as cloud identity.
- **Cloud User Identity (`AuthController`):** Sole owner of Firebase session state (`guest`, `signedInUnverified`, `signedInVerified`), re-authentication, account lifecycle, and current `AccountScope`.
- **Cloud Sync (`SyncController`):** Owns opt-in **Tier 2** push/pull, debounced coalescing, conflict resolution, and sync status (`off`, `idle`, `syncing`, `offline`, `error`). **Never** touches `BasirahStorage`, `BasirahAnalysisRepository`, `BasirahSecretStore`, `ProtectionSecretStore`, or `ProtectionRepository`.
- **Theme Engine (`ThemeController`):** Unchanged; receives imported/synced `themeId` via existing `applyImportedAppearance(...)` without triggering unnecessary `MaterialApp` rebuilds.

### 3.2 Firebase App Check Strategy & Direct-APK Rollout Safeguard
- **Providers:**
  - Android release: `AndroidProvider.playIntegrity` (Play Integrity API).
  - iOS release: `AppleProvider.appAttestWithDeviceCheckFallback` (App Attest with DeviceCheck fallback).
  - Local dev / emulator / CI test: Debug provider gated strictly behind non-release build flags — **never shipped in release builds**.
- **Direct-Distribution APK Pitfall (Critical):** CYBERELLE distributes **both** a Google Play AAB and a Direct GitHub APK (`REQUEST_INSTALL_PACKAGES`). Sideloaded APKs outside Google Play may receive `MEETS_BASIC_INTEGRITY` or fail strong Play Integrity verdicts on certain devices or custom ROMs. Therefore:
  1. Enable App Check initially in **monitoring / metrics mode** (un-enforced) in Firebase Console.
  2. Measure verified vs unverified token ratios across Direct APK, Play AAB (Play Console internal testing), and signed iOS before flipping enforcement ON.
  3. **Even if App Check is unenforced on Direct APKs during rollout, Firestore Security Rules remain 100% strict** — App Check is defense-in-depth, never a substitute for authorization rules.

### 3.3 Graceful Offline & Unconfigured Startup
- If Firebase config files are missing (e.g., local forks, offline zero-secret CI unit tests) or initialization fails offline, `AuthGateway` falls back cleanly to `UnconfiguredAuthGateway`:
  - The app boots straight into **full Guest Mode** with zero crashes, zero blocking spinners, and zero network requests.
  - Account sign-in UI displays an honest localized "Cloud accounts unavailable on this build / offline" banner rather than failing silently or throwing uncaught exceptions.
- Guest Mode never calls `FirebaseAuth.instance.signInAnonymously()` and never reads/writes Firestore.

---

## 4. Authentication Flows & Privacy-First Identity

### 4.1 Guest Mode (Default, First-Class)
- Pure local mode (`AccountScope.guest`) — **zero Firebase Anonymous Auth account created**, avoiding unnecessary network traffic, preserving zero-data privacy for minors/anonymous users, and consuming **zero Spark MAUs**.
- All core features remain 100% unlocked: 258 lessons, 9 stories, 5 guides, 20 themes, Cyber SOS, Protection Center, Threat Radar, and BYOK BASIRAH AI.

### 4.2 Neutral Age Screen (Child-Safety Compliance)
Before initiating **any** cloud registration (Email/Password sign-up or first-time Google account creation):
- Present a **neutral age screen** asking the user to enter their birth year or confirm age bracket (**no pre-selected birth year**, neutral wording, no nudging to lie).
- **Recommended threshold pending owner legal sign-off (`D-05`):** Self-service cloud accounts restricted to **`16+`** (GDPR Art. 8 conservative default; or **`18+`** initially until formal legal review and Verifiable Parental Consent workflows exist for minors under 13/16 under COPPA / GDPR / Play Families / App Store guidelines).
- **Zero persistence of birth date:** Validate eligibility strictly in RAM. If ineligible, keep the user cleanly in full Guest Mode with a supportive, non-blocking message and **zero account creation or logging**. If eligible, store only an optional coarse boolean/timestamp (`ageGateConfirmedAt`) on the private profile.

### 4.3 Email & Password Flow
1. **Registration:** Neutral age gate → Email + password (min 8 chars, clear inline feedback; never logged) + pseudonymous `displayName` → `createUserWithEmailAndPassword` → `sendEmailVerification()`. Optional Tier 2 sync stays **paused/opt-in** until user confirms the Migration Preview modal (and optionally verifies email before enabling cross-device sync — owner confirmation `D-09` below).
2. **Sign-In:** `signInWithEmailAndPassword` → load/refresh ID token → detect existing cloud profile vs fresh account → present Migration Preview if guest has local Tier 2 data.
3. **Password Reset:** `sendPasswordResetEmail` with **strictly non-enumerating UX** (*"If an account exists for this email, a reset link has been sent"* — identical message whether the email exists or not).
4. **Password Change & Destructive Actions:** Require recent `reauthenticateWithCredential(EmailAuthProvider.credential(...))` before changing password, changing email, or deleting the account.
5. **Email Verification Banner:** Non-blocking reminder inside Profile & Account settings with rate-limited "Resend verification email" action.

### 4.4 Google Sign-In (`google_sign_in` 7.x+)
Per the upstream `google_sign_in` 7.x API (breaking changes from 6.x):
- **Initialization:** Call `await GoogleSignIn.instance.initialize();` once on mobile platforms only (**guard with `if (!kIsWeb)`** to avoid DWDS hangs if Flutter Web is ever tested).
- **Authentication:** Use `final GoogleSignInAccount user = await GoogleSignIn.instance.authenticate();` (replaces removed `signIn()`).
- **Token Handling:** `user.authentication` yields `idToken` (no bundled OAuth `accessToken` needed). Pass strictly `GoogleAuthProvider.credential(idToken: googleAuth.idToken)` to `FirebaseAuth.instance.signInWithCredential(credential)` (or `reauthenticateWithCredential`).
- **Safe Sign-Out:** Call `if (!kIsWeb) await GoogleSignIn.instance.signOut();` followed by `await FirebaseAuth.instance.signOut();`.
- **Platform Requirements:**
  - Android: Register **release keystore** SHA-1 and SHA-256 fingerprints (`7C:9F:93:B0:...`) — plus debug SHA-1 for local testing and Google Play App Signing SHA-1/SHA-256 if Play App Signing is enabled — in Firebase Console so Google Sign-In works in both Direct APKs and Play AABs.
  - iOS: Add `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` into `Info.plist` `CFBundleURLTypes`.
- **Graceful Fallback:** If Google Sign-In client configuration is absent or unavailable on a device (e.g., de-Googled Android / unconfigured build), hide or clearly disable the button without affecting Email/Password or Guest Mode.

### 4.5 Private Pseudonymous Profiles
- Stored solely in `/users/{uid}` (readable and writable only by `request.auth.uid == uid`).
- Fields: pseudonymous `displayName` (user-chosen, never auto-forced to real name/email prefix) + optional forward-compatible `avatarPresetId` (`String?`, nullable until Phase 03).
- **STRICTLY EXCLUDED:** `gender`, `sex`, `pronouns`, `birthDate`, `phoneNumber`, `email` (kept solely inside Firebase Auth), `role`, `isAdmin`, `permissions`, public handles, friend lists, or user discovery.

### 4.6 Bilingual AR/EN Error Mapping
Map every `FirebaseAuthException.code` to calm, non-technical, non-enumerating Arabic RTL and English LTR messages inside `app_strings.dart`:
- `invalid-credential`, `user-not-found`, `wrong-password` → unified *"Invalid email or password"* (prevents account enumeration).
- `email-already-in-use` → *"Unable to complete registration with this email. Try signing in or resetting your password."*
- `weak-password`, `invalid-email`, `too-many-requests`, `network-request-failed`, `requires-recent-login`, `user-disabled`, `operation-not-allowed`, `account-exists-with-different-credential`.
- Never display raw stack traces, tokens, internal project IDs, or API keys in UI messages or logs.

---

## 5. Tier 1 / Tier 2 Data Classification & Complete Local Key Inventory

Every verified persistence key currently defined in `mobile/lib/` is classified below:

### 5.1 Tier 1 — Strictly Device-Only Sensitive Data (**NEVER Uploaded to Firebase**)

| Key | Repository / File | Store | Cloud Sync |
| --- | --- | --- | :---: |
| `nx_basirah_gemini_api_key_v1` | `basirah_secret_store.dart` | `FlutterSecureStorage` | **NEVER** |
| `nx_basirah_local_dek_v1` | `local_encrypted_store.dart` | `FlutterSecureStorage` | **NEVER** |
| `nx_basirah_conversations_enc_v2` | `basirah_storage.dart` | AES-256-GCM Encrypted Store | **NEVER** |
| `nx_basirah_p4_history_enc_v2` | `basirah_analysis_repository.dart` | AES-256-GCM Encrypted Store | **NEVER** |
| `nx_basirah_p4_history_optin_v1` | `basirah_analysis_repository.dart` | `SharedPreferences` | **NEVER** |
| `nx_basirah_save_convs_v1` | `basirah_storage.dart` | `SharedPreferences` | **NEVER** |
| `nx_basirah_selected_model_v1` | `basirah_storage.dart` | `SharedPreferences` | **NEVER** |
| `nx_basirah_discovered_models_v1` | `basirah_storage.dart` | `SharedPreferences` | **NEVER** |
| `nx_basirah_verified_v1` | `basirah_storage.dart` | `SharedPreferences` | **NEVER** |
| `nx_basirah_card_enabled_v1` | `basirah_storage.dart` | `SharedPreferences` | **NEVER** |
| `nx_p3_trusted_contact_v1` | `protection_secret_store.dart` | `FlutterSecureStorage` | **NEVER** |
| `nx_p3_incident_sessions_v1` | `protection_secret_store.dart` | `FlutterSecureStorage` | **NEVER** |
| `nx_protection_checklist_v1` | `protection_repository.dart` | `SharedPreferences` *(private security record)* | **NEVER** |
| `nx_protection_score_history_v1` | `protection_repository.dart` | `SharedPreferences` *(private security record)* | **NEVER** |
| `nx_protection_schema_v1` | `protection_repository.dart` | `SharedPreferences` | **NEVER** |
| `nx_biometric_lock_v1` | `progress_repository.dart` | `SharedPreferences` | **NEVER** |
| `nx_install_sentinel_v1` | `keychain_install_guard.dart` | `FlutterSecureStorage` | **NEVER** |
| *(Legacy plaintext removed on migration)* `nx_basirah_conversations_v1`, `nx_basirah_active_conv_v1`, `nx_basirah_p4_history_v1` | `basirah_storage.dart` / `basirah_analysis_repository.dart` | Migrated & deleted | **NEVER** |

> **Hard Architectural Guard (Automated Test):** A static-analysis unit test in `mobile/test/phase02_auth_privacy_test.dart` will scan all Dart files under `mobile/lib/features/basirah/`, `mobile/lib/features/protection/`, and `mobile/lib/core/security/` and **FAIL** if any file imports `cloud_firestore`, `firebase_auth`, `firebase_core`, or `SyncController`.

### 5.2 Tier 2 — Non-Sensitive Data Eligible for Opt-In Cloud Sync (Explicit Consent Only)

| Domain | Keys | Firestore Target Doc |
| --- | --- | --- |
| **Profile & Consent** | `nx_display_name_v1` (+ future `avatarPresetId`) | `/users/{uid}` |
| **Preferences** | `nx_skin_v2` (20-theme `themeId` + legacy fallback), `nx_last_light_skin_v1`, `nx_last_dark_skin_v1`, `nx_font_v2`, `nx_language_v1`, `nx_theme_v1` | `/users/{uid}/private/preferences` |
| **Learning & Bookmarks** | `nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_recent_v1`, `nx_read_stories_v1`, `p5_threat_bookmarks`, `p5_threat_read_ids` | `/users/{uid}/private/learning` |
| **Gamification** | `nx_gamification_schema_v1`, `nx_xp_total_v1`, `nx_xp_events_v1`, `nx_xp_ledger_v1` (capped `<= 200`), `nx_achievements_v1`, `nx_daily_results_v1`, `nx_last_lesson_id_v1` | `/users/{uid}/private/gamification` |

### 5.3 Device-Only Operational Caches (Neither Sensitive Tier 1 Nor Synced)
`nx_cached_bundle_json_v1`, `nx_cached_bundle_sha_v1`, `nx_onboarding_done_v1`, `nx_auto_update_v1`, `p5_threat_manifest_json`, `p5_threat_manifest_version`, `p5_threat_etag`, `p5_threat_last_modified`, `p5_threat_last_synced_at`, `p5_threat_personalization`, `p5_threat_notifications`.

---

## 6. Cloud Firestore Schema Proposal & Sync Strategy

### 6.1 Spark-Efficient 4-Document Layout Per User
Storing each user's Tier 2 state in **4 fixed documents** (no subcollection fan-out, no list queries, no composite indexes) guarantees minimal read/write usage and ultra-simple Security Rules:

| Document Path | Fields & Strict Bounds | Approx. Size |
| --- | --- | :---: |
| `/users/{uid}` | `schemaVersion: int (1)`, `uid: string (== {uid})`, `displayName: string (0..60)`, `avatarPresetId: string? (0..40)`, `syncEnabled: bool`, `ageGateConfirmedAt: timestamp?`, `createdAt: timestamp`, `updatedAt: timestamp`, `lastSyncAt: timestamp?` | `~0.4 KB` |
| `/users/{uid}/private/preferences` | `schemaVersion: int (1)`, `themeId: string (valid CyberelleThemeId)`, `legacySkin: string (4 originals)`, `lastLightThemeId: string`, `lastDarkThemeId: string`, `fontStyle: string`, `language: 'ar'\|'en'`, `updatedAt: timestamp` | `~0.4 KB` |
| `/users/{uid}/private/learning` | `schemaVersion: int (1)`, `completedLessonIds: list<string> (<=500)`, `ignoredLessonIds: list<string> (<=500)`, `viewedLessonIds: list<string> (<=500)`, `bookmarkedIds: list<string> (<=500)`, `readStoryIds: list<string> (<=100)`, `threatBookmarkedIds: list<string> (<=200)`, `threatReadIds: list<string> (<=500)`, `updatedAt: timestamp` | `~4–10 KB` |
| `/users/{uid}/private/gamification` | `schemaVersion: int (1)`, `totalXp: int (0..1000000)`, `awardedEventIds: list<string> (<=1000)`, `recentTransactions: list<map> (<=200)`, `achievements: map (<=50 entries)`, `dailyResults: map (<=365 entries)`, `lastLessonId: string? (<=100)`, `updatedAt: timestamp` | `~8–15 KB` |

- **Total per user:** **`~15–25 KB`** (well below Firestore's 1 MiB document ceiling).
- **Zero forbidden fields:** No `email`, no `gender`, no `role`/`isAdmin`, no `birthDate`, and zero Tier 1 fields anywhere in Firestore.

### 6.2 Deterministic Conflict Resolution & Bandwidth Control
| Data Group | Merge Strategy |
| --- | --- |
| `completedLessonIds`, `ignoredLessonIds`, `viewedLessonIds`, `bookmarkedIds`, `readStoryIds`, `threatBookmarkedIds`, `threatReadIds`, `awardedEventIds` | **Set union** (`ignored` wins over `completed` on same lesson ID, matching `BackupCodec`). |
| `recentTransactions` & `totalXp` | Deduplicate by `eventId`, keep newest `200`, `totalXp = max(local, cloud)` reconciled with unique ledger events. |
| `achievements` | Union by `achievementId`; earliest `unlockedAt` preserved. |
| `dailyResults` | Union by date key; keep higher score / completed state. |
| `preferences` (`themeId`, `fontStyle`, `language`) & `displayName` | **Last-write-wins** using server `updatedAt` timestamp (during initial migration, user explicitly chooses Local vs Cloud). |

- **Write Coalescing:** Debounce local Tier 2 edits by **3–5 seconds** before batch-writing only dirty modules (never write on every tap).
- **Manual "Sync Now":** Available inside Account & Sync Settings showing last sync time & pending state.
- **Offline Persistence:** Enable Firestore local persistence for signed-in sessions; queue offline edits cleanly without blocking UI.

---

## 7. Default-Deny Firestore Security Rules Strategy

> [!IMPORTANT]
> **Implementation Rule:** When Phase 02 implementation begins, authoring `firestore.rules` **MUST be delegated to the `firestore-rules-author` specialist subagent** and reviewed against the `firebase-security-rules-auditor` checklist before emulator testing or any future deployment.

### 7.1 Required Security Rules Contract
1. **Version & Default Deny:** `rules_version = '2';` with a root fallback `match /{document=**} { allow read, write: if false; }`.
2. **Helper Predicates:**
   - `isSignedIn()`: `request.auth != null && request.auth.uid != null`
   - `isOwner(uid)`: `isSignedIn() && request.auth.uid == uid`
3. **Anti-Enumeration:**
   - `allow list: if false;` on `/users` and `/users/{uid}/private`. Clients may only `get` their own exact 4 document paths.
4. **Strict Field Allowlists (`hasOnly`):**
   - `/users/{uid}` rejects any extra field — explicitly blocking `role`, `isAdmin`, `permissions`, `gender`, `sex`, `email`, `birthDate`, `apiKey`, `conversations`, `trustedContact`, `incidents`.
   - Each `/users/{uid}/private/{docId}` (`preferences`, `learning`, `gamification`) allows **only** its exact named document ID and exact field list; any unknown doc ID falls through to default-deny.
5. **Immutability & Type/Bound Validation:**
   - `uid == request.resource.data.uid` and immutable `uid`, `createdAt` on updates.
   - `schemaVersion == 1`, strict type checks (`is string`, `is int`, `is bool`, `is list`, `is map`, `is timestamp`), string length caps, list size caps matching Section 6.1, enum allowlists for `language` (`['ar', 'en']`) and `fontStyle`.
   - `updatedAt == request.time` enforced on writes (`createdAt == request.time` on creates) so clients cannot forge timestamps to win conflicts.
6. **Spark Self-Service Deletion:**
   - `allow delete: if isOwner(uid);` on `/users/{uid}` and the 3 fixed `/users/{uid}/private/{docId}` docs so users can delete all cloud records atomically **without requiring Blaze Cloud Functions**.
7. **Admin / Editor RBAC Separation (Phase 04 Reserved):**
   - Administrative privileges will strictly use **server-minted Firebase Auth custom claims** (`request.auth.token.role == 'admin' | 'editor'`) introduced in Phase 04. Phase 02 rules grant **zero** elevated client access to any user document (no cross-user admin reads of user data).

---

## 8. Account-Specific Cache Isolation & Guest-to-Account Migration

### 8.1 `AccountScopeManager`
To prevent cross-account data bleed on shared devices **without breaking existing `v1.0.53` installs**:
- **Active Scope Pointer:** `nx_active_account_scope_v1` (defaults to `'guest'`).
- **Guest Scope (`guest`):** Continues reading/writing existing **unprefixed** keys (`nx_completed_v1`, `nx_skin_v2`, etc.) → **100% zero-loss seamless upgrade** for every existing user.
- **Authenticated Scope (`acct_<sha256_12(uid)>`):** Every Tier 2 repository reads/writes keys prefixed with `acct_<hash>_` (e.g., `acct_a1b2c3d4e5f6_nx_completed_v1`), keeping guest data, Account A data, and Account B data strictly isolated.
- **Scope Switching:** Switching between Guest and Account A, or Account A and Account B, atomically reloads `AppController`, `ThemeController`, `GamificationController`, and `ThreatRadarController` (read/bookmark IDs) from the target scope.
- **Tier 1 Vault Scope:** Tier 1 keys (`nx_basirah_*`, `nx_p3_*`, `nx_protection_*`) remain device-local and are **never** uploaded, never auto-wiped on normal sign-in, and only wiped when the user explicitly toggles *"Also clear device-only BASIRAH & Cyber SOS data"* during logout or deletion on a shared device.

### 8.2 Explicit Guest-to-Account Migration Preview
Whenever a user signs in (or registers) on a device that has local Guest Tier 2 progress and has not yet completed migration for that `uid`, display a **non-skippable transparent preview modal** before **any** byte is uploaded to Firestore:

- **What Will Be Transferred (Tier 2 Summary with exact counts):**
  - e.g., *42 completed lessons · 11 bookmarks · 3 read stories · 640 XP · 3 achievements · Theme & language preferences*.
- **Explicit Device-Only Reassurance (Tier 1 Zero-Upload Notice):**
  - Clearly states that *BASIRAH AI chats, Gemini API key, analysis history, Cyber SOS incidents, trusted contact, and personal security checklist* **stay strictly on this device and are NOT uploaded**.
- **Three Clear User Choices:**
  1. **Merge & Enable Cloud Sync** — runs deterministic merge (Section 6.2), saves merged copy locally into `acct_<hash>`, writes the 4 Firestore docs in a `WriteBatch`, marks `syncEnabled: true`, and preserves Guest keys safely only until commit succeeds.
  2. **Use Cloud Data Only** — loads existing cloud docs into `acct_<hash>` without uploading Guest Tier 2 progress (Guest progress remains locally untouched if they switch back).
  3. **Sign In Without Cloud Sync** — creates/loads only the minimal private `/users/{uid}` profile with `syncEnabled: false`; zero Tier 2 progress is uploaded until the user explicitly toggles Sync ON later.
- **Failure / Rollback Safety:** If network fails during migration write, abort cleanly, keep all local Guest data 100% intact, do not mark migration complete, and allow safe retry later.

---

## 9. Secure Logout, In-App Account Deletion & Data Lifecycle

### 9.1 Secure Logout Flow
1. If `syncEnabled` and online, attempt a bounded flush of dirty Tier 2 changes (show warning if unsynced offline edits exist, offering *Cancel* or *Sign out anyway*).
2. Detach all Firestore snapshot listeners and cancel debounce timers.
3. Wipe signed-in `acct_<hash>_*` Tier 2 local keys and call `FirebaseFirestore.instance.clearPersistence()` (after terminating active listeners) so the next user on the device cannot read cached Firestore docs.
4. Sign out of Google (`if (!kIsWeb) await GoogleSignIn.instance.signOut()`) and `FirebaseAuth.instance.signOut()`.
5. Optionally offer a checkbox: *"Remove local BASIRAH & Cyber SOS data (recommended for shared devices)"* (unchecked by default for personal devices so users never lose local notes unexpectedly).
6. Switch `AccountScopeManager` cleanly back to `guest` and reload controllers.

### 9.2 In-App Account Deletion Flow (Google Play & Apple App Store Mandatory)
1. **Clear Bilingual Confirmation Screen:** Lists exactly what will be permanently deleted (Auth account, `/users/{uid}`, preferences, learning progress, XP/achievements) + optional toggle to also erase Tier 1 device-only data (`BASIRAH`, `Cyber SOS`, trusted contact).
2. **Recent Re-Authentication (Mandatory):** Require fresh password entry (`EmailAuthProvider.credential`) or Google re-auth (`GoogleSignIn.instance.authenticate()` → `reauthenticateWithCredential`) before proceeding.
3. **Ordered Deletion Sequence (No Cloud Functions Required):**
   - **Step A (while token is still valid):** Execute an atomic Firestore `WriteBatch` deleting all 4 docs (`/users/{uid}`, `/users/{uid}/private/preferences`, `/users/{uid}/private/learning`, `/users/{uid}/private/gamification`) and wait for server acknowledgement.
   - **Step B:** Call `user.delete()`.
   - **Step C:** Clear Firestore persistence cache, wipe `acct_<hash>_*` Tier 2 local keys (plus Tier 1 if user opted in), sign out Google if applicable, and switch to `guest` scope.
4. **Partial-Failure Recovery:** If Step A succeeds and Step B fails (e.g., network drop / `requires-recent-login`), show a clear recovery screen (*"Your cloud data has been removed. Re-authenticate to finish deleting your login."*) and keep the button ready to retry Step B cleanly.

### 9.3 Data Export (`BackupCodec` v2)
- Extend `BackupCodec` (`mobile/lib/data/models/user_state.dart`) to **`version: 2`** adding optional `gamification` and `threatPrefs` (bookmarks/read IDs) sections alongside existing `completed`, `ignored`, `bookmarks`, `skin`, `themeId`, `fontStyle`, `language`.
- Preserve **100% backward compatibility**: `v2` decoder reads both `v1` and `v2` backups seamlessly; Tier 1 sensitive records (API key, BASIRAH history, trusted contact, Cyber SOS notes) remain **excluded by default**.
- Users can export their full Tier 2 profile JSON at any time from Account & Privacy Settings (matching GDPR Art. 20 data portability).

---

## 10. Firebase Spark Cost Analysis & Paid-Feature Boundaries

### 10.1 Verified Firebase Spark (Free Tier) Budget

| Resource | Spark Daily / Monthly Quota | CYBERELLE Per-User Usage (4-Doc Design) | Estimated Safe Capacity on Spark |
| --- | --- | --- | --- |
| **Firebase Auth (Email / Google)** | `50,000` MAUs *(Guest uses 0 MAUs)* | `1` MAU per registered account | **Up to 50,000 active registered users/mo** |
| **Cloud Firestore Storage** | `1 GiB` total | `~15–25 KB` per registered user | **~40,000–65,000 registered accounts** |
| **Cloud Firestore Reads** | `50,000` / day | `4` reads on cold launch + offline cache hits | **~10,000–12,500 cold launches/day** |
| **Cloud Firestore Writes** | `20,000` / day | `2–6` debounced writes per active synced session | **~3,300–10,000 active sync sessions/day** |
| **Cloud Firestore Deletes** | `20,000` / day | `4` deletes per account deletion | **~5,000 full deletions/day** |
| **Cloud Firestore Network Egress** | `10 GiB` / mo | `~20 KB` per full cold sync | **~500,000 full cold syncs/mo** |
| **Firebase App Check** | Free (no Spark charge) | `1` attestation token cached ~1 hr | **Free** |

*Note: Spark quotas reset daily with no auto-billing; if exceeded, Firestore temporarily rejects requests until the daily reset (local offline cache keeps the app usable). Re-verify official Firebase pricing immediately before live provisioning.*

### 10.2 Paid / Blaze-Only Features Explicitly Excluded from Phase 02

| Feature | Why Excluded in Phase 02 | Secure Zero-Cost Alternative Used Instead |
| --- | --- | --- |
| **Cloud Functions (Blaze-only)** | Requires billing enabled | Client-side ordered 4-doc `WriteBatch` deletion protected by `allow delete: if isOwner(uid)` while re-authenticated; rules enforce all schema/bounds |
| **Phone / SMS Auth (Blaze-only)** | Paid SMS metering & billing required | Email/Password + Google Sign-In (plus offline Guest Mode) |
| **Firebase Cloud Storage (Blaze-only)** | Not on zero-billing Spark for new projects | No user-uploaded media in Phase 02; preset bundled WebP avatars planned in Phase 03; Cloudinary reserved for Phase 04 publishing |
| **Automated Firestore PITR / Managed Backups (Blaze-only)** | Requires Blaze | User-initiated local `BackupCodec` v2 JSON export; Tier 1 never leaves device |
| **Identity Platform / Multi-tenancy / SAML** | Paid / `3,000` DAU Spark cap | Standard Firebase Auth (`50,000` MAUs free) |

> **Security Rule Guarantee:** Firestore Security Rules are **never** weakened (e.g., relaxing `hasOnly`, allowing list queries, or granting client admin rights) to avoid Blaze costs.

---

## 11. Firebase Emulator Suite & Automated Testing Strategy

Because the owner's Windows environment has no Flutter/Android SDK, **GitHub Actions** remains the authoritative test runner (plus optional local Node emulator checks).

### 11.1 Emulator Configuration (Zero Production Secrets)
- Add `firebase.json` defining emulator ports: Auth `9099`, Firestore `8080`, Emulator UI `4000`, pointing to `firestore.rules` and `firestore.indexes.json`.
- Add a dedicated GitHub Actions job (`firebase-emulator-tests`) running with `ubuntu-latest`, Node 20/22, Java 17/21, and `firebase-tools` (pinned via `package-lock.json` — honoring Phase 00.1 **`F-02`** supply-chain hygiene).

### 11.2 Three-Layer Test Matrix

| Layer | Suite | What It Proves |
| --- | --- | --- |
| **Layer 1: Firestore Security Rules** | `firebase/rules-tests/firestore.rules.test.mjs` (`@firebase/rules-unit-testing`) | Unauthenticated denied everywhere; User A cannot `get`/`update`/`delete` User B; `list` denied on `/users` & `/users/{uid}/private`; injecting `role`, `isAdmin`, `gender`, `email`, `apiKey`, `conversations`, `trustedContact`, `incidents` rejected; mutating `uid`/`createdAt` rejected; forged `updatedAt` rejected; oversized arrays/strings/XP rejected; unknown doc IDs rejected; valid 4-doc CRUD + owner deletion pass. |
| **Layer 2: Flutter Unit, Widget & Privacy Guards** | `mobile/test/phase02_auth_privacy_test.dart` (fakes/offline, zero network) | **Static import guard** proving `basirah/`, `protection/`, and `core/security/` never import Firebase/Sync; neutral age screen (`16+`/`18+`) never persists birth year and blocks ineligible account creation; Guest Mode boots offline with zero calls; `AccountScopeManager` isolates `guest`, `acct_A`, `acct_B` cleanly; Guest-to-Account Migration Preview shows exact counts & zero-upload Tier 1 notice across all 3 choices + rollback on write failure; logout clears `acct_<hash>` & respects optional Tier 1 toggle; deletion enforces re-auth → batch delete → `user.delete()` + partial-failure recovery; `BackupCodec` v1/v2 roundtrip; AR RTL & EN LTR `320×568 @ 1.4×` zero overflow; zero `MaterialApp` rebuild regression. |
| **Layer 3: CI Emulator Integration** | Dart/Flutter integration tests pointed at `127.0.0.1:9099` / `127.0.0.1:8080` | Real `FirebaseAuth` sign-up/sign-in/logout/re-auth/delete + real `CloudFirestore` 4-doc write/merge/conflict/delete roundtrip under the exact production `firestore.rules`. |

---

## 12. Planned Dependencies, Owner Pre-Flight Checklist & Phase Boundaries

### 12.1 Planned Flutter Dependencies (To Add Only After Approval)
- `firebase_core` (latest stable compatible with Flutter `3.50.4` / Dart `>=3.5.0`)
- `firebase_auth`
- `cloud_firestore`
- `firebase_app_check`
- `google_sign_in` (`^7.x`)
- **Deferred Major Upgrades (Keep Isolated):** `flutter_secure_storage` (`9.2.4` → `11.2.0`) and `local_auth` (`2.3.0` → `3.0.4`) remain separate from Phase 02 unless a transitive dependency forces a coordinated upgrade.
- **Note on `pubspec.lock`:** Keep versions pinned cleanly and update `docs/security/DEPENDENCY_AUDIT.md` & `sbom.cdx.json`.

### 12.2 Owner Pre-Flight Checklist (Required Before Live Firebase Integration)

| # | Decision / Action | Needed For |
| --- | --- | --- |
| **O-01** | Confirm whether an **existing Firebase project** already exists (provide Project ID) or approve creating a **new Spark-only project** (no Blaze billing). | `M1` / live config |
| **O-02** | Approve **Firestore Standard edition** & select database region (e.g., `eur3` Europe or `me-central1` Doha / closest to primary audience). | Provisioning |
| **O-03** | Confirm **minimum self-service cloud account age threshold** (`16+` recommended GDPR default vs `18+` conservative default). | Neutral age screen (`M3`) |
| **O-04** | Confirm **Native Project Strategy (`D-03`)**: **Option A** (commit tracked `mobile/android/` & `mobile/ios/` — recommended) vs Option B (CI script injection). | `M1` |
| **O-05** | Confirm whether **email verification** should be required before enabling Tier 2 cloud sync (`D-09`: recommended = allow profile, require verified email before cross-device sync). | `M3` / `M5` |
| **O-06** | Confirm **Privacy Policy & Play Data Safety** wording updates for optional Firebase accounts before public release (Phase 06). | Release gate |
| **O-07** | Enable Email/Password & Google Sign-In in Firebase Console and register Android release SHA-1/SHA-256 (`7C:9F:93:B0:...`) + Play App Signing SHA-1/SHA-256 + iOS `REVERSED_CLIENT_ID` when ready for live device testing. | Live auth testing |
| **O-08** | Confirm **branch base**: create `feat/phase02-firebase-auth` from `feat/phase01-premium-theme-studio` (`c1a905d`) — or merge Phase 01 into `master` first if approved separately. | Implementation kickoff |

> **Zero-Surprise Rule:** Phases `M1`–`M6` can be fully implemented and verified on GitHub Actions using **Firebase Emulator Suite + offline fakes** *before* any live production rules deployment or Console sign-off occurs. **Live `firebase deploy --only firestore:rules` or live data changes require separate explicit owner approval.**

### 12.3 Implementation Milestones & Acceptance Criteria

| Milestone | Scope | Exit Check |
| --- | --- | --- |
| **M1 — Foundation & Config** | Add Firebase deps, `firebase.json` (emulator ports), native config strategy (`D-03`), `UnconfiguredAuthGateway` fallback | `flutter analyze` 0 errors/warnings; Guest Mode boots identically with zero Firebase files |
| **M2 — Security Rules & Emulator CI** | Author `firestore.rules` via `firestore-rules-author`, audit via `firebase-security-rules-auditor`, build `rules-tests`, add lockfile-backed emulator CI job | 100% positive/negative Rules tests pass in CI |
| **M3 — Auth Core & Neutral Age Screen** | `AuthGateway`, `FirebaseAuthGateway`, `AuthController`, Email/Password, Google Sign-In 7.x+, neutral age gate, AR/EN error mapping | Auth unit/widget tests pass; zero gender/birthDate persistence |
| **M4 — Account Isolation & Migration Preview** | `AccountScopeManager`, scoped Tier 2 repos, Guest-to-Account Migration Preview modal, static Tier 1 import guard | Scope isolation + migration preview + Tier 1 guard tests pass |
| **M5 — Opt-In Cloud Sync & `BackupCodec` v2** | `SyncController`, `FirestoreSyncGateway`, 4-doc schema, debounced coalescing, deterministic merge, `BackupCodec` v2 export/import | Sync conflict + emulator roundtrip + v1/v2 backup tests pass |
| **M6 — Logout, Account Deletion & Account UI** | Clean logout, ordered re-auth → batch delete → `user.delete()` flow, Account & Sync settings card, AR RTL / EN LTR `320×568 @ 1.4×` polish | Full widget + emulator deletion + overflow tests pass |
| **M7 — Full CI Validation & Phase 02 Report** | Full `NEXARYX Mobile` (`validate` + Direct APK + Play AAB + unsigned iOS) + Emulator + Rules tests + updated privacy/MASVS/SBOM docs + `PHASE_02_AUTH_ACCOUNTS_REPORT.md` | All CI checks green; `release` skipped; await owner review |

### 12.4 Strict Future Phase Boundaries (Explicitly Out of Scope in Phase 02)
- **Phase 03 — Personalized Onboarding & Adaptive Experience:** New-user language/visual-recommendation flow (RAM-only M/F/Neutral selector), 20-theme recommendations, bundled preset avatar packs, legacy-user skip heuristic. *(Phase 02 keeps only a nullable `avatarPresetId` field for forward compatibility.)*
- **Phase 04 — Dynamic Publishing System & Independent Admin Portal:** Separate React + TypeScript + Vite Admin Portal, Firebase Hosting, Firebase Cloud Messaging publishing notifications, Cloudinary media delivery, trusted backend execution layer, and custom-claim `admin`/`editor` RBAC.
- **Phase 05 & 06 — Final Audit & Production Release:** Deferred Phase 00.1 items (`F-05` hardware Keystore binding, `F-08` Ed25519/SPKI pinning, `F-11` remainder, `F-12` `PrivacyInfo.xcprivacy`, `F-15` remainder), physical Android/iOS device sign-off, Play Data Safety submission, and live App Check enforcement decision.

---

> [!NOTE]
> **Paused — Awaiting Project-Owner Review:** No Phase 02 code, dependencies, native files, Git branches, or Firebase resources have been created or modified. Please review this revised plan, confirm owner pre-flight decisions **`O-01`–`O-08`**, and approve kickoff before implementation begins.
