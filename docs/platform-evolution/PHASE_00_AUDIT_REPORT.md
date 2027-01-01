# CYBERELLE — Platform Evolution
## Phase 00: Comprehensive Project Audit, Baseline & Integration Readiness Report

- **Product:** CYBERELLE (`سايبر إيل`) — *Her Digital World. Her Power.*
- **Package / Project Name:** `nexaryx_security` (`com.nexaryx.nexaryx_security` on Android; `com.nexaryx.nexaryxSecurity` on iOS)
- **Developer:** م. عمير العطاب
- **Audit Date:** 2027-01-01
- **Audit Branch (Local Baseline):** `chore/platform-evolution-audit` (branched from clean `master`)
- **Baseline Commit SHA:** `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`936b7fb`)
- **Latest Signed Release:** `mobile-v1.0.53` (`NEXARYX Mobile v1.0.53`, build `153`, arm64 split `versionCode=2153`)
- **Authoritative CI/CD:** GitHub Actions (`NEXARYX Mobile` Run `53155379389`, `NEXARYX Studio` Run `53156636119`, `CYBERELLE Threat Intel Drafts` Run `53146739023`)
- **Completion Gate Status:** **`READY WITH CONDITIONS`**

> [!IMPORTANT]
> This audit is strictly **read-only and non-destructive**. Zero existing source files, tests, CI workflows, assets, or documentation were altered, deleted, or overwritten. No Phase 01+ features were implemented, no branches were pushed, and no production releases or cloud infrastructure were modified.

---

## 1. Executive Summary

CYBERELLE has completed its initial six-phase mobile roadmap and enters **Platform Evolution** from a strong, recoverable engineering baseline. The Flutter application (`mobile/`) comprises **107 Dart source files (39,206 LOC)** and **17 test files (100 declarations / 120 executed tests)** with **120/120 passing tests**, **75.4% LCOV line coverage** (`11,427 / 15,156`), **0 analyzer errors**, and **0 analyzer warnings** (`111` upstream Flutter 3.47+ `deprecated_member_use` infos only). Both a persistent-keystore signed Android release (`NEXARYX Mobile v1.0.53`) and a verified unsigned macOS iOS release build (`Runner.app`, `30.0 MB`) pass on GitHub Actions.

**Key Strengths Verified**
- **100% offline-first core:** 12 sections, 258 bilingual lessons, 5 guides, 9 real-world stories, 8 Threat Radar alerts, 12 Scam Watch entries, 10 platform safety guides (+ StopNCII & Take It Down), 32-item Digital Safety Checklist, and 6 Cyber SOS workflows operate offline.
- **Clean brand & visual foundation:** 52 curated/approved WebP artworks in `assets/images/cyberelle/` (1.65 MB), zero duplicate SHA-256 asset hashes, and a `ThemeExtension<NexaryxPalette>` design token system preserving all 4 original themes (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`).
- **Strong baseline security hygiene:** Zero hardcoded secrets in source code (only a dummy test fixture), zero `print`/`debugPrint` calls in `mobile/lib/`, `allowBackup="false"`, `usesCleartextTraffic="false"`, `FileProvider` restricted to `cache/updates/`, hardened APK identity/anti-downgrade verification in `MainActivity.kt`, and OS-backed `FlutterSecureStorage` for Gemini API keys, trusted contacts, and Cyber SOS incident notes.

**Headline Risks & Pre-Evolution Blockers**
1. **Four High-severity security/DevSecOps findings (`F-01`–`F-04`):**
   - `F-01`: Cyber Guardian biometric relock overlay renders *behind* pushed sensitive routes (`IncidentWorkflowScreen`, `BasirahSettingsScreen`), and neither Android `FLAG_SECURE` nor an iOS task-switcher blur veil is implemented.
   - `F-02`: `.github/workflows/mobile.yml` uses unpinned action tags (`@v2`, `@v4`, `@v5`) and unpinned `npm install js-yaml` inside the privileged release-signing workflow.
   - `F-03`: The published Play Store AAB (`NEXARYX-Security-release.aab`) is built *without* `CYBERELLE_PLAY_BUILD=true`, so it still ships `REQUEST_INSTALL_PACKAGES` (contradicting existing docs).
   - `F-04`: BASIRAH Chat transcripts (unredacted free-form messages) and opt-in analysis history are stored in plaintext `SharedPreferences`, and iOS Keychain items (`first_unlock_this_device`) persist across app uninstall without a first-run wipe sentinel.
2. **Theme Studio scaling blockers (Phase 01):** 99 `Color(0x...)` literals outside `nexaryx_colors.dart` (12 theme-breaking files), `NexaryxSkin.isLight` hardcoded to `instaLight` only, hardcoded Instagram `brandGradient`, white-on-gold contrast failures on `obsidianGold`, missing `_lastLightSkin`, `shouldRepaint` bugs in `_ShieldFingerprintPainter` and `_RadialPainter`, and flat 2-column inline `ThemeSkinGrid`.
3. **Architecture & performance friction:** `NexaryxApp` wraps `MaterialApp` in a global `ListenableBuilder(listenable: controller)`, triggering full `ThemeData` rebuilds on every checklist/bookmark/viewed toggle; off-screen `IndexedStack` tabs run two continuous 60fps `AuroraBackdrop` tickers without `TickerMode`/`RepaintBoundary`; constructor prop-drilling spans 6–7 controllers; `mobile/android/` and `mobile/ios/` are generated ephemerally in CI (impacting Firebase native config).
4. **Cloud cost/security boundary (Phase 04):** Firebase Cloud Functions are **not available** on the Spark (free) plan and require the Blaze (pay-as-you-go) plan. Security must not be weakened (e.g., client-side global counters or embedded Cloudinary API secrets) to force zero-cost hosting.

**Verdict:** **`READY WITH CONDITIONS`** — Phase 01 (Theme Studio) can begin cleanly once the owner approves this report and confirms the Phase 01 conditions (preserving the 4 original palettes verbatim, scoping `F-01`–`F-04` remediation timing, and choosing the theme-contrast/logo gradient policy). Phases 02–04 have explicit prerequisites documented in Sections 7–9, 16, and 18.

---

## 2. Verified Repository Baseline

### 2.1 Git & Branch State

| Property | Verified Value |
| --- | --- |
| Repository Remote (`origin`) | `https://github.com/omairalattab503-web/personal-security-checklist-omair.git` |
| Source Branch | `master` (tracks `origin/master`, clean working tree) |
| Baseline Audit Branch (Local) | `chore/platform-evolution-audit` (created at `936b7fb913304df6a7981aedccaf2cef10e7f2a7`; **not pushed**) |
| Latest Commit SHA (`HEAD`) | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`docs(store): record verified macOS unsigned iOS CI build (run 53155379389)`) |
| Uncommitted Changes (Pre-Audit) | **None** (`git status -sb` returned clean `## master...origin/master`) |
| Local Git Tags | None fetched locally (releases tagged remotely as `mobile-v1.0.*`) |

Recent commit history on `master`:
- `936b7fb` — `docs(store): record verified macOS unsigned iOS CI build (run 53155379389)`
- `5427e0d` — `ci(mobile): use macos-15-intel runner for iOS CI to avoid arm64 queue timeout`
- `7feeaaa` — `ci(mobile): fix iOS unsigned build scaffolding, Info.plist permissions and artifact verification`
- `36596b6` — `fix(test): use AppController item bookmark methods and disambiguate ThreatCategory`
- `1e612a4` — `chore(mobile): phase 6 security hardening, a11y semantics, migration/updater tests & production docs`
- `7dbdae2` — `fix(mobile): place Phase 5 radar entry below Phase 1-4 tools and use UTF-8 MockClient bytes`
- `8672c3d` — `fix(mobile): add missing getter on p5ExpiredBadge and disambiguate ThreatCategory import`
- `22df6a1` — `feat(mobile): phase 5 cyber threat radar, scam watch, platform safety, notification center & editorial draft workflow`
- `c1681c0` — `fix(mobile): preserve portrait aspect ratios and crisp image decoding across CYBERELLE visual assets`
- `c0494ce` — `feat(mobile): integrate and optimize 49 curated CYBERELLE visual artworks`

### 2.2 Application Version & Latest Release Artifacts

- **`mobile/pubspec.yaml` declared version:** `1.0.0+1` (placeholder overridden by CI).
- **CI versioning formula (`.github/workflows/mobile.yml:53-63`):** `APP_VERSION="1.0.${GITHUB_RUN_NUMBER}"`, `BUILD_NUMBER=$((100 + GITHUB_RUN_NUMBER))`.
- **Latest GitHub Release:** [`mobile-v1.0.53`](https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/tag/mobile-v1.0.53) — Published `2027-01-01T15:07:04Z`, targeting commit `5427e0d6d45222a2863bacbcb56dba1e1c96d64f` (Run `53155379389`).

