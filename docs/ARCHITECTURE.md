# CYBERELLE — Architecture & Engineering Guide (Phase 00.1 Updated)

## 1. High-Level Architecture

CYBERELLE is a bilingual (`AR RTL` / `EN LTR`), offline-first Flutter application built around feature modules, `ChangeNotifier` controllers, a top-level `AppSecurityGate` privacy/authentication veil, and strict separation between non-sensitive preferences (`SharedPreferences`), OS-backed secrets (`flutter_secure_storage`), and **AES-256-GCM encrypted local histories** (`LocalEncryptedStore`).

```mermaid
flowchart TD
    UI["Flutter UI Layer (5 Unified Tabs + Modal Workflows)"]
    Gate["AppSecurityGate + ScreenSecurityController (FLAG_SECURE / Privacy Veil)"]
    Shell["AppShell (Home | Learning | BASIRAH AI | Protection | Profile)"]
    Ctrl["ChangeNotifier Controllers"]
    AppC["AppController (Bundle, Progress, Theme, Locale)"]
    GamC["GamificationController (XP Ledger, Levels, Badges)"]
    ProtC["ProtectionController (Checklist, Score, Cyber SOS)"]
    BasC["BasirahController + BasirahIntelligenceController (Shared GeminiApiClient)"]
    RadC["ThreatRadarController (Alerts, Scam Watch, Platform Safety)"]
    UpdC["UpdateController (Direct APK + Content OTA | Play Mode Disables APK)"]

    Local["SharedPreferences (Non-Sensitive State & Caches)"]
    Enc["LocalEncryptedStore (AES-256-GCM + OS-Backed DEK)"]
    Secure["flutter_secure_storage (API Key, DEK, Trusted Contact, Incident Notes)"]
    Assets["Bundled Offline Assets (258 Lessons, 9 Stories, 8 Alerts, 52 WebP, 7 Fonts)"]
    Gemini["Google Gemini API (HTTPS, No Redirects, 2 MB Cap, x-goog-api-key)"]
    GH["GitHub HTTPS Manifests & Signed Releases"]

    UI --> Gate --> Shell --> Ctrl
    Ctrl --> AppC & GamC & ProtC & BasC & RadC & UpdC
    AppC & GamC & RadC --> Local
    BasC --> Enc --> Secure
    ProtC & BasC --> Secure
    AppC & RadC --> Assets
    BasC -->|"Explicit Consent Only"| Gemini
    RadC & UpdC -->|"HTTPS Allowlist + SHA-256"| GH
```

## 2. Primary Navigation & Module Map

