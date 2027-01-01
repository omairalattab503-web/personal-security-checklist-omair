# CYBERELLE — Platform Evolution
## Phase 00.1: Security Remediation & Foundation Hardening Report

**Report Date:** 2027-01-01  
**Branch:** `fix/platform-evolution-foundation`  
**Audit Baseline (`master`):** `936b7fb913304df6a7981aedccaf2cef10e7f2a7` (`mobile-v1.0.53`)  
**Phase 00 Audit Commit (`chore/platform-evolution-audit`):** `f619fd1`  
**Final CI-Verified Code Commit (`fix/platform-evolution-foundation`):** `60c2fffa2919bc2d5bc4ebe6abec83039b169625`  
**Latest Public Release (Unchanged):** `mobile-v1.0.53`  
**Completion Gate Status:** **`READY WITH CONDITIONS`**

> **Verification Disclaimer:** This report summarizes source-code changes, static analysis, automated unit/widget/security regression tests, and GitHub Actions CI builds (signed Android Direct APKs, signed Google Play AAB, and unsigned iOS `Runner.app`). **It is NOT a formal OWASP MASVS certification, third-party penetration test, or physical-device validation.** Checks requiring physical Android/iOS hardware or Apple Developer signing remain explicitly **pending**.

---

## 1. Executive Summary

Phase 00.1 remediated all **four High-severity findings (`F-01`, `F-02`, `F-03`, `F-04`)** and prioritized **Medium/Low findings (`F-05`, `F-06`, `F-07`, `F-09`, `F-10`, `F-11` partial, `F-12` partial, `F-13`, `F-14`)** documented in [PHASE_00_AUDIT_REPORT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_00_AUDIT_REPORT.md), without modifying CYBERELLE's branding, the four original themes, existing educational content, navigation structure, or release-signing identity.

Authoritative GitHub Actions validation on commit `60c2fffa2919bc2d5bc4ebe6abec83039b169625` passed **100% green across all three `NEXARYX Mobile` jobs**:

- **`Analyze & Test (Zero Secrets)`:** `0` analyzer errors, `0` warnings (`119` SDK deprecation infos), **`134 / 134` tests passing** (up from `120`), **`12,104 / 15,890` LCOV line coverage (`76.2%`, up from `75.4%`)**.
- **`Build Direct APK & Play Store AAB (Verified Manifests)`:** Direct APKs retain `REQUEST_INSTALL_PACKAGES` for authorized self-update; Google Play AAB (`CYBERELLE_PLAY_BUILD=true`, `DISTRIBUTION_CHANNEL=play`) **omits `REQUEST_INSTALL_PACKAGES` and the APK-update `FileProvider`** (verified in both merged XML and binary protobuf `base/manifest/AndroidManifest.xml`). Both share the exact unchanged release keystore (`SHA-256: 7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`).
- **`Build iOS (unsigned verification)`:** Obfuscated unsigned `Runner.app` built on `macos-15-intel` with `CFBundleDisplayName=CYBERELLE`, `LSApplicationQueriesSchemes`, `NSFaceIDUsageDescription`, `NSPhotoLibraryUsageDescription`, `ITSAppUsesNonExemptEncryption=false`, and `AppDelegate.swift` task-switcher blur veil (`privacyBlurTag`).
- **`Publish Signed GitHub Release`:** **Skipped** as authorized (latest public release remains `mobile-v1.0.53`).
- **`⚙️ Workflow review` (`actionlint` + `zizmor`):** **0 errors / 0 findings across all 8 workflows**.

---

## 2. Baseline & Commit Progression

| Reference | Commit SHA | Purpose |
| --- | --- | --- |
| `master` (untouched baseline) | `936b7fb913304df6a7981aedccaf2cef10e7f2a7` | Baseline `mobile-v1.0.53` (120 tests, `11,427 / 15,156 = 75.4%` LCOV) |
| `chore/platform-evolution-audit` | `f619fd1` | Phase 00 comprehensive audit report (`docs/platform-evolution/PHASE_00_AUDIT_REPORT.md`) |
| `fix/platform-evolution-foundation` | `df4f949` | `LocalEncryptedStore` (AES-256-GCM), `ScreenSecurityService` (`FLAG_SECURE`), `KeychainInstallGuard`, `BasirahStorage` & `BasirahAnalysisRepository` migration (`F-01`, `F-04`, `F-12`) |
| `fix/platform-evolution-foundation` | `db748c9` | Global `AppSecurityGate`, biometric disable auth, `BasirahPrivacyGuard` & `GeminiApiClient` hardening, Play channel gating, shared client ownership (`F-01`, `F-05`, `F-06`, `F-07`, `F-09`, `F-10`) |
| `fix/platform-evolution-foundation` | `b570a05` | SHA-pinned workflows, lockfile-backed bundle build, separated Direct APK & Play AAB, `configure_ios.py`, exact APK signer equality (`F-02`, `F-03`, `F-11`–`F-14`) |
| `fix/platform-evolution-foundation` | `06af9bf` | `phase00_1_security_hardening_test.dart`, secure-storage mocks in 8 existing tests, updated security/privacy/store/architecture docs |
| `fix/platform-evolution-foundation` | `4060410` | Resolved missing test import, `createdAt` parameter, unused import, and shellcheck `SC2129` |
| `fix/platform-evolution-foundation` | `a587bee` | Enabled expanded reporter & timeout diagnostics |
| `fix/platform-evolution-foundation` | `36263de` | Deferred `IncidentWorkflowScreen._initSession()`, wrapped `SwitchListTile` in `Material` in `basirah_settings_screen.dart`, fixed lifecycle transitions in F-01 test, added `# zizmor: ignore[self-repository]` in `studio.yml` |
| `fix/platform-evolution-foundation` | `d1a8378` | Fixed `Stream.timeout` deadlock under `FakeAsync` in `GeminiApiClient._sendHardenedRequest()` |
| `fix/platform-evolution-foundation` | `c556523` | Ensured prompt chip clears disclosure bar on 320×568 @ 1.4x in `basirah_ai_test.dart`; removed temp per-file diagnostic CI step |
| `fix/platform-evolution-foundation` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | Scaffolded `android,ios` templates before `flutter_launcher_icons` in both build jobs (100% green CI verification commit) |

