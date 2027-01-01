# CYBERELLE — Architecture & Engineering Guide

## 1. High-Level Architecture

CYBERELLE is a bilingual (`AR RTL` / `EN LTR`), offline-first Flutter application built around clean feature modules, `ChangeNotifier` state controllers, and strict separation between non-sensitive local preferences (`SharedPreferences`) and sensitive credentials/incident records (`flutter_secure_storage`).

```mermaid
flowchart TD
    UI["Flutter UI Layer (5 Unified Tabs + Modal Workflows)"]
    Shell["AppShell (Home | Learning | BASIRAH AI | Protection | Profile)"]
    Ctrl["ChangeNotifier Controllers"]
    AppC["AppController (Bundle, Progress, Theme, Locale)"]
    GamC["GamificationController (XP Ledger, Levels, Badges)"]
    ProtC["ProtectionController (Checklist, Score, Cyber SOS)"]
    BasC["BasirahController + BasirahIntelligenceController"]
    RadC["ThreatRadarController (Alerts, Scam Watch, Platform Safety)"]
    UpdC["UpdateController (OTA Bundle + Signed APK)"]

    Local["SharedPreferences (Non-Sensitive State & Caches)"]
    Secure["flutter_secure_storage (API Key, Trusted Contact, Incident Notes)"]
    Assets["Bundled Offline Assets (258 Lessons, 9 Stories, 8 Alerts, 49 WebP)"]
    Gemini["Google Gemini API (HTTPS, x-goog-api-key header)"]
    GH["GitHub HTTPS Manifests & Signed Releases"]

    UI --> Shell --> Ctrl
    Ctrl --> AppC & GamC & ProtC & BasC & RadC & UpdC
    AppC & GamC & ProtC & RadC --> Local
    ProtC & BasC --> Secure
    AppC & RadC --> Assets
    BasC -->|Explicit User Consent Only| Gemini
    RadC & UpdC -->|HTTPS Allowlist + SHA-256| GH
```

## 2. Primary Navigation & Module Map

- **`mobile/lib/core/`**: Theme tokens (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`), typography (`Alexandria`, `IBMPlexSansArabic`, `Tajawal`, `Inter`), localization (`app_strings.dart`), safe `LinkLauncher`, `CyberelleAssets` typed registry, reusable widgets (`NexaryxCard`, `CustomToggleSwitch`, `RadialProgress`, `NexaryxMarkdown`, `CyberelleArtBadge`).
- **`mobile/lib/data/`**: Offline content bundle models & repository, story catalog models, update manifest, `ProgressRepository` (persisted state).
- **`mobile/lib/features/biometric/`**: `CyberGuardianScreen` + `BiometricAuthenticationController` (`local_auth`, biometric-only).
- **`mobile/lib/features/gamification/`**: 6 learning pathways, XP ledger, 5 levels, 8 badges, Daily Challenge bank.
- **`mobile/lib/features/protection/`**: Protection Center, 32-item Digital Safety Checklist, Security Score (0–100 self-assessment), Cyber SOS (6 offline-first workflows, encrypted notes & trusted contact).
- **`mobile/lib/features/basirah/`**: Gemini dynamic model discovery, privacy guard (redaction, JPEG EXIF stripping, prompt-injection detection), structured response parser, offline URL inspection, 20 educational scenarios.
- **`mobile/lib/features/threat_intel/`**: Phase 5 Cyber Threat Radar, hardened HTTPS content client, strict validator (schema, SHA-256, anti-rollback, host allowlist), 12-entry Scam Watch, 10-platform Social Safety Center + StopNCII/Take It Down resources, 3-tab in-app Notification Center & local personalization.
- **`mobile/scripts/`**: `build_bundle.mjs` (website-to-mobile offline content generator), `configure_android.py` (manifest hardening, R8, `FileProvider`, native APK verification, `CYBERELLE_PLAY_BUILD` toggle), `collect_threat_drafts.py` (editorial draft collector — never auto-publishes).

## 3. Data Persistence & Migration Strategy

Each module uses versioned preference keys with zero collisions and defensive JSON decoding:
- **Phase 1 (`ProgressRepository`)**: `nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_recent_v1`, `nx_read_stories_v1`, `nx_language_v1`, `nx_theme_v1` → migrates smoothly into `nx_skin_v2` / `nx_font_v2`.
- **Phase 2 (`GamificationRepository`)**: `nx_gamification_schema_v1`, `nx_xp_total_v1` (clamped `>= 0`), `nx_xp_events_v1`, `nx_xp_ledger_v1` (bounded `200`).
- **Phase 3 (`ProtectionRepository`)**: `nx_protection_schema_v1`, `nx_protection_checklist_v1`, `nx_protection_score_history_v1` (bounded `60`); sensitive contact & incident sessions live in `flutter_secure_storage`.
- **Phase 4 (`BasirahStorage` & `BasirahAnalysisRepository`)**: API key lives exclusively in `flutter_secure_storage`; `saveHistoryOptIn` defaults to `false`.
- **Phase 5 (`ThreatContentCache`)**: `p5_threat_manifest_json`, `p5_threat_manifest_version`, `p5_threat_etag`, `p5_threat_last_modified`, `p5_threat_last_synced_at`, `p5_threat_bookmarks`, `p5_threat_read_ids`, `p5_threat_personalization`, `p5_threat_notifications`.

Corrupted non-sensitive JSON blobs never crash startup and never wipe unrelated user progress.

## 4. Build, CI/CD & Release Procedure

- **Authoritative environment:** GitHub Actions (`.github/workflows/mobile.yml`).
- **Versioning:** Monotonic `1.0.<GITHUB_RUN_NUMBER>` and `buildNumber = 100 + GITHUB_RUN_NUMBER`.
- **Android signing:** Persistent 4096-bit RSA keystore in GitHub Secrets (`ANDROID_KEYSTORE_*`), V2 signature verified with `apksigner` and `aapt2`.
- **Google Play builds:** Set environment variable `CYBERELLE_PLAY_BUILD=true` when invoking `configure_android.py` to omit `REQUEST_INSTALL_PACKAGES`.
- **Obfuscation:** Release APKs/AAB built with `--obfuscate --split-debug-info=build/symbols` (symbols uploaded as a separate retained artifact, never bundled inside the APK).
- **Editorial content drafts:** Separate `.github/workflows/threat-intel-drafts.yml` runs every 12h with `contents: read` and uploads reviewable drafts only.
