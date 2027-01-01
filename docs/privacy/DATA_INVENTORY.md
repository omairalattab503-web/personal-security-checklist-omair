# CYBERELLE — Data Inventory & Permissions Justification (Phase 00.1 Updated)

## Data Inventory

| Data Item | Storage | Leaves Device? | Retention / Deletion |
| --- | --- | --- | --- |
| Checklist progress, bookmarks, read states | `SharedPreferences` | No | Until reset or uninstall |
| XP ledger, levels, badges, daily challenge | `SharedPreferences` | No | Bounded (`200` tx); reset or uninstall |
| Theme, language, font, display name, onboarding/update flags | `SharedPreferences` | No | Until changed or uninstall |
| Protection checklist & score history | `SharedPreferences` | No | Bounded (`60` entries); until reset |
| Trusted contact & Cyber SOS notes | `flutter_secure_storage` (`encryptedSharedPreferences` / iOS `unlocked_this_device`) | No (user may explicitly open dialer/SMS) | Explicit delete-all button or uninstall *(iOS cleared on fresh install via `KeychainInstallGuard`)* |
| Gemini API key | `flutter_secure_storage` (`encryptedSharedPreferences` / iOS `unlocked_this_device`) | Sent to Google (`generativelanguage.googleapis.com`) only in `x-goog-api-key` header | Explicit remove button or uninstall *(iOS cleared on fresh install)* |
| BASIRAH chat history | **AES-256-GCM encrypted** in `SharedPreferences` (`nx_basirah_conversations_enc_v2`) with OS-backed 256-bit DEK | Active context sent to Google only on send (with redaction warning) | Bounded (`20` convs); `saveConversationsEnabled` toggle erases all; clear button; uninstall |
| BASIRAH analysis history | **AES-256-GCM encrypted** in `SharedPreferences` (`nx_basirah_p4_history_enc_v2`, opt-in default `false`) | No raw text/images stored | Clear button or uninstall |
| Temporary picked screenshot (BASIRAH Analyzer) | App cache copy (only during read) | Stripped JPEG/PNG bytes sent only after consent checkbox | App-owned temp copy deleted immediately in `finally`; held bytes cleared after submit/cancel; **original gallery file NEVER touched** |
| Threat Radar cache, prefs, bookmarks | `SharedPreferences` | No | Refresh/reset or uninstall |

## Permissions Justification

| Permission | Platform | Justification | Distribution Handling |
| --- | --- | --- | --- |
| `INTERNET` | Android | Optional Gemini API, public Threat Radar manifest, content/update checks, external help links | All builds |
| `ACCESS_NETWORK_STATE` | Android | Detect reconnect to trigger optional content/update check | All builds |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Android | Optional **Cyber Guardian** local app lock via native OS biometric prompt | All builds |
| `REQUEST_INSTALL_PACKAGES` | Android | Direct GitHub signed APK self-update only | **Direct APK only (`CYBERELLE_PLAY_BUILD=false`); REMOVED & CI-verified absent in Play AAB (`CYBERELLE_PLAY_BUILD=true`)** |
| `NSFaceIDUsageDescription` | iOS | Optional Face ID/Touch ID unlock for Cyber Guardian | Required in `Info.plist` |
| `NSPhotoLibraryUsageDescription` | iOS | User-selected screenshot for optional BASIRAH AI analysis | Required in `Info.plist` |
| `LSApplicationQueriesSchemes` | iOS | Safe querying for `https`, `mailto`, `tel`, `sms` intents | Configured via `configure_ios.py` |