---

## 3. Complete F-01 through F-15 Remediation Matrix

| ID | Severity | Original Evidence | Root Cause | Status | Modified Files | Automated Test / CI Evidence | Remaining Limitations | Target Phase |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **F-01** | **High** | `app_shell.dart:159-171,694-710`; `configure_android.py` | Relock overlay lived inside `AppShell` *behind* pushed `Navigator` routes; no `FLAG_SECURE` or iOS blur veil | **Remediated** | `app.dart`, `app_security_gate.dart`, `screen_security_service.dart`, `cyber_guardian_screen.dart`, `configure_android.py`, `configure_ios.py`, `cyber_sos_screen.dart`, `incident_workflow_screen.dart`, `basirah_settings_screen.dart`, `basirah_analyzer_screen.dart`, `app_shell.dart` | `phase00_1_security_hardening_test.dart` (`F-01` group) passes; `privacyBlurTag` verified in iOS CI | Physical-device recent-apps preview, Android `FLAG_SECURE`, and iOS blur veil checks pending; **iOS does not universally block screenshots** | Phase 05 (device check) |
| **F-02** | **High** | `.github/workflows/mobile.yml` | Unpinned `@v2`/`@v4`/`@v5` action tags and unpinned `npm install js-yaml` in signing workflow | **Remediated** | `.github/workflows/mobile.yml`, `studio.yml`, `insert-checklist.yml`, `maintain-gh-pages.yml` | `🚦 CI` run `53180527926` `⚙️ Workflow review` (`actionlint` + `zizmor`): **0 findings** across all 8 workflows | Routine Dependabot/SHA bump maintenance | Ongoing |
| **F-03** | **High** | `.github/workflows/mobile.yml`; `configure_android.py` | Play AAB built without `CYBERELLE_PLAY_BUILD=true`, still shipping `REQUEST_INSTALL_PACKAGES` | **Remediated** | `.github/workflows/mobile.yml`, `configure_android.py`, `update_controller.dart`, `settings_screen.dart` | `phase00_1_security_hardening_test.dart` (`F-03`); CI run `53180522916` `AAB_PROTOBUF_MANIFEST_OK` + `aapt2` checks | Play Console upload/pre-launch report verification pending | Phase 06 |
| **F-04** | **High** | `basirah_storage.dart`; `basirah_analysis_repository.dart`; `*_secret_store.dart` | Plaintext BASIRAH chats & opt-in analysis history in `SharedPreferences`; no iOS Keychain fresh-install wipe sentinel | **Remediated** | `pubspec.yaml`, `local_encrypted_store.dart`, `keychain_install_guard.dart`, `basirah_storage.dart`, `basirah_analysis_repository.dart`, `basirah_controller.dart`, `basirah_settings_screen.dart`, `main.dart`, `*_secret_store.dart` | `phase00_1_security_hardening_test.dart` (`F-04` group: 5 tests covering AES-256-GCM tamper/AAD rejection, migration, interrupted recovery, keystore failure preservation, iOS install sentinel) | Physical iOS uninstall/reinstall & Android backup-restore testing pending; rooted/jailbroken extraction remains residual | Phase 05 (device check) |
| **F-05** | **Medium** | `main.dart`; `progress_repository.dart`; `settings_screen.dart`; `cyber_guardian_screen.dart` | Disabling Cyber Guardian required no authentication; eager unlock-independent secret decryption | **Partially Remediated** | `settings_screen.dart`, `app_security_gate.dart`, `cyber_guardian_screen.dart` | `phase00_1_security_hardening_test.dart` (`F-05` group: failed/cancelled auth keeps lock enabled; unavailable biometrics require explicit recovery confirmation) | Biometric gate is not yet cryptographically bound to hardware-backed Keystore `setUserAuthenticationRequired` (deferred to avoid breaking biometric-less devices & recovery) | Phase 02 / 05 |
| **F-06** | **Medium** | `basirah_controller.dart`; `basirah_analysis_prompt.dart`; `basirah_privacy_guard.dart` | BASIRAH Chat bypassed `BasirahPrivacyGuard`; XML delimiter breakout, Arabic-Indic digits (`٠-٩`), and URL `userInfo`/fragment leaks | **Remediated** | `basirah_privacy_guard.dart`, `basirah_analysis_prompt.dart`, `basirah_chat_screen.dart`, `basirah_controller.dart`, `message_analysis_service.dart`, `app_strings.dart` | `phase00_1_security_hardening_test.dart` (`F-06 & F-10` group: Arabic-Indic OTP/cards, JWT, URL `userInfo`/fragment, XML delimiter breakout, informed redaction consent dialog) | Regex-based redaction cannot guarantee 100% detection of arbitrary natural-language secrets | Ongoing |
| **F-07** | **Medium** | `basirah_privacy_guard.dart`; `basirah_intelligence_controller.dart` | `stripJpegExif` skipped PNGs; `image_picker` temporary cache copies were not deleted | **Remediated** | `basirah_privacy_guard.dart`, `basirah_intelligence_controller.dart` | `phase00_1_security_hardening_test.dart` (`F-07`: PNG `eXIf`/`tEXt` + JPEG `APP1` stripped, fake/9000px images rejected, gallery path cleanup guard) | Pure-Dart structural stripping (no full pixel re-encoding); test on real device gallery/cache paths pending | Phase 05 (device check) |
| **F-08** | **Medium** | `threat_content_validator.dart`; `threat_source_registry.dart`; `update_manifest.dart` | Threat manifest `contentSha256` skipped when empty; no Ed25519 signing or SPKI pinning | **Deferred** | — | — | Out of Phase 00.1 scope; requires key-management & signing infrastructure decision | Phase 04 / 05 |
| **F-09** | **Medium** | `gemini_api_client.dart` | Default `http.Client()` followed redirects with `x-goog-api-key` and had no response byte cap | **Remediated** | `gemini_api_client.dart` | `phase00_1_security_hardening_test.dart` (`F-09`: untrusted host/HTTP rejected, `302` redirect blocked, `>2 MB` response aborted) + all existing BASIRAH tests passing | Dynamic MITM proxy test pending | Phase 05 |
| **F-10** | **Medium** | `basirah_chat_screen.dart`; `nexaryx_markdown.dart` | Untrusted LLM Markdown links opened externally without confirmation dialog | **Remediated** | `nexaryx_markdown.dart`, `basirah_chat_screen.dart`, `app_strings.dart` | Existing BASIRAH Markdown tests + `onExternalLinkTap` domain confirmation modal | Physical-device intent launching check pending | Phase 05 |
| **F-11** | **Medium** | `studio.yml`; `ci.yml`; `collect_threat_drafts.py` | `studio.yml` granted `packages: write` on PRs; `ci.yml` secret scan & `collect_threat_drafts.py` redirect/`ElementTree` | **Partially Remediated** | `.github/workflows/studio.yml` (split `publish` job so PR `image` job has only `contents: read` + `# zizmor: ignore[self-repository]`) | `NEXARYX Studio` run `53177077350` (`check` & `image` passed, `publish` & `deploy` skipped); `zizmor` clean | `ci.yml` `--only-verified`, Dart `osv-scanner`, and `collect_threat_drafts.py` `defusedxml`/pre-redirect validation deferred | Phase 05 |
| **F-12** | **Low** | `.github/workflows/mobile.yml`; `*_secret_store.dart` | iOS build lacked `--obfuscate`, `LSApplicationQueriesSchemes`; Keychain used `first_unlock_this_device` | **Partially Remediated** | `.github/workflows/mobile.yml`, `configure_ios.py`, `basirah_secret_store.dart`, `protection_secret_store.dart` | iOS CI run `53180522916` built obfuscated `Runner.app` with `LSApplicationQueriesSchemes: ["https","mailto","tel","sms"]`; Keychain hardened to `unlocked_this_device` | `PrivacyInfo.xcprivacy` manifest still pending App Store submission prep | Phase 05 / 06 |
| **F-13** | **Low** | `configure_android.py` | `verifyDownloadedApkIdentity` used `intersect` over `signingCertificateHistory` | **Remediated** | `configure_android.py` | Exact active `apkContentsSigners` equality enforced in generated `MainActivity.kt` | Verified statically in script; physical-device self-update test pending | Phase 05 (device check) |
| **F-14** | **Low** | `insert-checklist.yml`, `maintain-gh-pages.yml`, `mobile.yml` | Top-level `contents: write` and missing `timeout-minutes` | **Remediated** | `.github/workflows/insert-checklist.yml`, `.github/workflows/maintain-gh-pages.yml`, `.github/workflows/mobile.yml` | `🚦 CI` run `53180527926` `⚙️ Workflow review` (`actionlint` + `zizmor`): **0 findings** | None | Closed |
| **F-15** | **Info** | `update_service.dart`, `threat_content_service.dart`, docs | Stream cancel hygiene & doc-vs-code drift | **Partially Remediated** | 9 documentation files updated to remove inaccurate guarantees (`MASVS_ASSESSMENT.md`, `THREAT_MODEL.md`, `DATA_INVENTORY.md`, `PRIVACY_POLICY_*.md`, `DEPENDENCY_AUDIT.md`, `STORE_READINESS_CHECKLIST.md`, `ARCHITECTURE.md`, `sbom.cdx.json`) | Verified against current source and CI | `update_service.dart` / `threat_content_service.dart` stream cancel polish & ProGuard log stripping check remain | Phase 05 |