| Artifact | Size (Bytes) | SHA-256 Digest |
| --- | ---: | --- |
| `NEXARYX-Security-arm64-v8a.apk` | `25,069,455` (`23.91 MiB`) | `b04778ef607d1f6548759c66191ac4ff3273a6e276b1ea969b29215636fdda62` |
| `NEXARYX-Security-universal.apk` | `61,154,589` (`58.32 MiB`) | `f9f2a286055885f41067d7506647332148461ada24018f06e847a52fca34ef77` |
| `NEXARYX-Security-release.aab` | `60,593,218` (`57.78 MiB`) | `686f5428c949642e3c066225f2506657077a8413c0a83ca08d5c6b99f7ffe55c` |
| `nexaryx_bundle.json` | `299,052` (`292.0 KB`) | `3a90aa107e3d81718164ea1663bf61dac3a41397de5922e032e08f652f8f7e3a` |
| `update.json` | `1,135` | `5bb9216382237d7edf3ff4091dae60ea515505b0dde8f68cbc3ba2689289be37` |
| `SHA256SUMS.txt` | `664` | `bf6f5ba25ac1b1c43a8126534055b11bd0bee9736db5759d4e68d2938e46d33d` |
| `CYBERELLE-iOS-unsigned.zip` *(CI artifact #18408641105, not on release)* | `15,396,937` (`15 MB`) | `77c899d56535e5524df0a9432bd939f1e37985ad2739f8b4501ec67e30ffc3f7` |

- **Android Signing Certificate (V2 Signer, `apksigner`):** SHA-256 `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda` (persistent 4096-bit RSA release keystore stored in GitHub Secrets).

### 2.3 Toolchain & Platform Configuration

| Environment | Tool / Config | Verified Value |
| --- | --- | --- |
| **Local Host (Windows)** | `flutter` / `dart` / Android SDK | **NOT INSTALLED** (GitHub Actions is the sole authoritative build/test environment) |
| **Local Host (Windows)** | `node`, `python`, `java`, `git`, `gh` | Node, Python 3.12, Temurin JRE 17.0.8, Git, GitHub CLI (`gh`) installed & authenticated |
| **CI Runner (Android)** | Runner / OS | `ubuntu-latest` (`ubuntu-26.04`, kernel runner `2.338.2`) |
| **CI Runner (Android)** | Flutter / Dart | `FLUTTER_ROOT: /opt/hostedtoolcache/flutter/stable-3.50.4-x64/flutter` (`pubspec.yaml` SDK constraint: `>=3.5.0 <4.0.0`) |
| **CI Runner (Android)** | Java / Node | Temurin JDK `17.0.21-2`, Node.js `24` |
| **CI Runner (iOS)** | Runner | `macos-15-intel` (unsigned build only; avoids arm64 queue timeout) |
| **Android Project** | Tracking / Generation | **NOT committed in Git** — scaffolded ephemerally via `flutter create --platforms=android,ios --org com.nexaryx --project-name nexaryx_security .` and patched by `mobile/scripts/configure_android.py` |
| **Android SDK / ID** | Badging (`aapt2`) | `package='com.nexaryx.nexaryx_security'`, `application-label:'CYBERELLE'`, `minSdk=23`, `compileSdk=36`, `targetSdk=36` (Android 16), `versionName='1.0.53'`, `versionCode='2153'` (arm64 split) |
| **iOS Project** | Tracking / Generation | **NOT committed in Git** — scaffolded ephemerally in CI and patched via `plutil` |
| **iOS Metadata** | Verified `Info.plist` | `CFBundleIdentifier: com.nexaryx.nexaryxSecurity`, `CFBundleDisplayName: CYBERELLE`, `CFBundleShortVersionString: 1.0.53`, `CFBundleVersion: 153`, `ITSAppUsesNonExemptEncryption: false` |

> [!WARNING]
> **Bundle ID Casing Difference:** Android uses `snake_case` (`com.nexaryx.nexaryx_security`) while iOS uses `camelCase` (`com.nexaryx.nexaryxSecurity`). Both exact strings must be registered separately in Firebase Console during Phase 02.

### 2.4 Dependency Inventory (`mobile/pubspec.yaml`)

| Type | Package | Constraint | Latest Reported in CI (`dart pub outdated`) | Notes |
| --- | --- | --- | --- | --- |
| Runtime | `flutter` / `flutter_localizations` | SDK | Flutter `3.50.4` stable | SDK `material.dart` deprecation notice (111 infos) |
| Runtime | `shared_preferences` | `^2.3.2` | Up to date / minor | Non-sensitive preferences & caches (43 keys) |
| Runtime | `url_launcher` | `^6.3.1` | Up to date / minor | Safe external browser, `tel:`, `sms:`, `mailto:` |
| Runtime | `http` | `^1.2.2` | Up to date / minor | Used by Gemini client, updater, threat manifest client |
| Runtime | `crypto` | `^3.0.6` | Up to date / minor | SHA-256 verification for bundles, APKs, manifests |
| Runtime | `local_auth` | `^2.3.0` | **`3.0.4` available** | Major upgrade available (`local_auth_android 2.4.0`, `local_auth_darwin 2.2.0`) |
| Runtime | `flutter_secure_storage` | `^9.2.4` | **`11.2.0` available** | Major upgrade available (2 major versions behind) |
| Runtime | `image_picker` | `^1.1.2` | Up to date / minor | Used only for BASIRAH screenshot picking; JDK-17 lint workaround active |
| Dev | `flutter_test` | SDK | SDK | Unit/widget/E2E tests |
| Dev | `flutter_lints` | `^5.0.0` | — | Analyzer baseline (`mobile/analysis_options.yaml`) |
| Dev | `flutter_launcher_icons` | `^0.14.3` | — | Generates Android & iOS launcher icons in CI |

### 2.5 Existing Documentation Inventory & Verified Drift

Existing documentation under `docs/` (19 files) plus root `ADMIN.md`, `CHANGELOG.md`, `CHECKLIST.md`, and `mobile/README.md`:
- Core: `docs/ARCHITECTURE.md`, `docs/PHASE_6_BASELINE.md`, `docs/CONTENT_QUALITY_REPORT.md`, `docs/FINAL_MANUAL_ACCEPTANCE_CHECKLIST.md`
- Security: `docs/security/MASVS_ASSESSMENT.md`, `docs/security/THREAT_MODEL.md`, `docs/security/DEPENDENCY_AUDIT.md`, `docs/security/sbom.cdx.json`
- Privacy: `docs/privacy/DATA_INVENTORY.md`, `docs/privacy/PERMISSIONS_JUSTIFICATION.md`, `docs/privacy/PRIVACY_POLICY_AR.md`, `docs/privacy/PRIVACY_POLICY_EN.md`
- Store: `docs/store/APP_STORE_LISTING_AR.md`, `APP_STORE_LISTING_EN.md`, `GOOGLE_PLAY_LISTING_AR.md`, `GOOGLE_PLAY_LISTING_EN.md`, `SCREENSHOT_PLAN.md`, `STORE_READINESS_CHECKLIST.md`
- Licenses: `docs/licenses/THIRD_PARTY_NOTICES.md`

**Verified Documentation-vs-Code Discrepancies**

| Document & Line | Claim in Doc | Verified Reality in Code / CI |
| --- | --- | --- |
| `docs/ARCHITECTURE.md:21` | `49 WebP` assets | `mobile/assets/images/cyberelle/` contains **52 `.webp` files** (`49` curated + `3` approved brand assets) |
| `docs/ARCHITECTURE.md:32` | Omits `Cairo`, `ReadexPro`, `JetBrainsMono` | All 3 are bundled in `mobile/pubspec.yaml:57-110` and used in `NexaryxFontStyle` |
| `docs/ARCHITECTURE.md:45-50` | Lists subset of storage keys | Omits **14+ active keys** (`nx_display_name_v1`, `nx_onboarding_done_v1`, `nx_auto_update_v1`, `nx_biometric_lock_v1`, `nx_cached_bundle_*`, `nx_achievements_v1`, `nx_daily_results_v1`, `nx_last_lesson_id_v1`, and 8 `nx_basirah_*` keys) |
| `docs/PHASE_6_BASELINE.md:5,23` | Baseline `7dbdae2` (`v1.0.46`); iOS "Triggered in Phase 6" | `HEAD` is `936b7fb` (`v1.0.53`), with verified unsigned iOS CI build recorded |
| `docs/store/STORE_READINESS_CHECKLIST.md:6`, `docs/security/MASVS_ASSESSMENT.md:11`, `docs/privacy/DATA_INVENTORY.md:25` | Claims Play Store AAB omits `REQUEST_INSTALL_PACKAGES` via `CYBERELLE_PLAY_BUILD=true` | `mobile.yml:134-136` never sets `CYBERELLE_PLAY_BUILD=true` when building `NEXARYX-Security-release.aab` (**`F-03`**) |
| `docs/security/MASVS_ASSESSMENT.md:9`, `docs/security/THREAT_MODEL.md:21` | Claims Cyber Guardian overlay locks on resume | Overlay renders inside `AppShell` *behind* pushed Navigator routes; disabling requires no auth (**`F-01`**, **`F-05`**) |
| `docs/security/MASVS_ASSESSMENT.md:10` | Implies `followRedirects=false` & bounded streams across MASVS-NETWORK | `GeminiApiClient` uses default `http.Client()` without redirect blocking or byte cap (**`F-09`**) |
| `docs/security/MASVS_ASSESSMENT.md:12` | Claims `--obfuscate --split-debug-info` | Applied to Android only; omitted on iOS CI build (**`F-12`**) |
| `docs/security/MASVS_ASSESSMENT.md:14`, `docs/security/THREAT_MODEL.md:16` | Claims EXIF stripping | JPEG only; PNG screenshots pass through untouched and temp cache copies remain on disk (**`F-07`**) |
| `docs/privacy/DATA_INVENTORY.md:10-11` | Claims uninstall deletes Keychain secrets | False on iOS — Keychain persists across uninstall without a first-run wipe sentinel (**`F-04`**) |
| `docs/security/THREAT_MODEL.md:17` | Claims `redactSensitiveData` protects text sent to Gemini | `BasirahController.sendMessage` (Chat mode) bypasses `BasirahPrivacyGuard` completely (**`F-06`**) |

### 2.6 Known Technical Debt Summary
- Legacy internal identifiers still remain in code/CI (`nexaryx_security`, `com.nexaryx.*`, `NEXARYX Mobile`, `nx_*` keys, `'nexaryx-security'` in `BackupCodec` and `UpdateManifest`). Preserve for backward compatibility unless deliberately migrated with dual-read support.
- `P6-EXT-01`: Legacy FTC RSS feed (`consumer.ftc.gov/blog/gd-rss.xml`) returned HTTP 404 in editorial collector CI (`collect_threat_drafts.py`).
- `P6-EXT-02`: Licensed social-media icon library package pending owner delivery (monogram fallback currently active).
- `P6-EXT-03`: Asymmetric manifest signing (`Ed25519`) and remote push (`FCM`/`APNs`) not yet provisioned.
- `P6-DEV-01`: Physical-device manual acceptance testing & real Gemini API key testing pending.

---

## 3. Existing Feature Inventory

### 3.1 Implemented & Verified Functionality

| Domain | Status | Evidence / Key Modules |
| --- | --- | --- |
| **App Shell & 5-Tab Navigation** | Implemented | `app_shell.dart` (`Home`, `Learning`, `BASIRAH AI`, `Protection`, `Profile/Settings`) |
| **Splash & 4-Slide Onboarding** | Implemented | `splash_screen.dart`, `onboarding_screen.dart` (3:4 portrait artwork, AR/EN toggle, Skip) |
| **Educational Library** | Implemented | `nexaryx_bundle.json` (12 sections, 258 lessons, 5 guides), search + filters + bookmarks |
| **Gamification & Pathways** | Implemented | 6 learning pathways, XP ledger (max 200 tx), 5 levels, 8 badges, Daily Challenge bank |
| **Real-World Cyber Stories** | Implemented | `cybersecurity_stories.json` (9 documented incidents, 4:3 covers, quiz + verified references) |
| **BASIRAH AI Chat & Settings** | Implemented | BYOK Gemini API (`x-goog-api-key`), dynamic model discovery, connection test, encrypted API key |
| **BASIRAH AI Intelligence Center** | Implemented | 4-mode analyzer (message, link, situation, screenshot), consent gate, 20 offline scenarios, opt-in history (`false` default) |
| **Protection Center & Cyber SOS** | Implemented | 32-item Digital Safety Checklist, Security Score (0–100 self-assessment), 6 Cyber SOS workflows, encrypted notes & trusted contact, dialer/SMS confirmation |
| **Cyber Threat Radar** | Implemented | 8 bundled verified alerts, hardened HTTPS manifest client, strict validator, 12-entry Scam Watch, 10-platform Social Safety Center + StopNCII & Take It Down |
| **Notification Center (In-App)** | Implemented | 3-tab in-app inbox, local personalization, preferences (`quietHoursEnabled`/`cadence` stored only) |
| **Cyber Guardian Biometric Lock** | Implemented | `local_auth` (`biometricOnly: true`, `stickyAuth: true`), 30s grace window *(see `F-01`, `F-05`)* |
| **Design System & Theme Studio** | Implemented | 4 original themes (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`) + 4 Arabic font pairings + `Inter` + `JetBrainsMono` |
| **Backup & Restore** | Implemented | `BackupCodec` (JSON export/import, Phase 1 progress/settings only, 512 KB cap) |
| **Self-Update & Content OTA** | Implemented | GitHub `update.json`, SHA-256 verification, native Android `FileProvider` + signer/anti-downgrade check |
| **Developer Profile** | Implemented | `developer_screen.dart` (م. عمير العطاب, 4 categories, 46 services) |
| **Web Site & NEXARYX Studio CMS** | Implemented (Web-Only) | `web/` (Qwik + Qwik City + self-hosted single-admin Node CMS, Docker Compose, **disconnected from mobile**) |

### 3.2 Planned / Unimplemented Functionality (Platform Evolution)
- **Phase 01:** 20-theme Theme Studio across 5 collections (16 new themes pending).
- **Phase 02:** Firebase Authentication, Guest-to-Account upgrade, Email/Password, Google Sign-In, pseudonymous profiles, optional cloud sync, full account deletion/export, Firestore Security Rules, RBAC.
- **Phase 03:** Personalized onboarding (language step, ephemeral visual recommendation selector, interactive 20-theme preview, preset avatar system, integrated Guest/Sign-In step).
- **Phase 04:** Independent React/TypeScript/Vite Admin Portal, dynamic bilingual publishing system, image galleries via Cloudinary, private bookmarks, server-mediated aggregate reactions, FCM push notifications, offline reading cache.
- **Other Deferred Items:** `quietHoursEnabled`/`cadence` scheduling enforcement, `Ed25519` manifest signing, licensed social-media icon pack, `PrivacyInfo.xcprivacy`, OS deep links / App Links / Universal Links.

---

## 4. Current Architecture Overview

### 4.1 Directory Structure & Code Footprint (`mobile/`)

- **`mobile/lib/`**: **107 Dart files**, **39,206 lines** total
  - `core/` (`assets/`, `l10n/`, `theme/`, `utils/`, `widgets/`)
  - `data/` (`models/`, `repositories/`)
  - `features/` (`articles/`, `basirah/`, `biometric/`, `checklists/`, `gamification/`, `home/`, `learning/`, `onboarding/`, `protection/`, `settings/`, `shell/`, `splash/`, `stories/`, `threat_intel/`)
  - `services/` (`update_service.dart`)
  - `state/` (`app_controller.dart`, `update_controller.dart`)
- **`mobile/test/`**: **17 Dart test files** (100 test declarations, 120 executed tests with parameterized cases)
- **`mobile/scripts/`**: `build_bundle.mjs` (5,419 B), `collect_threat_drafts.py` (11,584 B), `configure_android.py` (28,337 B)
- **`mobile/assets/`**: 87 files, `7.88 MB` total (detailed in Section 6)

### 4.2 State Management & Dependency Injection

The app uses **100% vanilla Flutter `ChangeNotifier` + `ListenableBuilder`** with pure **constructor prop-drilling** (zero Provider, Riverpod, Bloc, or GetIt; `AmbientMotionScope` is the only `InheritedWidget`).

| Controller | File | Instantiation & Wiring | Dependencies | Disposal |
| --- | --- | --- | --- | --- |
| `AppController` | `state/app_controller.dart` (588 L) | `main.dart:24`, drilled through all screens | `NexaryxBundle`, `ProgressRepository`, `ProgressSnapshot`, `stories` | Never disposed (app-lifetime) |
| `UpdateController` | `state/update_controller.dart` (307 L) | `main.dart:43`, drilled to `AppShell`, `SettingsScreen` | `AppController`, `ContentRepository`, `NativeUpdaterBridge`, `UpdateHttpService` | `dispose()` never called in `main.dart` |
| `BasirahController` | `features/basirah/basirah_controller.dart` (567 L) | `main.dart:31` (`AppShell:84` fallback uses `InMemoryBasirahSecretStore`!) | `AppController`, `BasirahSecretStore`, `BasirahStorage`, `GeminiApiClient` | Disposed only if owned by `AppShell` |
| `BasirahIntelligenceController` | `features/basirah/basirah_intelligence_controller.dart` (411 L) | Lazy inside `AppShell:95` (duplicate fallback in `BasirahChatScreen:49` without `.init()`) | `BasirahController`, `BasirahAnalysisRepository`, 3 analysis services, **own `GeminiApiClient`**, `ScreenshotPicker` | **Missing `dispose()` override — leaks `http.Client`!** |
| `GamificationController` | `features/gamification/gamification_controller.dart` (419 L) | `main.dart:34`; listens to `appController` | `AppController`, `GamificationRepository`, clock | Disposed only if owned by `AppShell` |
| `ProtectionController` | `features/protection/protection_controller.dart` (369 L) | `main.dart:37` (`AppShell:107` fallback uses `InMemoryProtectionSecretStore`!) | `AppController`, `ProtectionRepository`, `SecurityScoreConfig` | No custom `dispose()` |
| `ThreatRadarController` | `features/threat_intel/threat_radar_controller.dart` (347 L) | `main.dart:40` (standalone) | `ThreatIntelligenceRepository` | Disposed only if owned by `AppShell` |
| `BiometricAuthenticationController` | `features/biometric/biometric_auth_controller.dart` (192 L) | Ephemeral inside `CyberGuardianScreen` & `SettingsScreen._handleBiometricToggle` | `BiometricGateway` (`local_auth`) | Properly disposed |

### 4.3 Navigation & Routing
- **Navigator 1.0 imperative routing only** via custom RTL-aware `FadeSlideRoute<T>` (`animated_ui.dart:484`). No named routes, `onGenerateRoute`, or `GoRouter`.
- **Launch flow:** `SplashScreen` (1150ms timer) → `OnboardingScreen` (if `!onboardingCompleted`) OR `CyberGuardianScreen` (if `biometricLockEnabled`) OR `AppShell`.
- **Primary tabs (`IndexedStack` in `app_shell.dart:530`):** `0` Home, `1` Learning (nested 4-tab `IndexedStack`: Checklists / Journey / Stories / Guides), `2` BASIRAH AI (center dock), `3` Protection, `4` Profile/Settings.
- **Navigation callbacks:** `AppShell` defines ~18 closures (`_openSection`, `_openLesson`, `_openThreatRadar`, `_openCyberSos`, `_handleInternalRoute`, etc.) prop-drilled down to tabs.
- **Modal bottom sheets (5):** Theme Studio, Bookmarks, BASIRAH History, Cyber SOS Trusted Contact, Threat Radar Sources.
- **Deep links:** **Zero OS-level deep links / App Links / Universal Links.** Only in-app Markdown link routing (`/checklist/<slug>`, `/article/<slug>`) via `AppShell._handleInternalRoute`.

### 4.4 Exhaustive Persistence Key Inventory

#### `SharedPreferences` — 43 Keys across 7 Repositories

| Repository | Keys |
| --- | --- |
| `ContentRepository` (`content_repository.dart`) | `nx_cached_bundle_json_v1`, `nx_cached_bundle_sha_v1` (2) |
| `ProgressRepository` (`progress_repository.dart`) | `nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_recent_v1`, `nx_read_stories_v1`, `nx_language_v1`, `nx_theme_v1`, `nx_skin_v2`, `nx_font_v2`, `nx_display_name_v1`, `nx_onboarding_done_v1`, `nx_auto_update_v1`, `nx_biometric_lock_v1` (14) |
| `GamificationRepository` (`gamification_repository.dart`) | `nx_gamification_schema_v1`, `nx_xp_total_v1`, `nx_xp_events_v1`, `nx_xp_ledger_v1`, `nx_achievements_v1`, `nx_daily_results_v1`, `nx_last_lesson_id_v1` (7) |
| `ProtectionRepository` (`protection_repository.dart`) | `nx_protection_schema_v1`, `nx_protection_checklist_v1`, `nx_protection_score_history_v1` (3) |
| `BasirahStorage` (`basirah_storage.dart`) | `nx_basirah_selected_model_v1`, `nx_basirah_discovered_models_v1`, `nx_basirah_verified_v1`, `nx_basirah_card_enabled_v1`, `nx_basirah_conversations_v1`, `nx_basirah_active_conv_v1` (6) |
| `BasirahAnalysisRepository` (`basirah_analysis_repository.dart`) | `nx_basirah_p4_history_optin_v1` (default `false`), `nx_basirah_p4_history_v1` (2) |
| `ThreatContentCache` (`threat_content_cache.dart`) | `p5_threat_manifest_json`, `p5_threat_manifest_version`, `p5_threat_etag`, `p5_threat_last_modified`, `p5_threat_last_synced_at`, `p5_threat_bookmarks`, `p5_threat_read_ids`, `p5_threat_personalization`, `p5_threat_notifications` (9) |

#### `FlutterSecureStorage` — 3 Keys across 2 Secret Stores
Both configure `AndroidOptions(encryptedSharedPreferences: true)` and `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device)`.
1. `nx_basirah_gemini_api_key_v1` (`basirah_secret_store.dart:28`) — User's BYOK Gemini API key
2. `nx_p3_trusted_contact_v1` (`protection_secret_store.dart:29`) — Encrypted JSON `TrustedContactConfiguration`
3. `nx_p3_incident_sessions_v1` (`protection_secret_store.dart:30`) — Encrypted JSON list of up to 30 `IncidentSession`s

### 4.5 Services, Networking & Offline Resilience

| Service | Endpoint / Mode | Timeouts / Caps / Retries | Notes |
| --- | --- | --- | --- |
| `UpdateHttpService` (`update_service.dart`) | GitHub Releases `update.json` (manual redirects `<=5`, HTTPS host allowlist) | Manifest `12s`/`64 KB`, Content `20s`/`4 MB`, APK `30s`/`45s`/`80 MB`; 0 retries/call | SHA-256 verified before apply; silent swallow on auto-check |
| `GeminiApiClient` (`gemini_api_client.dart`) | `https://generativelanguage.googleapis.com/v1beta` (`x-goog-api-key` header) | Discovery `20s`, Chat `30s`, Analysis `35s`; 1 schema-drop retry on HTTP `400` | Default `http.Client()` — **no `followRedirects=false` or response byte cap (`F-09`)** |
| `ThreatContentService` (`threat_content_service.dart`) | `raw.githubusercontent.com/.../threat_intel_manifest.json` (ETag/Last-Modified, manual redirects `<=3`) | `12s`, `512 KB`, 2 attempts on `5xx`/timeout | Preserves cached/bundled manifest on failure |
| `LinkAnalysisService` (`link_analysis_service.dart`) | **Never fetches submitted URL** (offline Layer 1+2 heuristics) | Layer 4 `UrlReputationProvider` is a stub (`UnavailableUrlReputationProvider`) | Graceful local fallback if optional AI fails |
| `ThreatPersonalizationService` | 100% pure Dart offline scoring | N/A | Zero network traffic |

### 4.6 Notifications, Localization & Existing Backend/Admin Reality
- **Notifications (`security_notification_center_screen.dart`):** Strictly **in-app only** (zero FCM/APNs/local scheduled notifications). **Bug:** `AppShell._openNotificationCenter` (`app_shell.dart:318-327`) omits `onOpenAlert`, so tapping an alert from Protection/Settings does nothing. `quietHoursEnabled` and `cadence` are persisted UI settings with zero runtime enforcement.
- **Localization (`app_strings.dart`):** Hand-coded bilingual class (1,232 lines, 536 `String get` getters + 47 parameterized methods/lists = **583 APIs**) with Arabic search normalization. **38 inline `isAr ? ... : ...` ternaries** exist outside `app_strings.dart` (mostly `developer_screen.dart` [11] and `story_detail_screen.dart` [9]).
- **Firebase / Auth / Mobile Backend:** **None** in `mobile/`.
- **Existing `web/` NEXARYX Studio (`web/admin/` + `ADMIN.md`):** Self-hosted single-admin Node.js HTTP server (`scrypt` + optional TOTP 2FA, flat JSON files `.nexaryx/content.json`, `views.json`, `auth.json`, `media/*.webp`, Docker Compose + GHCR). Manages **Qwik website SSR overrides only** — no Firebase, no RBAC, no mobile API, no Threat Radar publishing, and no push dispatch. **Must be kept distinct from the planned Phase 04 React/TS/Vite Firebase Admin Portal.**

### 4.7 Architectural Smells & Bottlenecks
1. **Duplicate domain systems:** Legacy `AppController.achievements` (5 badges) + `securityRankIndex` run in parallel with Phase 2 `GamificationController` (8 badges + 5 levels). Separate 258-item checklist vs 32-item safety checklist.
2. **Enum name collision:** `enum ThreatCategory` exists in both `basirah_analysis_models.dart:49` and `threat_intel_models.dart:4`.
3. **Duplicate service instances / resource leaks:** `BasirahIntelligenceController` creates its own `GeminiApiClient` and lacks `dispose()`. `BasirahChatScreen` duplicates fallback creation without `.init()`. `SettingsScreen` instantiates `ContentRepository()` inline. `OnboardingScreen` and `CyberGuardianScreen` drop `biometricGateway` when navigating to `AppShell`. `AppShell` silently falls back to `InMemory*SecretStore` if controllers are null.
4. **Oversized god files:** `home_screen.dart` (1,415 L), `app_strings.dart` (1,232 L), `settings_screen.dart` (1,126 L), `basirah_chat_screen.dart` (1,057 L), `developer_screen.dart` (1,006 L), `app_shell.dart` (914 L), `protection_center_screen.dart` (858 L).
5. **Partial backup & reset:** `BackupCodec` and `AppController.resetProgress()` cover **Phase 1 state only** — omitting Gamification, Protection, BASIRAH, and Threat Radar stores.
6. **Serial cold-start bootstrap:** `main.dart` awaits 7 sequential I/O operations before `runApp`.
7. **Hardcoded repo URLs:** Hardcoded in 4 separate files (`update_manifest.dart:45`, `threat_content_service.dart:49`, `settings_screen.dart:54-56`, `developer_services_data.dart:21`).
8. **Ephemeral native folders:** `mobile/android/` and `mobile/ios/` are not tracked in Git, complicating Firebase Gradle/CocoaPods/plist integration.

---

## 5. Design System and Theme Readiness Assessment

### 5.1 Preserved Original Themes (`mobile/lib/core/theme/nexaryx_colors.dart`)

All four approved original themes must remain **pixel-identical** in Phase 01 (plus existing legacy aliases `'rosePearl' => instaLight` and `'cyberEmerald' => instaDark` inside `NexaryxSkin.fromName`):

| Enum ID | Brightness | `surface` | `panel` | `text` | `sub` | `gold` (Primary) | `accentSecondary` | `onGold` | `essential` / `optional` / `advanced` / `info` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `instaLight` | Light | `#FFF9FC` | `#FFFFFF` | `#241A2D` | `#82758A` | `#D62976` | `#4F5BD5` | `#FFFFFF` | `#10B981` / `#FA7E1E` / `#D62976` / `#4F5BD5` |
| `instaDark` | Dark | `#11091D` | `#1C112E` | `#FAF6FF` | `#B7A7C9` | `#F472B6` | `#818CF8` | `#1D0A29` | `#34D399` / `#FBBF24` / `#FB7185` / `#818CF8` |
| `auroraViolet` | Dark | `#0B0918` | `#16122B` | `#F7F4FF` | `#B4ACCE` | `#B794F4` | `#F472B6` | `#140826` | `#34D399` / `#FBBF24` / `#FB7185` / `#60A5FA` |
| `obsidianGold` | Dark | `#09090D` | `#14141A` | `#F6F4EF` | `#ABA9B2` | `#F2C97D` | `#E8A56E` | `#171104` | `#4ADE80` / `#FBBF24` / `#F87171` / `#60A5FA` |

### 5.2 Quantitative Hardcoded Color & Theme-Conditional Scan (`mobile/lib/`)

| Pattern | Total Hits | Files | Breakdown |
| --- | ---: | ---: | --- |
| `Color(0x...)` | **224** | 18 | **125** in `nexaryx_colors.dart`; **99** across 17 other files |
| `Colors.*` | **73** | 24 | Highest: `basirah_activation_card.dart` (14), `nexaryx_theme.dart` (8), `developer_screen.dart` (7), `home_screen.dart` (6), `stories_screen.dart` (5) |
| `NexaryxSkin.` / `brightness ==` | **22** | 18 | Zero feature screens branch on `NexaryxSkin.` directly; 19 `brightness == Brightness.dark` checks across 15 files |

#### A. Theme-Breaking Hardcoded Colors & Contrast Bugs (MUST Tokenize in Phase 01)

| File | Issue & Exact Evidence |
| --- | --- |
| `core/theme/nexaryx_theme.dart` | `onSecondary: Colors.white` (L41), `onError: Colors.white` (L43), `SwitchThemeData` thumb `Colors.white` (L161), `FilledButtonThemeData` `foregroundColor: Colors.white` (L175) — **ignores `p.onGold`! Fails WCAG contrast (~1.6:1) on `obsidianGold` (`#F2C97D`)**. `SnackBarThemeData` (L193-194) hardcodes `#241A2D` & `Colors.white`. |
| `core/widgets/custom_toggle_switch.dart` | Hardcoded Instagram `_activeGradient` (L31-35), purple `offTrack`/`offBorder` (`0xFF2E2244`/`0xFFE7DDF5`/`0xFF4B376B`/`0xFFD4C5EC`, L63-64), and pink shadow `0xFFD62976` (L93). |
| `core/widgets/design_system.dart` | `NexaryxGradientButton` hardcodes `0xFF34D399` success stop (L34) and `Colors.white` foreground/spinner (L70, 75, 78, 88) — contrast failure on `obsidianGold`. |
| `features/onboarding/onboarding_screen.dart` | Hardcodes `_slideGradients` (L52-57) and purple/pink backdrop `[0xFF140924, p.surface]` / `[0xFFFFF4FA, p.surface]` (L113-115). |
| `features/biometric/cyber_guardian_screen.dart` | Full-screen opaque purple gradient `[0xFF120822, 0xFF201038]` / `[0xFFFFF9FC, 0xFFF3E8FF]` (L138-140) hides `AuroraBackdrop` and forces purple on all themes. |
| `features/biometric/cyber_shield_widget.dart` | Hardcodes ring greens/pinks (`0xFF34D399`, `0xFF6EE7B7`, `0xFFFB7185`, L86-88) and purple medallion (`0xFF281641`, `0xFF170B2A`, `0xFFF6EEFF`, L154-156). |
| `features/biometric/animated_fingerprint_widget.dart` | Hardcodes dark purple button fill `0xFF1F1033` (L119) instead of `p.panel`. |
| `features/home/digital_security_pulse_card.dart` | Hardcodes purple/pink card gradient `[0xFF211235, p.panel]` / `[0xFFFFF5FA, p.panel]` (L44-46). |
| `features/settings/developer_screen.dart` | Hardcodes purple/pink gradients on primary category card (L440-447) and CTA card (L852-854). |
| `features/basirah/basirah_activation_card.dart` & `basirah_chat_screen.dart` | Hardcodes online dot `0xFF34D399`, `Colors.white` text over `heroGradient`/`brandGradient`, and `Colors.white` CTA button with `p.goldDeep` text (breaks contrast if `goldDeep` is light). |
| `features/shell/app_shell.dart` | Center dock button uses `Colors.white` over `p.heroGradient` (L721, 735) — contrast failure on `obsidianGold`. |
| `core/widgets/nexaryx_logo.dart` | `_ShieldFingerprintPainter.shouldRepaint` (L255-260) **does NOT check `gradientColors`** (stale paint on theme change if `brandGradient` becomes dynamic). Same bug in `_RadialPainter.shouldRepaint` (`radial_progress.dart:145-150`). |

#### B. Acceptable Brand / Platform / Cinematic Constants
- `splash_screen.dart` (`#07070D` cinematic backdrop matching `cyberelle_mobile.webp` & adaptive icon `#07070D`).
- `platform_safety_repository.dart` (10 external social-platform brand accents; **minor note**: TikTok `#0F172A` and X `#334155` need luminance boost in dark themes).
- `developer_screen.dart` (WhatsApp/Email/LinkedIn/Portfolio brand buttons), `developer_services_data.dart` (4 category gradients), `articles_screen.dart` (5 decorative gradients), `app_controller.dart` (5 legacy badge gradients), `stories_screen.dart` (white over dark photo scrims).

### 5.3 Scalability Verdict for 20 Themes Across 5 Collections

The `ThemeExtension<NexaryxPalette>` architecture **can** cleanly support all 20 themes (Originals, Seasonal, Nature & Atmosphere, Cultural & Occasion, Cyber Edition) **without screen duplication or conditional styling**, provided 6 targeted refactors are completed in Phase 01:
1. Replace `NexaryxSkin.isLight` (`this == instaLight`) with `palette.brightness == Brightness.light`.
2. Introduce a declarative `ThemeRegistry` / `ThemeDefinition` holding `id`, `collection` (`originals`, `seasonal`, `natureAtmosphere`, `culturalOccasion`, `cyberEdition`), `nameAr`/`nameEn`, `taglineAr`/`taglineEn`, `brightness`, `palette`, `previewSwatches`, and optional seasonal decorative token. Remove hardcoded theme-name `switch` statements from `app_strings.dart:465-476`.
3. Expand `NexaryxPalette` (or add sibling `NexaryxSurfaceTokens` `ThemeExtension`) to tokenize `brandGradient` (or explicitly keep logo fixed via separate brand token), `screenBackdropGradient`, `cardAccentGradient`, `toggleActiveGradient`, `toggleOffTrack`, `toggleOffBorder`, `inverseSurface`, `onInverseSurface`, and `onAccent`. Enforce `p.onGold` (or luminance-safe contrast helper) everywhere foreground sits on `p.gold`/`heroGradient`.
4. Preserve all 4 original theme ID strings verbatim (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`) plus legacy aliases (`rosePearl`, `cyberEmerald`).
5. Track `_lastLightSkin` alongside `_lastDarkSkin` in `AppController` so toggling light↔dark preserves the user's chosen light theme.
6. Redesign `ThemeStudio` with collection filter chips / grouped horizontal carousels and a compact launcher card in `SettingsScreen` (avoiding a 20-card inline vertical grid). Also note: `FontStyleGrid` currently shows Arabic font previews in English mode even though `NexaryxTheme.build` forces `Inter` whenever `!isAr` — add an English pairing note or hide Arabic-only selector copy cleanly.

---

## 6. Visual Asset Inventory

### 6.1 Summary Breakdown (`mobile/assets/`)

- **Total Files:** **87 files** | **Total Raw Size:** **`7.88 MB`** (`8,263,921` bytes) | **Duplicate SHA-256 Hashes:** **`0`**

| Category | Path | Files | Total Size | Format / Dimensions / Alpha | Pubspec & Dart Ref Status |
| --- | --- | ---: | ---: | --- | --- |
| **App Icon Sources** | `assets/icon/` | 2 | `1,658.2 KB` | PNG `1024×1024` (`app_icon.png` no alpha; `app_icon_foreground.png` alpha) | Launcher icon config only (not bundled at runtime) |
| **Root Images** | `assets/images/` | 3 | `218.6 KB` | WebP (`app_icon_preview` 256², `omair-alattab` 640×960, **`crest` 900×617 alpha**) | **`crest.webp` (131.1 KB) is UNREFERENCED in Dart** |
| **Brand (`cyberelle/`)** | `assets/images/cyberelle/` | 3 | `167.6 KB` | WebP VP8 no alpha (`hero_wide` 1600×900, `celebration` 1280×720, `icon_portrait` 512²) | All referenced & registered |
| **Splash** | `cyberelle/splash/` | 1 | `108.7 KB` | WebP VP8 `900×1600` no alpha | Referenced & registered |
| **Mascot** | `cyberelle/mascot/` | 1 | `138.0 KB` | WebP VP8X `640×910` alpha | Referenced & registered |
| **Onboarding** | `cyberelle/onboarding/` | 3 | `148.5 KB` | WebP VP8 `720×960` (3:4) no alpha | All 3 referenced & registered |
| **Learning Pathways** | `cyberelle/learning/` | 6 | `143.4 KB` | WebP VP8X `384×384` alpha | All 6 referenced & registered |
| **Stories** | `cyberelle/stories/` | 9 | `359.2 KB` | WebP VP8 `960×720` (4:3) no alpha | All 9 referenced & registered |
| **Protection Center** | `cyberelle/protection/` | 8 | `176.2 KB` | WebP VP8X `384×384` alpha | All 8 referenced & registered |
| **Cyber SOS** | `cyberelle/cyber_sos/` | 6 | `126.9 KB` | WebP VP8X `384×384` alpha | All 6 referenced & registered |
| **Achievements** | `cyberelle/achievements/` | 8 | `210.4 KB` | WebP VP8X `384×384` alpha | All 8 referenced & registered |
| **Empty States** | `cyberelle/empty_states/` | 7 | `105.3 KB` | WebP VP8X `320×320` alpha | All 7 referenced & registered |
| **Fonts** | `assets/fonts/` | 26 | `4,078.5 KB` | TTF (7 families: Alexandria, Cairo, IBMPlexSansArabic, Inter, JetBrainsMono, ReadexPro, Tajawal) | **50.6% of total asset footprint**; note Alexandria lacks `400`, Cairo lacks `500` |
| **Data Bundles** | `assets/data/` | 4 | `420.6 KB` | JSON/TXT (`nexaryx_bundle.json` 292 KB, `cybersecurity_stories.json` 81 KB, `threat_intel_manifest.json` 29.7 KB, `notices.txt` 17.8 KB) | All registered & used |

- **Note on `assets/images/crest.webp`:** `131.1 KB`, `900×617` WebP with alpha, **zero references in `lib/` or `test/`**, yet implicitly eligible if root `assets/images/` is ever globbed (currently `pubspec.yaml` lists only `app_icon_preview.webp` and `omair-alattab.webp` explicitly, so `crest.webp` is **not registered in `pubspec.yaml`** — excluded from APK, safe to archive/confirm with owner; **do not delete in Phase 00**).
- **Runtime Memory (`cacheWidth`):** `CyberelleArtBadge`, `CyberelleEmptyArt`, `SplashScreen`, `StoriesScreen`, `OnboardingScreen`, and `SettingsScreen` header properly bound decode size via `cacheWidth`. **Six call sites decode full resolution without `cacheWidth`:** `settings_screen.dart:564` (`cyberelle_celebration.webp`), `settings_screen.dart:877` (`cyberelle_hero_wide.webp`), `settings_screen.dart:891` (`app_icon_preview.webp`), `settings_screen.dart:941` (`omair-alattab.webp` in 36×36 `CircleAvatar`), `developer_screen.dart:241` (`omair-alattab.webp` 108×108), and `platform_safety_screen.dart:37`.
- **Package Size Impact:** The 52 curated `cyberelle/` WebP assets are already tightly optimized (`1.65 MB`). Fonts (`3.98 MB`) dominate asset size; adding large raster wallpapers for 20 themes would bloat APK size significantly.

### 6.2 Future Asset Requirements (Phases 01–04)
- **Phase 01 (Theme Studio):** Prefer procedural vector/gradient/particle overlays for seasonal & atmospheric themes (e.g., light blossoms, subtle rain/stars/frost/geometric motifs via `CustomPainter`) instead of 16 heavy full-screen background images — keeping APK growth `< 200 KB`.
- **Phase 03 (Personalized Onboarding):** Optional curated **male, female, and neutral digital guardian preset avatars** (3–6+ compact WebP `384×384` with alpha, ~15–25 KB each = ~100–150 KB total), keeping `cyberelle.webp` untouched as the approved original mascot.
- **Phase 04 (Dynamic Publishing):** All post cover photos and galleries **must be delivered via Cloudinary** (with responsive `f_auto,q_auto` transforms & local LRU cache), never bundled inside the APK.
- **Pending External Asset (`P6-EXT-02`):** Licensed social-media platform icons (to replace monogram fallback in `PlatformBadgeWidget`).

---

## 7. Authentication and Privacy Readiness (Phase 02)

### 7.1 Reusable Existing Foundations
- `BiometricAuthenticationController` & `BiometricGateway` (`local_auth` abstraction, cleanly testable).
- `BasirahSecretStore` & `ProtectionSecretStore` (`FlutterSecureStorage` interfaces with in-memory test fakes).
- `BackupCodec` (`user_state.dart`) — hardened size/type/length/control-char validation pattern suitable for cloud-sync payload validation.

### 7.2 Three-Tier Data Classification & Cloud Boundary

| Tier | Examples | Local Storage | Cloud Upload / Sync? | Notes |
| --- | --- | --- | --- | --- |
| **Tier 1 — Strictly Device-Only Sensitive** | Gemini API key, Cyber SOS incident notes, trusted contact phone/name, BASIRAH chat transcripts, BASIRAH analysis history, biometric lock state, ephemeral onboarding recommendation choice | `FlutterSecureStorage` *(after fixing `F-04`)* | **NEVER uploaded automatically** (and ephemeral choice never even saved locally) | Zero admin visibility; cleared on explicit user wipe / iOS first-run sentinel |
| **Tier 2 — Optional Account-Scoped Sync** | Pseudonymous display name/handle, selected avatar preset ID, theme/font/language preference, completed checklist IDs, bookmarks, read stories, XP/level/badges/daily results, 32-item safety checklist booleans (no notes), Threat Radar read/bookmark IDs | `SharedPreferences` (scoped/namespaced per `uid` or guest) | **Optional opt-in only** via Firestore `/users/{uid}/...` | Strictly **NO gender field** in schema; private (`request.auth.uid == uid`), not discoverable by other users |
| **Tier 3 — Public Read-Only Content** | Published bilingual awareness posts, categories, Threat Radar alerts, bundled educational library | Bundled assets + local offline cache | Downloaded read-only (anonymous or authenticated) | Managed solely via privileged Admin Portal / trusted server mechanisms |

### 7.3 Security & Architecture Requirements for Phase 02
- **Guest-first access:** Core educational library, Protection tools, Cyber SOS, Threat Radar, and BYOK BASIRAH AI must remain fully usable **without mandatory registration**.
- **Auth methods:** Email/Password (with verification & rate limits) + Google Sign-In + Anonymous/Guest mode.
- **Account-specific cache isolation:** Current flat `SharedPreferences` keys have zero user prefix. Introduce an `AccountScope` wrapper (e.g., `guest` vs `uid_<hash>`) and implement full sign-out / account-deletion cleanup covering **all 7 local repositories + both secure stores** (fixing current `resetProgress()` partial wipe).
- **RBAC & Admin separation:** Use Firebase Auth **custom claims** (`role: 'admin' | 'editor'`) set exclusively via trusted server-side scripts/Admin SDK. Never store writable `role` flags in client-editable `/users/{uid}` documents.
- **Account deletion & data export:** Mandatory for both Google Play & Apple App Store compliance when offering account creation. Extend `BackupCodec` to v2 covering all non-Tier-1 modules for user-facing JSON export.
- **Security Rules Baseline:** Default deny (`allow read, write: if false;`), owner-only `/users/{uid}`, schema validation on every write, zero user-list queries (`allow list: if false;`).

### 7.4 Age-Related Privacy & Child-Safety Compliance

Because CYBERELLE covers online safety and harassment/blackmail awareness (including minors), **before enabling account registration**, the owner must establish an explicit age policy complying with:
- **COPPA (US, under 13):** Requires clear privacy policy, strict data minimization, no behavioral tracking/targeted ads, and **Verifiable Parental Consent (VPC)** *before* collecting personal info (email, account profile) from children under 13.
- **GDPR Article 8 (EU/UK, ages 13–16):** Default digital age of consent is **16** (lowered to 13–15 in specific member states); requires parental authorization below the national threshold and privacy-by-design defaults.
- **Google Play Families Policy:** Accurate target-audience declaration in Play Console; mixed-audience apps must show a **neutral age screen** (no pre-selected birth year) and avoid non-certified SDKs or persistent ad identifiers.
- **Apple App Store Guidelines:** Accurate age rating, strict third-party analytics/ad restrictions if entering Kids Category, and **parental gates** before external links/account actions for young users.

**Recommended Baseline:** Keep Guest Mode fully open to all ages with **zero personal data collection**. Gate cloud account creation behind a **neutral age screen** restricting self-service registration to **16+ (or 18+ initially)** until a formal legal review and VPC workflow are implemented for minors.

---

## 8. Personalized Onboarding Readiness (Phase 03)

### 8.1 Current First-Launch Audit
- `SplashScreen` (`splash_screen.dart:54-92`): 680ms animation + 1150ms timer → routes to `OnboardingScreen` if `!controller.onboardingCompleted`.
- `OnboardingScreen` (`onboarding_screen.dart`): 4 static slides with 3:4 portrait artwork, top-bar language toggle, Skip button.
- **Persistence:** `ProgressRepository._kOnboarding = 'nx_onboarding_done_v1'` (default `false`). Not included in `BackupCodec`.
- **Gaps identified:**
  1. Defaults to `'ar'` blindly (`progress_repository.dart:64`) — ignores device system locale on first launch.
  2. No dedicated avatar system exists today (`HomeScreen` shows `NexaryxLogo`; `SettingsScreen` shows `cyberelle.webp` mascot — inconsistent!).
  3. `OnboardingScreen` omits `biometricGateway` when replacing with `AppShell`.
  4. Settings replay onboarding omits optional controllers (safe only while `canPop()` is true).

### 8.2 Phase 03 Integration Blueprint & Zero-Persistence Guarantee
Proposed flow for **new installs only**:
1. **Language selection** (auto-preselected from device locale, user confirms AR/EN).
2. **Optional visual recommendation selector** (*Male / Female / Manual-Neutral*): **STRICTLY EPHEMERAL** local Flutter `State` variable inside the onboarding widget — **never written to `SharedPreferences`, `FlutterSecureStorage`, Firestore, analytics, crash logs, backups, or admin dashboards, and never used for permissions or access control**. Discarded immediately when onboarding finishes or is skipped.
3. **Interactive Theme Recommendations & Live Preview** across all 20 themes (with "Explore all 20" option).
4. **Optional Preset Avatar Selection** (compact bundled male/female/neutral guardian avatars or original CYBERELLE mascot; never requires camera/gallery permissions).
5. **Guest Access or Sign-In** (prominent "Continue as Guest" — never blocks access).
6. **Personalized Home** reflecting chosen theme, language, and avatar.

**Existing-User Protection:** Never rename or reset `nx_onboarding_done_v1`. Add a legacy-upgrade heuristic in `ProgressRepository.load()`: if `nx_onboarding_done_v1` is `null` (never set) but *any* legacy activity key exists (`nx_completed_v1`, `nx_viewed_v1`, `nx_bookmarks_v1`, `nx_read_stories_v1`, `nx_display_name_v1`, `nx_skin_v2`), automatically treat `onboardingCompleted = true` and default `avatarId` without showing onboarding.

---

## 9. Dynamic Publishing Readiness (Phase 04)

### 9.1 Proposed Architecture
- **Mobile Reader:** Existing Flutter app (`mobile/`), adding a dedicated publishing module with offline cache & private bookmarking.
- **Independent Admin Portal:** New separate **React + TypeScript + Vite** SPA hosted on Firebase Hosting — **completely separate from legacy `web/` NEXARYX Studio**.
- **Backend Services:** Firebase Auth (custom-claim RBAC), Cloud Firestore (posts/categories/drafts/private bookmarks), Cloudinary (image upload/transformation/CDN), Firebase Cloud Messaging (topic/targeted bilingual push), and a **trusted server-side execution layer** for privileged operations (publishing validation, signed Cloudinary uploads, aggregate reaction counters, FCM dispatch, custom-claim management).

### 9.2 Verified Free-Tier Limitations (2025/2026)

| Service | Plan | Verified Free-Tier Limits | Critical Constraint / Security Impact |
| --- | --- | --- | --- |
| **Cloud Firestore** | Spark (Free) | `1 GiB` stored · `50,000` reads/day · `20,000` writes/day · `20,000` deletes/day · `10 GiB`/mo egress | Daily quotas reset (no rollover). TTL/PITR/backups require Blaze. Aggressive local caching essential to avoid read exhaustion. |
| **Firebase Auth** | Spark (Free) | `50,000` MAUs (Email/Password, Google, Apple, Anonymous) | Phone/SMS auth **requires Blaze**. Identity Platform upgrade caps Spark at `3,000` DAUs. |
| **Firebase Hosting** | Spark (Free) | `10 GB` storage · `360 MB`/day transfer (~`10 GB`/mo) | Free SSL & custom domain; stops serving traffic if daily cap exceeded. |
| **Firebase Cloud Messaging (FCM)** | Spark & Blaze | **100% Free** (unlimited messages/topics) | Sending still requires a **trusted server credential** (Service Account / Admin SDK) — NEVER inside the Admin SPA or mobile app. |
| **Cloud Functions** | **Blaze ONLY** | **NOT available on Spark** (Blaze includes ~2M free invocations/mo across project) | Requires billing account enabled. If staying strictly billing-free, evaluate alternative trusted server runtime (e.g., authenticated GitHub Actions / Cloudflare Worker / VPS micro-service) without exposing secrets to clients. |
| **Cloudinary** | Free | **25 unified credits / rolling 30 days** (`1 credit` = `1 GB` storage OR `1 GB` bandwidth OR `1,000` transformations) | No auto-billing; soft throttling/suspension if exceeded. Always use `f_auto,q_auto` + client caching and **signed uploads** via trusted server. |

> [!CAUTION]
> **Never Compromise Security for Zero Cost:** Ordinary clients must **never** receive Cloudinary API secrets, FCM server keys, or direct write access to global reaction counters, published posts, or user roles. If the owner prohibits enabling Firebase Blaze billing, Phase 04 must run privileged operations through an authenticated, minimal external trusted endpoint (with strict rate limits, RBAC verification, and budget alerts) rather than weakening Firestore Security Rules.

### 9.3 Integration Boundaries with Existing App Features
- **Home Screen:** Compact "Latest Awareness" carousel fed by offline-cached published posts (separate from static 258-item checklist).
- **Learning Hub:** Keep static 258-item library, 6 pathways, and 9 curated stories authoritative; published posts appear as an additive dynamic feed/category.
- **Threat Radar:** Keep `threat_intel_manifest.json` + strict SHA-256 validator independent until Phase 04 unifies editorial publishing with signed payloads (never lower `ThreatRadar` integrity standards).
- **Notification Center:** Upgrade `SecurityNotificationCenterScreen` to merge FCM push notifications with local Threat Radar alerts, fixing the `AppShell._openNotificationCenter` `onOpenAlert` bug and wiring `quietHoursEnabled` + `cadence`.

---

## 10. Security Findings with Severity and Evidence

**Scope:** Defensive static code, architecture, build-script, and CI/CD review aligned with **OWASP MASVS v2** (not a formal certification or dynamic pen-test).  
**Hardcoded Secret Scan:** **CLEAN** — `0` real secrets/keys/tokens found (only dummy test fixture `AIzaSyDummyKey...` in `mobile/test/phase04_basirah_intelligence_test.dart:136,139`).  
**Logging / Debug Scan (`mobile/lib/`):** **CLEAN** — `0` occurrences of `print(`, `debugPrint(`, `kDebugMode`, `kReleaseMode`, `kProfileMode`.

### 10.1 Findings Summary (`0 Critical · 4 High · 7 Medium · 3 Low · 1 Informational`)

| ID | Severity | MASVS / Domain | Summary | Primary Locations |
| --- | --- | --- | --- | --- |
| **F-01** | **High** | MASVS-AUTH-2 / STORAGE-2 | Cyber Guardian relock overlay renders *behind* pushed sensitive routes (`IncidentWorkflowScreen`, `BasirahSettingsScreen`); no Android `FLAG_SECURE` or iOS app-switcher blur | `app_shell.dart:159-171,694-710`; `configure_android.py:338-550` |
| **F-02** | **High** | DevSecOps / Supply Chain | Unpinned CI actions (`@v2`, `@v4`, `@v5`) and unpinned `npm install js-yaml` run inside the privileged release-signing workflow | `.github/workflows/mobile.yml:83,87,93,371,375,469` |
| **F-03** | **High** | MASVS-PLATFORM-1 / Store | Published Play Store AAB (`NEXARYX-Security-release.aab`) is built *without* `CYBERELLE_PLAY_BUILD=true`, still shipping `REQUEST_INSTALL_PACKAGES` | `.github/workflows/mobile.yml:134-136,213-224`; `configure_android.py:16-30` |
| **F-04** | **High** | MASVS-STORAGE-1 / PRIVACY | Plaintext `SharedPreferences` stores unredacted BASIRAH Chat transcripts & opt-in analysis history; iOS Keychain items persist across app uninstall | `basirah_storage.dart:33-38,131-147`; `basirah_analysis_repository.dart:23-69`; `*_secret_store.dart` |
| **F-05** | **Medium** | MASVS-AUTH-2 / CRYPTO | Cyber Guardian is a UI-only gate: secrets decrypt eagerly in `main.dart` before unlock, lock flag is in plaintext `SharedPreferences`, disabling lock requires no auth | `main.dart:30-40`; `progress_repository.dart:54`; `settings_screen.dart:61-67`; `cyber_guardian_screen.dart:113-117` |
| **F-06** | **Medium** | MASVS-PRIVACY / LLM01–02 | BASIRAH Chat bypasses `BasirahPrivacyGuard`; Analyzer allows XML delimiter breakout (`</UNTRUSTED_USER_SUBMISSION>`), Arabic-digit (`٠-٩`) bypass, and URL `userInfo` leak | `basirah_controller.dart:371-447`; `basirah_analysis_prompt.dart:145-166`; `basirah_privacy_guard.dart:23-163`; `link_analysis_service.dart:102-103` |
| **F-07** | **Medium** | MASVS-STORAGE-2 / PRIVACY | `stripJpegExif` silently skips PNGs (default OS screenshot format); `image_picker` temp cache copies of sensitive screenshots are never deleted | `basirah_privacy_guard.dart:188-227`; `basirah_intelligence_controller.dart:34-48` |
| **F-08** | **Medium** | MASVS-NETWORK / CRYPTO | Threat manifest `contentSha256` is self-asserted & skipped if empty; wildcard subdomain/unscoped repo path allowlists; no Ed25519 signing or SPKI pinning | `threat_content_validator.dart:96-102`; `threat_source_registry.dart:244-258`; `update_manifest.dart:21-25` |
| **F-09** | **Medium** | MASVS-NETWORK-1 | `GeminiApiClient` uses default `http.Client()` (follows redirects automatically with custom `x-goog-api-key` header intact; no response body byte cap) | `gemini_api_client.dart:44-47,91-125,213-253,358-401` |
| **F-10** | **Medium** | MASVS-PLATFORM-2 / LLM05 | `BasirahChatScreen` renders untrusted LLM Markdown with clickable external links (including cleartext `http://` and `mailto:`) and zero confirmation dialog | `basirah_chat_screen.dart:899-903`; `nexaryx_markdown.dart:293-350`; `link_launcher.dart:9-24` |
| **F-11** | **Medium** | DevSecOps / CWE-918, 611 | `studio.yml` grants `packages: write` on PRs; `ci.yml` secret scan uses `--only-verified` and skips `mobile/pubspec.*`; `collect_threat_drafts.py` checks redirect URL *after* `urlopen` & uses stdlib `ElementTree` | `.github/workflows/studio.yml:40-46`; `ci.yml:45-47,196`; `collect_threat_drafts.py:155-167,214` |
| **F-12** | **Low** | MASVS-PLATFORM / iOS | iOS CI build omits `--obfuscate --split-debug-info`, `LSApplicationQueriesSchemes`, `PrivacyInfo.xcprivacy`; Keychain uses `first_unlock_this_device` instead of `unlocked_this_device` | `.github/workflows/mobile.yml:382-395`; `*_secret_store.dart` |
| **F-13** | **Low** | MASVS-RESILIENCE | `MainActivity.kt` `verifyDownloadedApkIdentity` uses `intersect` over `signingCertificateHistory` (accepting rotated-out keys/partial multi-signer overlap); local Gradle silently falls back to debug keystore | `configure_android.py:239-240,468-525` |
| **F-14** | **Low** | DevSecOps / CI Hygiene | Top-level `contents: write` & missing `timeout-minutes` in `insert-checklist.yml` & `maintain-gh-pages.yml`; `mobile.yml` `release` job lacks `timeout-minutes` & artifact `pattern:` | `.github/workflows/insert-checklist.yml`, `maintain-gh-pages.yml`, `mobile.yml:458-473` |
| **F-15** | **Informational** | Hygiene / Docs | Oversized HTTP streams return `null` without explicit subscription cancel; ProGuard could strip `android.util.Log.d/v`; doc-vs-code drift (see Section 2.5) | `update_service.dart:145-160`; `threat_content_service.dart:169-178`; `configure_android.py:173-199` |

### 10.2 Key Remediation Priorities
- **Immediate / Pre-Phase 02:** Fix **`F-01`** (move relock veil to `MaterialApp.builder`, add Android `FLAG_SECURE` + iOS blur), **`F-02`** (SHA-pin all `mobile.yml` actions + stop unpinned `npm install js-yaml`), **`F-03`** (run `CYBERELLE_PLAY_BUILD=true` for AAB + verify via `aapt2`/`bundletool`), **`F-04`** (encrypt BASIRAH chat/history + add iOS Keychain first-run wipe sentinel), and **`F-05`** (require biometric auth to disable lock, defer secret loading until unlock).
- **Phase 02 / Harden BASIRAH:** Fix **`F-06`** (run Privacy Guard on Chat, neutralize XML delimiters, normalize Arabic-Indic digits, strip `uri.userInfo`), **`F-07`** (re-encode/strip PNG chunks + delete `image_picker` temp files), **`F-09`** (`followRedirects=false` + byte cap in `GeminiApiClient`), and **`F-10`** (confirm external URL taps in AI chat + restrict cleartext `http://`).
- **Before Phase 04 / Release:** Fix **`F-08`** (fail closed on empty `contentSha256`, exact host/path checks, Ed25519 manifest signing), **`F-11`** (`studio.yml` PR token isolation, `osv-scanner` for Dart, safe redirect handler & `defusedxml`), **`F-12`** (iOS obfuscation, `PrivacyInfo.xcprivacy`, `unlocked_this_device`), **`F-13`** (exact `apkContentsSigners` equality), **`F-14`**, **`F-15`**.

### 10.3 Positive Controls Verified
- `AndroidManifest.xml`: `allowBackup="false"`, `usesCleartextTraffic="false"`, `network_security_config.xml` (system CAs only), `data_extraction_rules.xml`, `backup_rules.xml`, `minSdk = 23`, non-exported `FileProvider` scoped strictly to `cache/updates/`.
- API key transmitted solely via `x-goog-api-key` header with `sanitizeErrorMessage` redaction.
- Cyber SOS never auto-dials/auto-sends SMS and includes non-blaming blackmail/minors guardrails.
- `BackupCodec.tryDecode` enforces `512 KB`, `2000` items, `200` char IDs, and control-char rejection.
- `ci.yml`, `docker.yml`, `studio.yml`, and `threat-intel-drafts.yml` use SHA-pinned actions, `persist-credentials: false`, `env:`-passed expressions (no shell injection), and Trivy scanning.

---

## 11. Performance and Quality Baseline

### 11.1 Verified Automated Metrics (CI Run `53155379389`)

| Metric | Verified Baseline (`v1.0.53` / Run `53155379389`) | Prior (`v1.0.46`) |
| --- | ---: | ---: |
| Automated Tests Passed / Failed | **120 / 0** | 110 / 0 |
| `flutter analyze` Errors / Warnings | **0 / 0** | 0 / 0 |
| `flutter analyze` Infos | **111** (100% SDK `deprecated_member_use`) | 110 (`108` SDK + `2` actionable) |
| Line Coverage (LCOV) | **11,427 / 15,156 (`75.4%`)** | 10,922 / 15,143 (`72.13%`) |
| `arm64-v8a` APK Size | `25,069,455 B` (`23.91 MiB`) | `25,069,331 B` (`23.91 MiB`) |
| Universal APK Size | `61,154,589 B` (`58.32 MiB`) | `61,154,465 B` (`58.32 MiB`) |
| Release AAB Size | `60,593,218 B` (`57.78 MiB`) | `60,590,039 B` (`57.78 MiB`) |
| iOS Unsigned `Runner.app` / ZIP | `30.0 MB` / `15,396,937 B` (`15 MB`) | N/A |

### 11.2 Static Performance, Lifecycle & Accessibility Findings
- **Animation disposal:** All **8 `AnimationController`s across 7 `StatefulWidget`s** are properly disposed and respect `AmbientMotionScope`.
- **Background ticker waste (High impact):** `AppShell` and `LearningHubScreen` use `IndexedStack` **without `TickerMode`**, so `AuroraBackdrop` (10s infinite `CustomPaint`) keeps firing 60fps ticks on off-screen tabs (`HomeScreen` & `StoriesScreen`) simultaneously. Neither `AuroraBackdrop` nor `ThreatRadarVisualization` wraps its `CustomPaint` in `RepaintBoundary`.
- **Widget rebuild fan-out (High impact):** `NexaryxApp` wraps the entire `MaterialApp` in `ListenableBuilder(listenable: controller)`, rebuilding `ThemeData`/`ColorScheme`/`TextTheme` on every checklist toggle/bookmark/view event. `AppShell` wraps the entire `Scaffold` + all 5 `IndexedStack` tabs in a second `ListenableBuilder`.
- **Missing listener:** `HomeScreen` reads `threatRadarController` directly without a `ListenableBuilder`, so unread badge counts do not live-update independently.
- **Image decode memory:** 6 `Image.asset`/`AssetImage` call sites lack `cacheWidth` (listed in Section 6.1).
- **Blur cost:** `_FloatingGlassDock` uses `BackdropFilter(sigmaX: 18, sigmaY: 18)` at fixed `height: 68` — can impact frame times on budget Android GPUs.
- **Accessibility gaps:** Only **7 explicit `Semantics` widgets** exist across 107 files (plus 5 `ExcludeSemantics`). Missing `Semantics` on: `_FloatingGlassDock` tabs (`app_shell.dart:681`), `ScaleTap` wrapper (`animated_ui.dart:172`), `_SkinCard` / `_FontCard` (`theme_studio.dart`), and `HomeScreen` profile avatar (`home_screen.dart:180`). `ThreatRadarVisualization` markers are `34×34` (< 48dp touch target). `textScaler` clamped at `1.5` in `ThemeSkinGrid`/`FontStyleGrid`/achievements rail risks clipping at `1.8×–2.0×` system font sizes.

### 11.3 Unmeasured Metrics (Require Physical Device or Emulator)

| Measurement | Status |
| --- | --- |
| Cold / warm startup latency (ms) | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Frame rendering time (`p95`/`p99` ms, jank rate) | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Peak RAM / RSS & GPU texture memory | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Battery / background ticker impact | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Real-device TalkBack (Android) & VoiceOver (iOS) audit | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Physical biometric sensor flows (`local_auth`) | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / EMULATOR` |
| Real Google Gemini API end-to-end test (BYOK) | `NOT MEASURED — REQUIRES PHYSICAL DEVICE / OWNER KEY` |
| Signed iOS device rendering, SafeArea, photo picker | `NOT MEASURED — REQUIRES APPLE SIGNING & PHYSICAL DEVICE` |
| Android 16 KB native library page alignment | `NOT MEASURED — REQUIRES PLAY CONSOLE PRE-LAUNCH REPORT` |

---

## 12. Dependency and Infrastructure Assessment

- **Major dependency upgrades pending:** `flutter_secure_storage` (`9.2.4` → `11.2.0`) and `local_auth` (`2.3.0` → `3.0.4`). Both carry breaking API changes and should be upgraded in a dedicated PR before Phase 02 rather than mixed with Firebase packages.
- **Flutter 3.47+ deprecation trajectory:** All 111 `flutter analyze` infos stem from `package:flutter/material.dart` → `package:material_ui/material_ui.dart` migration notices. Keep deferred until ecosystem packages (especially Firebase plugins) align cleanly.
- **AGP / JDK-17 workaround:** `configure_android.py` disables `:image_picker_android:lintVitalAnalyzeRelease` to bypass an upstream `List.removeLast()` crash on JDK 17. Re-check when upgrading to JDK 21 or newer `image_picker_android`.
- **Missing Dart CVE scanning:** `ci.yml`'s `dependency-review` only inspects `web/package.json` & `web/yarn.lock`. Add `osv-scanner` covering `mobile/pubspec.lock` in CI.
- **Native project scaffolding risk:** Ephemeral `android/` & `ios/` generation works well for current pure-Flutter plugins, but adding Firebase (`google-services.json`, `GoogleService-Info.plist`, Gradle plugins, APNs/FCM entitlements, `PrivacyInfo.xcprivacy`) makes either **committing tracked `android/` & `ios/`** or expanding Python/shell patch scripts mandatory.
- **Web NEXARYX Studio independence:** `web/` uses Qwik/Node/Docker/VPS (`studio.yml`, `docker/studio.yml`) with zero coupling to Flutter. Maintain independent CI/CD pipelines.

---

## 13. Integration Conflict Matrix

| Domain | Current Owner | Evolution Owner (Phase) | Potential Conflict Risk | Single Source of Truth / Mitigation |
| --- | --- | --- | --- | --- |
| **Theme Engine** | `nexaryx_colors.dart`, `nexaryx_theme.dart`, `theme_studio.dart` | Phase 01 Theme Studio | Breaking original 4 palettes; white-on-gold contrast; `isLight` bugs | Centralized `CyberelleThemeRegistry` preserving 4 original palettes verbatim + golden/unit color regression tests |
| **Authentication** | None (local `BiometricAuthenticationController` only) | Phase 02 Auth (+ Biometric lock) | Confusing *local app lock* with *cloud user identity* | Keep `BiometricAuthenticationController` solely as local screen gate; separate `AuthController` for Firebase identity |
| **Navigation** | `AppShell` (Navigator 1.0 + 18 closures) | Phases 02–04 (Auth, Onboarding, FCM deep links) | Prop-drilling explosion; FCM push clicks failing to route | Introduce typed `AppRouter` / `GlobalKey<NavigatorState>` + route-coordinator service in Phase 02 |
| **Local Preferences** | 43 `SharedPreferences` keys across 7 repos | Phases 01–04 | Key collisions; partial logout wipe; guest/account bleed | Register all keys in central `StorageKeys` manifest with account-scope prefix helper |
| **Secure Storage** | `BasirahSecretStore`, `ProtectionSecretStore` (3 keys) | Phase 02 (+ `F-04` fix) | iOS Keychain surviving uninstall; secrets accidentally synced | Single `SecureVaultService` + iOS first-run sentinel; strict Tier 1 non-sync contract |
| **Firebase Config** | None | Phases 02 & 04 | Ephemeral `android/`/`ios/` losing Gradle/plist config; bundle ID casing mismatch | Decide tracked native folders vs deterministic CI patching; register both `com.nexaryx.nexaryx_security` & `com.nexaryx.nexaryxSecurity` |
| **Firestore Schema & Rules** | None | Phases 02 & 04 | Client-editable roles, user enumeration, counter tampering | Versioned `firestore.rules` + emulator unit tests; custom claims only; default-deny |
| **Notifications** | In-app `SecurityNotificationCenterScreen` | Phase 04 (FCM + local prefs) | Duplicate alert feeds; broken `onOpenAlert` callback; ignored quiet hours | Unify into `NotificationHubController` merging FCM + Threat Radar alerts |
| **Threat Intelligence** | `ThreatRadarController` + `threat_intel_manifest.json` | Phase 04 (Publishing) | Weakening SHA-256/allowlist validation if mixed with CMS drafts | Keep strict validator & `draft` rejection; require Ed25519 signing for remote feeds |
| **Learning Progress** | `AppController` + `GamificationController` (dual badges!) | Phase 02 (Optional sync) | Syncing conflicting legacy vs Phase 2 badge lists | Unify/document canonical XP & badge source before syncing `/users/{uid}/progress` |
| **BASIRAH AI** | `BasirahController` + `BasirahIntelligenceController` | Phase 02+ (`F-04`, `F-06`, `F-07`, `F-09`) | Duplicate `GeminiApiClient`; chat history synced accidentally | Share one `GeminiApiClient`; strictly Tier 1 device-only; fix Chat privacy guard |
| **Cyber SOS** | `ProtectionController` + `ProtectionSecretStore` | Phase 02 (`F-01`, `F-04`) | Incident notes or trusted contacts leaving device | Hard architectural rule: **never** import cloud/Firebase repos into `features/protection/` SOS store |
| **Localization** | `app_strings.dart` (583 APIs) + 38 inline ternaries | Phases 01–04 | Unlocalized theme/onboarding/publishing strings; RTL drift | Move inline ternaries into structured localization modules (`app_strings` split by feature or ARB) |
| **Visual Assets** | `CyberelleAssets` (49/52 WebPs) | Phases 01, 03, 04 | APK bloat; replacing approved mascot | Keep `CyberelleAssets` typed registry; use procedural theme art + Cloudinary for Phase 04 posts |
| **Admin Portal** | `web/admin/` (Qwik/Node CMS) | Phase 04 (React/TS/Vite SPA) | Confusing website CMS with mobile publishing portal | Separate top-level directory (e.g., `admin-portal/`) and separate Firebase Hosting target |
| **Publishing Services** | `collect_threat_drafts.py` (GitHub drafts) | Phase 04 (Firestore + Cloudinary) | Two competing editorial pipelines | Define clear boundary: draft collector stays read-only/advisory feeding human review in Admin Portal |

---

## 14. Data Preservation and Migration Strategy

1. **Zero-loss upgrade guarantee:** Every existing user on `mobile-v1.0.53` (or earlier `v1.0.x` signed releases) upgrades in place over the same 4096-bit RSA key (`7c9f93b0...`) with **all 43 `SharedPreferences` keys and 3 `FlutterSecureStorage` keys preserved**.
2. **Theme ID compatibility:** Keep `instaLight`, `instaDark`, `auroraViolet`, `obsidianGold` plus aliases `rosePearl` and `cyberEmerald` permanently in `fromName()`. Unknown future IDs fall back gracefully to `instaLight`.
3. **No forced re-onboarding:** Keep `nx_onboarding_done_v1` intact; add legacy activity heuristic if missing (Section 8.2).
4. **Guest-to-Account migration (Phase 02):** When an existing guest signs in for the first time, offer an explicit one-time local-to-cloud merge preview (Tier 2 data only; **never** upload Tier 1). Use deterministic union/max merge rules (completed lessons = set union, XP ledger = deduped transaction IDs, bookmarks = set union, preferences = user chooses local vs cloud).
5. **Unified `BackupCodec` v2:** Extend export/import from Phase 1-only to include Gamification, Protection checklist/score history (excluding trusted contact/SOS notes by default or explicitly flagged), and Threat Radar preferences/bookmarks — remaining backward-compatible with v1 backups.
6. **Clean sign-out & account deletion:** Replace partial `AppController.resetProgress()` with a coordinated wipe across all repositories. Add the iOS Keychain first-run wipe sentinel (`F-04`) so uninstalling fully erases Tier 1 secrets.

---

## 15. Recommended Architecture for Platform Evolution

```mermaid
flowchart TD
    subgraph Client["CYBERELLE Flutter Mobile App"]
        UI["UI Layer (5 Tabs + Theme Studio + Onboarding + Publishing Reader)"]
        Shell["AppShell & Top-Level Privacy Veil (MaterialApp.builder)"]
        Nav["AppRouter / Deep-Link Coordinator"]
        DI["AppDependencies Container (Scoped ChangeNotifier / ValueNotifier)"]

        ThemeC["ThemeController (20 Themes / 5 Collections + _lastLightSkin)"]
        AuthC["AuthController (Guest / Email / Google — Zero Gender Fields)"]
        CoreC["AppController, Gamification, Protection, BASIRAH, ThreatRadar, Publishing"]

        Local["LocalStorageService (Versioned + Account-Scoped SharedPreferences)"]
        Vault["SecureVaultService (FlutterSecureStorage — Tier 1 Device-Only)"]
        Cache["Offline Content & Media Cache"]
    end

    subgraph Cloud["Platform Evolution Cloud Boundary (Phase 02 & 04)"]
        FAuth["Firebase Auth (Custom Claims RBAC)"]
        FS["Cloud Firestore (Default-Deny Security Rules)"]
        FCM["Firebase Cloud Messaging"]
        Trusted["Trusted Server Layer (Cloud Functions on Blaze OR External Endpoint)"]
        Cloudy["Cloudinary (Signed Uploads, f_auto,q_auto)"]
    end

    subgraph Admin["Independent Admin Portal (Phase 04)"]
        SPA["React + TypeScript + Vite SPA (Firebase Hosting)"]
    end

    UI --> Shell --> Nav --> DI
    DI --> ThemeC & AuthC & CoreC
    ThemeC & CoreC --> Local
    CoreC -->|"Tier 1 NEVER synced"| Vault
    CoreC --> Cache
    AuthC <--> FAuth
    CoreC <-->|"Tier 2 Optional Sync"| FS
    FCM --> Nav
    SPA <--> FAuth
    SPA <-->|"Authorized Editor/Admin Writes"| FS
    SPA --> Trusted
    Trusted --> Cloudy
    Trusted --> FCM
    Trusted --> FS
    Cloudy -->|"Read-Only Media CDN"| Cache
```

**Core Architectural Principles**
- **Split `ThemeController` from `AppController`** so `MaterialApp` only rebuilds on theme, font, or locale change — eliminating full-app rebuild fan-out.
- **Keep one `GeminiApiClient`** shared between `BasirahController` and `BasirahIntelligenceController` (with `dispose()` implemented).
- **Wrap `IndexedStack` children in `TickerMode`** and wrap animated `CustomPaint` widgets (`AuroraBackdrop`, `ThreatRadarVisualization`) in `RepaintBoundary`.
- **Replace prop-drilling** incrementally with a lightweight `AppDependencies` `InheritedWidget` (zero heavy framework migration required unless desired).

---

## 16. Proposed Implementation Boundaries for Upcoming Phases

| Phase | Scope & Key Deliverables | Explicit Non-Goals | Entry / Exit Gate |
| --- | --- | --- | --- |
| **Phase 01: Premium Theme Studio** | Expand `NexaryxPalette`/surface tokens; preserve 4 originals verbatim; implement all 20 themes (5 collections); fix contrast bugs (`onGold`), `isLight`, `_lastLightSkin`, `shouldRepaint`; redesign grouped `ThemeStudio`; tokenize 12 theme-breaking files; add `TickerMode` & `RepaintBoundary` quick wins; split `ThemeController` | No Firebase, no auth, no onboarding changes, no publishing/admin portal | Entry: Owner approves Phase 00. Exit: 20 themes × AR/EN tests pass, original 4 verified unchanged, contrast checks pass in CI. |
| **Phase 02: Privacy-First Auth & Accounts** | Remediate **`F-01`–`F-05`**, **`F-06`–`F-07`**, **`F-09`–`F-10`**; decide native Android/iOS strategy; integrate Firebase Auth (Guest/Email/Google), pseudonymous profiles (NO gender), account-scoped storage, optional Tier 2 sync, `BackupCodec` v2, account deletion/export, Firestore Security Rules + emulator tests, neutral age screen | No Phase 03 visual onboarding overhaul, no Phase 04 CMS/Admin Portal | Entry: Owner approves Firebase setup, Blaze/server decision, minor policy. Exit: Rules tests pass, Tier 1 verified device-only, zero `F-01`–`F-04` open. |
| **Phase 03: Personalized Onboarding & Adaptive Experience** | New-user flow: Language (device-locale default) → Ephemeral M/F/Neutral selector (RAM-only) → 20-theme recommendations & preview → Optional bundled preset avatars → Guest/Sign-In → Personalized Home; legacy-user skip heuristic | Never persist/log/transmit M/F selection; never force existing users to repeat onboarding | Entry: Phases 01 & 02 complete. Exit: Automated test proving ephemeral selector never reaches disk/network & existing-user upgrade skips onboarding. |
| **Phase 04: Dynamic Publishing & Admin Portal** | Separate React/TS/Vite Admin Portal on Firebase Hosting; bilingual posts, galleries (Cloudinary signed uploads), drafts/publish workflow, private bookmarks, server-mediated aggregate reactions, FCM push + quiet hours/cadence, offline reader; fix `AppShell._openNotificationCenter` | Never expose secrets in SPA; never weaken Threat Radar SHA-256 validator; keep `web/` Studio separate | Entry: Phase 02 RBAC & trusted server runtime ready. Exit: End-to-end RBAC negative tests pass (ordinary user cannot publish/enumerate/tamper counters). |
| **Phase 05: Final Integration, Quality & Security Audit** | Full regression across Phases 01–04; remediate **`F-08`**, **`F-11`–`F-15`**; full TalkBack/VoiceOver, text scaling (`2.0×`), physical-device Android & iOS validation, `osv-scanner`, updated MASVS/SBOM/Privacy docs | No new feature expansion | Exit: Zero Critical/High findings; physical-device checklist signed off. |
| **Phase 06: Production Release** | Separate signed direct APK (self-update) and Play Store AAB (`CYBERELLE_PLAY_BUILD=true` verified); iOS App Store signed build with `PrivacyInfo.xcprivacy`; Play Data Safety & App Store privacy labels; release notes & monitoring | — | Exit: Owner sign-off on store submissions & production rollout. |

---

## 17. CI/CD Verification Evidence

### 17.1 Verified GitHub Actions Runs

| Workflow | Run ID & URL | Commit SHA | Trigger / Date | Result | Key Verified Evidence |
| --- | --- | --- | --- | --- | --- |
| **`NEXARYX Mobile`** | [`53155379389`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53155379389) | `5427e0d6d45222a2863bacbcb56dba1e1c96d64f` | `workflow_dispatch` · `2027-01-01T14:59:31Z` (9m26s) | **SUCCESS** | Android job [`164603783893`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53155379389/job/164603783893): **120 tests passed**, LCOV **`11,427 / 15,156` (75.4%)**, `flutter analyze` `111` infos (`deprecated_member_use` only, 0 errors/warnings), signed APKs + AAB built & V2 verified.<br>iOS job [`164603784108`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53155379389/job/164603784108): unsigned `Runner.app` `30.0 MB` on `macos-15-intel`, `CYBERELLE-iOS-unsigned.zip` `15,396,937 B`.<br>Release job [`164606388540`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53155379389/job/164606388540): published `mobile-v1.0.53`. |
| **`NEXARYX Studio`** | [`53156636119`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53156636119) | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` | `push` · `2027-01-01T15:10:02Z` (2m19s) | **SUCCESS** | `check` job [`164607617637`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53156636119/job/164607617637) & `image` job [`164607830617`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53156636119/job/164607830617) (incl. Trivy HIGH/CRITICAL gate) passed; `deploy` skipped (`DEPLOY_ENABLED != 'true'`). |
| **`CYBERELLE Threat Intel Drafts`** | `53146739023` | `master` | `workflow_dispatch` · `2027-01-01T13:43:09Z` (12s) | **SUCCESS** | Bundled manifest validated; drafts uploaded (never auto-publishes). |

**Android `aapt2` Permissions Verified on `NEXARYX-Security-arm64-v8a.apk` (Run `53155379389`):**
- `android.permission.INTERNET`
- `android.permission.ACCESS_NETWORK_STATE`
- `android.permission.USE_BIOMETRIC`
- `android.permission.USE_FINGERPRINT`
- `android.permission.REQUEST_INSTALL_PACKAGES` *(expected on direct GitHub APK; **must be omitted from Play Store AAB — see `F-03`**)*
- `com.nexaryx.nexaryx_security.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`

### 17.2 Pending External / Physical-Device Validations
- Physical Android device install, in-place upgrade over `v1.0.46`/`v1.0.43`, Cyber Guardian biometric sensor flows, Cyber SOS dial/SMS intents, TalkBack, 1.0×/1.4×/2.0× text scaling, and real Gemini API key verification.
- Apple Developer Program enrollment, signing certificates/provisioning, `PrivacyInfo.xcprivacy`, and physical iOS device verification.
- Google Play Console Data Safety form, hosted privacy policy URL, and 16 KB page-size pre-launch report.

---

## 18. Unresolved Issues and Required Owner Decisions

| # | Decision Required | Options / Impact | Needed Before |
| --- | --- | --- | --- |
| **D-01** | **Phase 01 Logo & Gradient Policy:** Should `brandGradient` on the CYBERELLE logo stay the fixed original 5-stop signature across all 20 themes, or adapt per theme? | Fixed logo protects instant brand recognition; theme-adaptive UI accents (`heroGradient`, toggles, cards) still harmonize every theme. | Phase 01 start |
| **D-02** | **Security Remediation Timing (`F-01`–`F-04`):** Fix High findings immediately in a small pre-Phase-01 hardening PR, or bundle into Phase 02? | Strongly recommend fixing **`F-02` & `F-03`** (CI pinning + Play AAB flag) right away and **`F-01` & `F-04`** before/at start of Phase 02. | Phase 01 / 02 |
| **D-03** | **Native Android/iOS Repo Strategy:** Commit tracked `mobile/android/` & `mobile/ios/` to Git, or keep ephemeral CI scaffolding with expanded patch scripts? | Tracking native folders is far cleaner and less brittle once Firebase Gradle/plist/entitlements/PrivacyInfo arrive. | Phase 02 start |
| **D-04** | **Phase 04 Trusted Server & Billing:** Approve Firebase **Blaze** plan (with budget caps/alerts; still within free monthly invocations at low scale) or designate an alternative trusted server runtime for signed uploads, counters & FCM? | Cloud Functions require Blaze. Security rules must NOT be weakened to stay on Spark. | Phase 04 start |
| **D-05** | **Minors & Age-Gating Policy:** Confirm minimum age for self-service cloud accounts (recommended: Guest open to all, accounts `16+` or `18+` with neutral age screen until VPC legal review is done). | Required for COPPA, GDPR Art. 8, Play Families & App Store compliance. | Phase 02 start |
| **D-06** | **Dual Achievement / Rank Systems & Dependency Upgrades:** Keep legacy `AppController.achievements` (5 badges) alongside Phase 2 `GamificationController` (8 badges) or unify into one? Approve major upgrades `flutter_secure_storage 11.x` & `local_auth 3.x`? | Prevents syncing duplicate badge schemas in Phase 02 and resolves 2-major-version drift. | Phase 02 start |
| **D-07** | **Unused / External Visual Assets:** Archive or keep unreferenced `assets/images/crest.webp` (131.1 KB)? Provide licensed social-media icon pack (`P6-EXT-02`)? Provide/commission optional male/female/neutral avatar presets for Phase 03? | Keeps asset bundle clean and prepares Phase 03 visual polish. | Phase 03 start |
| **D-08** | **Web NEXARYX Studio Separation:** Confirm `web/` Qwik NEXARYX Studio remains separate from the new Phase 04 React/TS/Vite Firebase Admin Portal (`admin-portal/`). | Prevents accidental coupling or feature confusion. | Phase 04 start |

---

## 19. Phase 01 Readiness Assessment & Completion Gate

### Gate Status: **`READY WITH CONDITIONS`**

**Justification:**
- The repository is clean, recoverable on local branch `chore/platform-evolution-audit` at `936b7fb913304df6a7981aedccaf2cef10e7f2a7`, and backed by green GitHub Actions CI (`120/120` tests, `75.4%` coverage, signed Android release `mobile-v1.0.53`, verified unsigned macOS iOS build).
- **Why not unconditionally `READY FOR PHASE 01`:**
  1. Owner must confirm **`D-01`** (fixed vs adaptive logo `brandGradient`) and **`D-02`** (timing of High security fixes **`F-01`–`F-04`**).
  2. Before Phase 01 ships, all 12 theme-breaking hardcoded files (Section 5.2A), `NexaryxSkin.isLight`, `obsidianGold` white-on-gold contrast defects, missing `_lastLightSkin`, and `shouldRepaint` bugs must be resolved without altering the 4 original palettes.
  3. Subsequent phases carry explicit gates: **`D-03`/`D-05`/`D-06`** + **`F-01`–`F-04`** before Phase 02; preset avatar assets (`D-07`) before Phase 03; trusted server / Blaze decision (`D-04`) + **`F-08`** + `D-08` before Phase 04.
- **Not `BLOCKED`:** No critical build/test failure, repository corruption, missing baseline, or active secret leak prevents Phase 01 Theme Studio work from starting once approved.

### Files Created or Modified in Phase 00
- **Created:** `docs/platform-evolution/PHASE_00_AUDIT_REPORT.md`
- **Local Branch Created (unpushed):** `chore/platform-evolution-audit` at `936b7fb913304df6a7981aedccaf2cef10e7f2a7`
- **Modified Existing Files:** **None** (`0` code, test, workflow, asset, or existing doc files modified)

### Assumptions, Limitations & Unverified Claims
- **No local Flutter/Android SDK:** Static analysis, test execution, and build verification rely strictly on authoritative GitHub Actions logs (`53155379389`, `53156636119`, `53146739023`); no local `flutter analyze`/`flutter test` was claimed or run.
- **Dynamic testing not performed:** Runtime performance metrics, physical biometric prompts, TalkBack/VoiceOver readback, real Gemini API requests, Play Console 16 KB alignment, and signed iOS execution remain unverified (Section 11.3).
- **Cloud limits snapshot:** Firebase Spark/Blaze and Cloudinary Free limits reflect verified official pricing/documentation as of audit research and must be re-verified immediately before provisioning in Phases 02/04.
- **No automated transitive Dart CVE scanner:** Only `dart pub outdated --no-dev-dependencies` runs in CI today; transitive vulnerability auditing requires adding `osv-scanner` (`F-11`).

---

> [!NOTE]
> **Awaiting Project-Owner Approval:** Phase 00 is complete. Execution is **paused** — no Phase 01 work will begin until the project owner reviews this report, resolves applicable decisions (`D-01`–`D-08`), and explicitly authorizes proceeding to Phase 01.