- **`mobile/lib/core/`**: Theme tokens (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`), typography (`Alexandria`, `IBMPlexSansArabic`, `ReadexPro`, `Cairo`, `Tajawal`, `Inter`, `JetBrainsMono`), localization (`app_strings.dart`), safe `LinkLauncher`, `CyberelleAssets` typed registry (**52 WebP files** in `assets/images/cyberelle/`: 49 curated + 3 brand), reusable widgets, and **Phase 00.1 security primitives** (`screen_security_service.dart`, `local_encrypted_store.dart`, `keychain_install_guard.dart`).
- **`mobile/lib/features/biometric/`**: `AppSecurityGate` (overlays root `Navigator` via `MaterialApp.builder`), `CyberGuardianScreen`, `BiometricAuthenticationController` (`local_auth`, biometric-only; disable requires auth or explicit recovery dialog).
- **`mobile/lib/features/basirah/`**: Single shared `GeminiApiClient` (strict HTTPS host, zero redirects, `2 MB` cap), `BasirahPrivacyGuard` (EN + Arabic-Indic digit redaction, XML delimiter neutralization, PNG/JPEG magic-byte check, dimension cap, metadata stripping), encrypted `BasirahStorage` & `BasirahAnalysisRepository`.
- **`mobile/lib/features/protection/`**: Protection Center, 32-item Digital Safety Checklist, Security Score (0–100 self-assessment), Cyber SOS (6 offline-first workflows, `ScreenSecurityScope`, encrypted notes & trusted contact).
- **`mobile/lib/features/threat_intel/`**: Cyber Threat Radar, hardened HTTPS content client, strict validator, 12-entry Scam Watch, 10-platform Social Safety Center + StopNCII/Take It Down, 3-tab in-app Notification Center.
- **`mobile/scripts/`**: `build_bundle.mjs`, `configure_android.py` (Direct vs Play `CYBERELLE_PLAY_BUILD`, `FLAG_SECURE`, exact active signer check), `configure_ios.py` (`Info.plist`, `LSApplicationQueriesSchemes`, `AppDelegate.swift` blur veil), `collect_threat_drafts.py`.

## 3. Complete Persistence Key Inventory

- **Install Guard:** `nx_install_sentinel_v1` (`SharedPreferences`)
- **Progress (`ProgressRepository`):** `nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_recent_v1`, `nx_read_stories_v1`, `nx_language_v1`, `nx_theme_v1`, `nx_skin_v2`, `nx_font_v2`, `nx_display_name_v1`, `nx_onboarding_done_v1`, `nx_auto_update_v1`, `nx_biometric_lock_v1`
- **Content Cache (`ContentRepository`):** `nx_cached_bundle_json_v1`, `nx_cached_bundle_sha_v1`
- **Gamification (`GamificationRepository`):** `nx_gamification_schema_v1`, `nx_xp_total_v1`, `nx_xp_events_v1`, `nx_xp_ledger_v1`, `nx_achievements_v1`, `nx_daily_results_v1`, `nx_last_lesson_id_v1`
- **Protection (`ProtectionRepository`):** `nx_protection_schema_v1`, `nx_protection_checklist_v1`, `nx_protection_score_history_v1`
- **BASIRAH Metadata (`BasirahStorage`):** `nx_basirah_selected_model_v1`, `nx_basirah_discovered_models_v1`, `nx_basirah_verified_v1`, `nx_basirah_card_enabled_v1`, `nx_basirah_save_convs_v1`, **`nx_basirah_conversations_enc_v2`** (AES-256-GCM; migrates & deletes legacy `nx_basirah_conversations_v1` / `nx_basirah_active_conv_v1`)
- **BASIRAH Analysis (`BasirahAnalysisRepository`):** `nx_basirah_p4_history_optin_v1` (default `false`), **`nx_basirah_p4_history_enc_v2`** (AES-256-GCM; migrates & deletes legacy `nx_basirah_p4_history_v1`)
- **Threat Radar (`ThreatContentCache`):** `p5_threat_manifest_json`, `p5_threat_manifest_version`, `p5_threat_etag`, `p5_threat_last_modified`, `p5_threat_last_synced_at`, `p5_threat_bookmarks`, `p5_threat_read_ids`, `p5_threat_personalization`, `p5_threat_notifications`
- **Secure Storage (`flutter_secure_storage`):** `nx_basirah_gemini_api_key_v1`, `nx_basirah_local_dek_v1`, `nx_p3_trusted_contact_v1`, `nx_p3_incident_sessions_v1`

## 4. Build Channels & CI/CD Security

- **Authoritative CI:** GitHub Actions (`.github/workflows/mobile.yml`, all actions pinned to full commit SHAs; lockfile-backed `yarn install --frozen-lockfile`).
- **Job Separation:** `validate` (zero secrets) → `build_android` (non-PR only) + `build_ios` (unsigned, obfuscated) → `release` (`master` / `mobile-v*` tags only).
- **Direct APK (`CYBERELLE_PLAY_BUILD=false`, `DISTRIBUTION_CHANNEL=direct`):** Retains `REQUEST_INSTALL_PACKAGES` and `FileProvider` for authorized GitHub self-update.
- **Google Play AAB (`CYBERELLE_PLAY_BUILD=true`, `DISTRIBUTION_CHANNEL=play`):** Strips `REQUEST_INSTALL_PACKAGES`, omits APK-update `FileProvider`, and disables self-update code paths; verified by CI assertions on merged XML and AAB protobuf manifest.