---

## 4. Security Architecture Changes

1. **Centralized `mobile/lib/core/security/` module:**
   - `local_encrypted_store.dart`: `LocalVaultKeyStore` abstraction (`FlutterLocalVaultKeyStore` backed by Android Keystore / `encryptedSharedPreferences: true` & iOS Keychain `unlocked_this_device`; `InMemoryLocalVaultKeyStore` strictly for tests) + `LocalEncryptedStore` (AES-256-GCM).
   - `keychain_install_guard.dart`: `KeychainInstallGuard` with sentinel key `nx_install_sentinel_v1` cleaning only explicit app-owned keys on fresh iOS installs.
   - `screen_security_service.dart`: Reference-counted `ScreenSecurityController`, `ScreenSecurityScope`, `ScreenSecurityProvider`, and `MethodChannelScreenSecurityBridge` (`com.nexaryx.security/screen_security`).
2. **Global Navigation Protection:** `AppSecurityGate` wrapped inside `MaterialApp.builder` in `mobile/lib/app.dart` above the root `Navigator`.
3. **Eliminated Silent Production Secret Fallbacks & Duplicate Clients:**
   - `AppShell` now explicitly injects `FlutterBasirahSecretStore()` and `FlutterProtectionSecretStore()` rather than falling back to in-memory stores.
   - `BasirahIntelligenceController` now reuses `basirahController.apiClient` instead of spawning a second `GeminiApiClient` instance, and disposes cleanly without closing the shared client.
   - `biometricGateway` is threaded through `SplashScreen` → `OnboardingScreen` → `CyberGuardianScreen` → `AppShell`.

---

## 5. Biometric Protection Implementation (`F-01`, `F-05`)

- **Top-Level Gate (`AppSecurityGate`):** Placed in `MaterialApp.builder`, protecting root tabs, pushed routes (`IncidentWorkflowScreen`, `BasirahSettingsScreen`, `BasirahAnalyzerScreen`, `CyberSosScreen`), dialogs, and modal bottom sheets.
- **Immediate Privacy Veil & Accessibility Isolation:**
  - On `inactive`/`hidden`/`paused` (when biometric lock is enabled and no OS biometric prompt is active), an opaque `_PrivacyVeil` immediately covers the entire screen.
  - Underlying routes are wrapped in `ExcludeSemantics` + `AbsorbPointer` + `Visibility(visible: !obscured, maintainState: true, maintainAnimation: true, maintainSize: true)` so hidden content cannot be viewed, tapped, or read by screen readers.
  - `onPromptStateChanged` prevents the OS biometric sheet's `inactive` event from triggering a relock loop.
- **Platform Screenshot / Recent-Apps Protection:**
  - **Android:** Reference-counted `FLAG_SECURE` window flag controlled via `ScreenSecurityController` (active whenever biometric lock is enabled or sensitive screens such as Cyber SOS / Incident Workflow / BASIRAH Settings / Analyzer are mounted).
  - **iOS:** Native `UIVisualEffectView` blur overlay (`privacyBlurTag = 991042`) added in `AppDelegate.swift` via `configure_ios.py` (`applicationWillResignActive` / `applicationDidBecomeActive`). **Important limitation:** Universal OS-level screenshot prevention is **not supported on iOS** by UIKit; this limitation is documented explicitly in code and privacy/MASVS docs.
- **Biometric Disable Authorization (`F-05`):**
  - Disabling an enabled Cyber Guardian lock in `SettingsScreen` requires passing `biometricGateway.authenticateBiometricOnly(...)`. Cancelling or failing leaves `biometricLockEnabled == true`.
  - If biometrics become unavailable or un-enrolled on the device, an explicit confirmation recovery dialog prevents permanent user lockout while warning before disabling protection.
- **Deferred `IncidentWorkflowScreen` Init:** Fixed a real build-phase mutation bug caught by the new F-01 widget test by deferring `_initSession()` into `WidgetsBinding.instance.addPostFrameCallback`.

---

## 6. Sensitive Data Migration & Encryption Strategy (`F-04`)

- **Encryption Envelope (`LocalEncryptedStore`):**
  - Cipher: **AES-256-GCM** (`package:cryptography: ^2.7.0`).
  - DEK: 256-bit random key stored exclusively in `FlutterSecureStorage` under `nx_basirah_local_dek_v1`.
  - Nonce: Fresh 96-bit CSPRNG nonce (`Random.secure()`) per write.
  - Integrity: 128-bit GCM authentication tag (`mac`) + domain-separated AAD `cyberelle:v2:<recordKey>` (prevents ciphertext swapping between `nx_basirah_conversations_enc_v2` and `nx_basirah_p4_history_enc_v2`).
  - Fail-closed: Tampering, wrong AAD, or missing/corrupt DEK throws `LocalVaultException` and **never falls back to plaintext `SharedPreferences`**.
- **5-Step Idempotent Legacy Migration:**
  1. Read & validate legacy plaintext keys (`nx_basirah_conversations_v1`, `nx_basirah_active_conv_v1`, `nx_basirah_p4_history_v1`).
  2. If a valid v2 encrypted record already exists (interrupted previous migration), remove legacy plaintext keys immediately.
  3. Encrypt and write the v2 envelope.
  4. Immediately read back, decrypt, and verify exact record IDs and counts match.
  5. Remove legacy plaintext keys **only** after Step 4 succeeds. If keystore access fails, keep legacy plaintext intact and flag `encryptionUnavailable = true` rather than silently discarding user history.
- **Retention Controls:** Added `saveConversationsEnabled` (`nx_basirah_save_convs_v1`) toggle in `BasirahSettingsScreen` (disabling erases stored chats immediately); opt-in analysis history (`nx_basirah_p4_history_optin_v1`) remains default **`false`**.
- **iOS Keychain Fresh-Install Cleanup (`KeychainInstallGuard`):** Uses `nx_install_sentinel_v1`. On fresh iOS installs (no sentinel **and** no existing `nx_`/`p5_` `SharedPreferences` keys), deletes **only** the 5 explicit app-owned Keychain keys (`nx_basirah_gemini_api_key_v1`, `nx_basirah_local_dek_v1`, `nx_p3_trusted_contact_v1`, `nx_p3_incident_sessions_v1`, `nx_install_sentinel_v1`). Upgrades/restores are preserved; `deleteAll()` is never called.

---

## 7. AI Privacy & Network Hardening (`F-06`, `F-07`, `F-09`, `F-10`)

- **BASIRAH Chat Privacy (`F-06`):**
  - `BasirahPrivacyGuard.normalizeArabicDigits` normalizes Arabic-Indic (`٠-٩`) and Extended Arabic-Indic (`۰-۹`) digits before regex scanning.
  - Detects and redacts API keys (`AIza…`, `sk-…`, `ghp_…`, `AKIA…`), JWTs (`eyJ…`), bearer tokens, labeled passwords/PINs/OTPs, payment cards, URL `userInfo` (`user:pass@`), sensitive query params, and sensitive URL fragments (`#access_token=`).
  - `BasirahChatScreen` displays an **explicit informed redaction consent dialog** showing the sanitized preview before sending any message containing detected sensitive data, plus a persistent transmission disclosure bar beneath the transcript.
  - `BasirahAnalysisPrompt.wrapUntrustedSubmission` neutralizes embedded `</UNTRUSTED_USER_SUBMISSION>` delimiters (`[REMOVED_DELIMITER]`).
- **Screenshot Privacy (`F-07`):**
  - Magic-byte format validation (PNG & JPEG only), `<= 2 MB` size limit, `1..4096 px` dimension cap.
  - Pure-Dart `stripPngMetadata` preserves only critical/color-safe chunks (`IHDR`, `PLTE`, `IDAT`, `IEND`, `tRNS`, `gAMA`, `sRGB`, `cHRM`), dropping `eXIf`, `tEXt`, `iTXt`, `zTXt`, `tIME`, `pHYs`, `iCCP`, and unknown ancillary chunks.
  - `stripJpegExif` removes `APP1`–`APP15` and `COM` segments.
  - `DeviceScreenshotPicker.isAppOwnedTempPath` cleans up temporary cache copies while explicitly refusing to touch `/dcim/`, `/pictures/`, `/photos/`, `/download/`, or `/downloads/`.
- **Gemini Network Hardening (`F-09`):**
  - `GeminiApiClient.isTrustedGeminiUri` enforces `https://`, exact host `generativelanguage.googleapis.com`, empty `userInfo`, and default port.
  - Sets `followRedirects = false` / `maxRedirects = 0` and rejects all `3xx` responses so `x-goog-api-key` can never be forwarded to another host.
  - Streams response bytes with a strict **2 MB cap** (`maxResponseBytes`) and cooperative cancellation (`AnalysisCancelToken`).
  - Fixed a `Stream.timeout` deadlock observed under `testWidgets` `FakeAsync` by switching to `streamed.stream.listen(...)` + `completer.future.timeout(timeout)` (`d1a8378`).
- **External Link Confirmation (`F-10`):** `NexaryxMarkdown` routes AI chat link taps through `BasirahChatScreen._confirmExternalLink`, verifying safe URL scheme and showing a host confirmation dialog before invoking `LinkLauncher`.

---

## 8. CI/CD Supply Chain Changes (`F-02`, `F-11`, `F-14`)

All third-party GitHub Actions across the modified workflows are pinned to verified full 40-character commit SHAs:

| Action | Pinned SHA | Upstream Version | Workflows |
| --- | --- | --- | --- |
| `actions/checkout` | `3d3c42e5aac5ba805825da76410c181273ba90b1` | `v7.0.1` | `mobile.yml`, `studio.yml`, `insert-checklist.yml`, `maintain-gh-pages.yml` |
| `actions/setup-python` | `6d4fd22b20465ccc0f7354476588e8df7c9ca0e0` | `v7.1.0` | `insert-checklist.yml` |
| `actions/setup-java` | `cf277c60eb25467037889841efdb72551f06f6c3` | `v4.9.1` | `mobile.yml` |
| `subosito/flutter-action` | `65e5822761c45b7f5db6a348c78e39e77e3ff2dc` | `v2.24.0` (Flutter pinned to `3.50.4`) | `mobile.yml` |
| `actions/upload-artifact` | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` | `v7.0.2` | `mobile.yml`, `studio.yml` |
| `actions/download-artifact` | `634f93cb2916e3fdff6788551b99b062d0335ce0` | `v5.0.0` | `mobile.yml`, `studio.yml` |
| `aquasecurity/trivy-action` | `ed142fd0673e97e23eac54620cfb913e5ce36c25` | pinned digest | `studio.yml` |

Additional supply-chain & least-privilege hardening:
- Replaced unpinned `npm install js-yaml` in `mobile.yml` with lockfile-backed `./.github/actions/setup-web`.
- Separated zero-secrets `validate` job from `build_android`, `build_ios`, and `release` (gated to `master` or `mobile-v*` tags only).
- Split `publish` out of `studio.yml` `image` job so PR image scans run with `contents: read` only (no `packages: write`), and added `# zizmor: ignore[self-repository]` to match `ci.yml` and `mobile.yml`.
- Moved `contents: write` from top-level to job-level and added `timeout-minutes` in `insert-checklist.yml` and `maintain-gh-pages.yml`.
- **`🚦 CI` run `53180527926` `⚙️ Workflow review` (`actionlint` + `zizmor`): PASSED (0 errors, 0 findings across all 8 workflows).**

---

## 9. Direct APK vs. Google Play AAB Manifest Evidence

Verified from `NEXARYX Mobile` run `53180522916`, job `164683701547` (commit `60c2fffa2919bc2d5bc4ebe6abec83039b169625`):

| Policy Check | Direct APK (`NEXARYX-Security-arm64-v8a.apk`) | Google Play AAB (`NEXARYX-Security-release.aab`) |
| --- | --- | --- |
| Build Flags | `CYBERELLE_PLAY_BUILD=false`, `DISTRIBUTION_CHANNEL=direct` | `CYBERELLE_PLAY_BUILD=true`, `DISTRIBUTION_CHANNEL=play` |
| `package` | `com.nexaryx.nexaryx_security` | `com.nexaryx.nexaryx_security` |
| `INTERNET` | Present | Present |
| `ACCESS_NETWORK_STATE` | Present | Present |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Present | Present |
| `REQUEST_INSTALL_PACKAGES` | **Present** (required for authorized self-update) | **ABSENT** (verified in merged XML & binary protobuf `base/manifest/AndroidManifest.xml`: `AAB_PROTOBUF_MANIFEST_OK`) |
| APK-update `FileProvider` | Present (`cache/updates/`) | **ABSENT** (verified in merged XML; `file_paths.xml` deleted) |
| Self-update UI & native installer | Enabled | Disabled (`IS_PLAY_BUILD = true` + `UpdateController.isPlayDistribution = true`) |
| Signing Certificate SHA-256 | `7c9f93b07bb4b1959ac1d2cfe19ecf23e843c0209a4aa9ea710e92536976efda` (`apksigner` V2) | `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA` (`keytool`) |

---

## 10. Files Created and Modified (`936b7fb..60c2fff`)

**Created (7 files, plus this report):**
- `mobile/lib/core/security/keychain_install_guard.dart`
- `mobile/lib/core/security/local_encrypted_store.dart`
- `mobile/lib/core/security/screen_security_service.dart`
- `mobile/lib/features/biometric/app_security_gate.dart`
- `mobile/scripts/configure_ios.py`
- `mobile/test/phase00_1_security_hardening_test.dart`
- `docs/platform-evolution/PHASE_00_AUDIT_REPORT.md` *(Phase 00 commit `f619fd1`)*

**Modified (48 files):**
- **Workflows (4):** `.github/workflows/insert-checklist.yml`, `maintain-gh-pages.yml`, `mobile.yml`, `studio.yml`
- **Build & Deps (2):** `mobile/pubspec.yaml`, `mobile/scripts/configure_android.py`
- **Mobile App (25):** `app.dart`, `main.dart`, `app_strings.dart`, `nexaryx_markdown.dart`, `update_controller.dart`, `basirah_analysis_prompt.dart`, `basirah_analysis_repository.dart`, `basirah_analyzer_screen.dart`, `basirah_chat_screen.dart`, `basirah_controller.dart`, `basirah_intelligence_controller.dart`, `basirah_privacy_guard.dart`, `basirah_secret_store.dart`, `basirah_settings_screen.dart`, `basirah_storage.dart`, `gemini_api_client.dart`, `message_analysis_service.dart`, `cyber_guardian_screen.dart`, `onboarding_screen.dart`, `cyber_sos_screen.dart`, `incident_workflow_screen.dart`, `protection_secret_store.dart`, `settings_screen.dart`, `app_shell.dart`, `splash_screen.dart`
- **Tests (8):** `audit_e2e_test.dart`, `basirah_ai_test.dart`, `cyber_guardian_test.dart`, `phase01_unification_test.dart`, `phase04_basirah_intelligence_test.dart`, `phase6_production_hardening_test.dart`, `smoke_test.dart`, `stories_test.dart`
- **Docs (9):** `docs/ARCHITECTURE.md`, `docs/privacy/DATA_INVENTORY.md`, `docs/privacy/PRIVACY_POLICY_AR.md`, `docs/privacy/PRIVACY_POLICY_EN.md`, `docs/security/DEPENDENCY_AUDIT.md`, `docs/security/MASVS_ASSESSMENT.md`, `docs/security/THREAT_MODEL.md`, `docs/security/sbom.cdx.json`, `docs/store/STORE_READINESS_CHECKLIST.md`

---

## 11. Automated Test Results & Coverage Comparison

| Metric | Phase 00 Baseline (`936b7fb`) | Phase 00.1 Verified (`60c2fff`) | Delta |
| --- | --- | --- | --- |
| `flutter analyze --no-fatal-infos` | `0` errors, `0` warnings | **`0` errors, `0` warnings** (`119` SDK deprecation infos) | Unchanged (clean) |
| Automated Tests Passed | `120` | **`134 / 134`** | **`+14` new security/privacy tests** |
| LCOV Covered Lines | `11,427 / 15,156` (`75.4%`) | **`12,104 / 15,890` (`76.2%`)** | **`+677` lines (`+0.8 pp`)** |
| `actionlint` + `zizmor` | Unpinned tags / findings | **0 errors / 0 findings across all 8 workflows** | Clean |

New regression coverage in [phase00_1_security_hardening_test.dart](file:///e:/personal-security-checklist-omair/mobile/test/phase00_1_security_hardening_test.dart) exercises: global relock over pushed `IncidentWorkflowScreen` & `BasirahSettingsScreen`, privacy veil, `FLAG_SECURE` ref-counting, biometric disable authorization & recovery confirmation, Play mode `UpdateController` block, AES-256-GCM encryption/tamper/AAD rejection, 5-step verified migration + interrupted recovery + keystore-failure preservation, opt-in analysis history encryption, `KeychainInstallGuard` fresh vs. upgrade behavior, Arabic-Indic digit/JWT/URL/delimiter defenses, informed chat redaction consent dialog, PNG/JPEG metadata stripping & safe temp cleanup, `GeminiApiClient` host/redirect/2 MB cap hardening, and shared-client disposal.

---

## 12. Android & iOS Build Evidence

| Workflow | Run ID | Job | Job ID | Commit SHA | Result |
| --- | --- | --- | --- | --- | --- |
| [NEXARYX Mobile](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180522916) | `53180522916` | `Analyze & Test (Zero Secrets)` | `164682973207` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SUCCESS** |
| [NEXARYX Mobile](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180522916) | `53180522916` | `Build Direct APK & Play Store AAB (Verified Manifests)` | `164683701547` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SUCCESS** |
| [NEXARYX Mobile](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180522916) | `53180522916` | `Build iOS (unsigned verification)` | `164683701577` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SUCCESS** |
| [NEXARYX Mobile](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180522916) | `53180522916` | `Publish Signed GitHub Release` | `164686497397` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SKIPPED** |
| [🚦 CI](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180527926) | `53180527926` | `⚙️ Workflow review` (`actionlint` + `zizmor`) | `164683042488` | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SUCCESS** |
| [🚦 CI](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53180527926) | `53180527926` | `🛡️ Lint`, `🦴 Typecheck`, `☑️ Checklist data` | — | `60c2fffa2919bc2d5bc4ebe6abec83039b169625` | **SUCCESS** |
| [NEXARYX Studio](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53177077350) | `53177077350` | `check`, `image` (`publish`/`deploy` skipped) | — | `36263de2c4abff81864bc4519d67c4a34176c7de` | **SUCCESS** |

> *Note:* In `🚦 CI` run `53180527926`, `🎨 Format` and `🏗️ Build` failed due to pre-existing unrelated `web/` issues (`checklist-table.tsx` formatting and `24 pages prerendered / 23 in sitemap`) untouched during Phase 00.1.

**Verified iOS `Info.plist` & Privacy Veil (Run `53180522916`, Job `164683701577`):**
- `CFBundleIdentifier`: `com.nexaryx.nexaryxSecurity`
- `CFBundleDisplayName`: `CYBERELLE`
- `CFBundleShortVersionString`: `1.0.60` / `CFBundleVersion`: `160` *(CI validation build number; no public release published)*
- `LSApplicationQueriesSchemes`: `["https","mailto","tel","sms"]`
- `ITSAppUsesNonExemptEncryption`: `false`
- `NSFaceIDUsageDescription` & `NSPhotoLibraryUsageDescription`: verified non-empty
- `AppDelegate.swift`: `privacyBlurTag` (`UIVisualEffectView`) verified present

---

## 13. Artifact Sizes & Signing Verification

All artifacts below are **non-public GitHub Actions artifacts** on run `53180522916` (30-day retention). No public release was published (`mobile-v1.0.53` remains Latest).

| Artifact / Output | Built Size / Exact Bytes | Artifact ID | Uploaded Artifact SHA-256 |
| --- | --- | --- | --- |
| `NEXARYX-Security-universal.apk` | `61.5 MB` (inside `NEXARYX-Security-APK`) | `18418960315` | `4f2042091807e3c961512a5b10463273ac1de0549ed89cb69da2d406f33d8253` (zip: `46,007,289` bytes) |
| `NEXARYX-Security-arm64-v8a.apk` | `25.2 MB` (`armeabi-v7a`: `22.9 MB`, `x86_64`: `26.5 MB`) | `18418960315` | *(included with `SHA256SUMS.txt` inside zip above)* |
| `NEXARYX-Security-release.aab` | `60.9 MB` (zip: `60,609,948` bytes) | `18419195039` | `0eedea292c4e0aa2644419c91691234fd1ae5c1530aac9ddbabf2a2ecb768eae` |
| `CYBERELLE-iOS-unsigned.zip` (`Runner.app`: `28.4 MB`) | `14,684,741` bytes (zip payload) / `14,615,593` bytes (GH artifact) | `18418473708` | File SHA-256: `260bc58df90dd9734f7d7bbe75fcbe904ea5a12490c00f50ec7505a0c9e9ac30` / Artifact: `4cddc4c51c99d44bc27cd9d8cb1cd9df5bae40cdc61ddfa819c3e8c25350e3b5` |
| `NEXARYX-Security-Debug-Symbols` | `7,179,082` bytes | `18417939991` | `592c16507bd32b051abafd55123dce852a4148e48cb7f5221c1cace0c6bebd04` |
| `NEXARYX-Security-Coverage` | `37,910` bytes | `18418601141` | `5c0ffaf987ffba7f98ebc901d468d16621afc733589c69d23a2e33ddbe82f198` |

**Signing Keystore Verification (Unchanged Identity):**
- Owner / Issuer: `CN=NEXARYX Security, OU=Mobile, O=NEXARYX, L=Riyadh, C=SA`
- Serial: `4c507dd027317453` · 4096-bit RSA · `SHA384withRSA` · Valid `2026-12-31` → `2054-05-18`
- SHA-256 Fingerprint (identical on Direct APK & Play AAB): `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`

---

## 14. Documentation Corrections

The following 9 docs were updated to align accurately with implemented behavior (no formal OWASP certification claimed; static/CI vs. physical-device validation clearly distinguished):
- [MASVS_ASSESSMENT.md](file:///e:/personal-security-checklist-omair/docs/security/MASVS_ASSESSMENT.md)
- [THREAT_MODEL.md](file:///e:/personal-security-checklist-omair/docs/security/THREAT_MODEL.md)
- [DATA_INVENTORY.md](file:///e:/personal-security-checklist-omair/docs/privacy/DATA_INVENTORY.md)
- [PRIVACY_POLICY_AR.md](file:///e:/personal-security-checklist-omair/docs/privacy/PRIVACY_POLICY_AR.md) & [PRIVACY_POLICY_EN.md](file:///e:/personal-security-checklist-omair/docs/privacy/PRIVACY_POLICY_EN.md)
- [DEPENDENCY_AUDIT.md](file:///e:/personal-security-checklist-omair/docs/security/DEPENDENCY_AUDIT.md) & [sbom.cdx.json](file:///e:/personal-security-checklist-omair/docs/security/sbom.cdx.json)
- [STORE_READINESS_CHECKLIST.md](file:///e:/personal-security-checklist-omair/docs/store/STORE_READINESS_CHECKLIST.md)
- [ARCHITECTURE.md](file:///e:/personal-security-checklist-omair/docs/ARCHITECTURE.md)

---

## 15. Remaining Risks & Pending Manual Physical-Device Checks

The following items **cannot** be completed on headless CI runners and remain **explicitly pending**:

1. **Android physical-device verification:** `FLAG_SECURE` blocking screenshots/recents preview on Cyber SOS, BASIRAH Settings, Analyzer, and locked state; biometric sensor prompt & cancellation/lockout; `Keystore`/`EncryptedSharedPreferences` upgrade from `mobile-v1.0.53` verifying legacy plaintext chat migration on a real device; Direct APK self-update signature check (`apkContentsSigners` equality); Play AAB install test confirming zero update UI; TalkBack & `2.0×` text scaling.
2. **iOS physical-device verification & signing:** Apple Developer Program signing certificate & provisioning profile; Face ID / Touch ID sensor flow; `AppDelegate.swift` `UIVisualEffectView` task-switcher blur veil; `KeychainInstallGuard` fresh uninstall/reinstall wipe vs. upgrade preservation; `PrivacyInfo.xcprivacy` declaration before App Store submission; VoiceOver & SafeArea checks.
3. **Deferred findings tracked to later phases:** `F-08` (Ed25519 manifest signing / fail-closed `contentSha256` / SPKI pinning → Phase 04/05), `F-11` remainder (`ci.yml` secret scan scope, Dart `osv-scanner`, `collect_threat_drafts.py` `defusedxml` → Phase 05), `F-12` remainder (`PrivacyInfo.xcprivacy` → Phase 05/06), `F-15` remainder (stream cancel hygiene in `update_service.dart` / `threat_content_service.dart` → Phase 05), and pre-existing unrelated `web/` `Format` / sitemap `Build` failures in `ci.yml`.
4. **Hardware-bound biometric key (`F-05`):** Current biometric lock is an app-level UI gate (`AppSecurityGate`) with biometric-gated disable authorization, not a hardware-enforced Keystore crypto key prompt.

---

## 16. Confirmation of Preserved Features & Approved Branding

Automated tests (`phase01_unification_test.dart`, `cyberelle_branding_test.dart`, `cyberelle_visual_assets_test.dart`, `widget_test.dart`, `stories_test.dart`, `phase02_gamification_test.dart`, `phase03_protection_test.dart`, `phase04_basirah_intelligence_test.dart`, `threat_intel_test.dart`, `smoke_test.dart`, `audit_e2e_test.dart`) confirm intact preservation of:
- CYBERELLE name, official logo, application icon, and signature 5-stop brand gradient.
- Approved original mascot and all visual assets.
- All four original themes **verbatim**: `instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`.
- All 12 sections, 258 lessons, 9 stories, 5 guides, XP/achievements, BASIRAH AI, Protection Center, Cyber SOS, Threat Radar, Arabic RTL & English LTR, and existing navigation.
- Zero Phase 01+ features (`ThemeController`, 20-theme registry, Firebase Auth, personalized onboarding, publishing portal) were implemented.

---

## 17. Phase 01 Readiness Assessment & Completion Gate

### Completion Gate: **`READY WITH CONDITIONS`**

**Rationale:**
- All **four High-severity findings (`F-01`–`F-04`)** and prioritized Medium/Low findings (`F-05` partial, `F-06`, `F-07`, `F-09`, `F-10`, `F-11` partial, `F-12` partial, `F-13`, `F-14`) are implemented with passing automated regression tests and 100% green CI verification across `validate`, signed Android Direct APK + Play AAB (verified manifests), unsigned iOS build, `NEXARYX Studio`, and `actionlint`/`zizmor`.
- **Conditions remaining before production release (not blocking Phase 01 Theme Studio development):**
  1. Manual physical-device Android & iOS verification (Section 15.1–15.2) before shipping a public update.
  2. Deferred findings `F-08`, `F-11` remainder, `F-12` (`PrivacyInfo.xcprivacy`), and `F-15` remainder tracked to Phases 04–06.
  3. Project-owner approval to merge `fix/platform-evolution-foundation` into `master` and authorize Phase 01 (Premium Theme Studio).

**Stopping here per instructions — awaiting project-owner review and explicit approval.**
