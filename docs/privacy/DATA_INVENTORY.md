# CYBERELLE — Data Inventory & Permissions Justification

## Data Inventory

| Data Item | Storage | Leaves Device? | Retention / Deletion |
| --- | --- | --- | --- |
| Checklist progress, bookmarks, read states | `SharedPreferences` | No | Until reset or uninstall |
| XP ledger, levels, badges, daily challenge | `SharedPreferences` | No | Bounded (`200` tx); reset or uninstall |
| Theme, language, font, display name | `SharedPreferences` | No | Until changed or uninstall |
| Protection checklist & score history | `SharedPreferences` | No | Bounded (`60` entries); until reset |
| Trusted contact & Cyber SOS notes | `flutter_secure_storage` | No (user may explicitly open dialer/SMS) | Explicit delete-all button or uninstall |
| Gemini API key | `flutter_secure_storage` | Sent to Google only in `x-goog-api-key` header | Explicit remove button or uninstall |
| BASIRAH chat history | `SharedPreferences` | Current context sent to Google only on send | Bounded (`20` convs); clear button |
| BASIRAH analysis history | `SharedPreferences` (opt-in `false`) | No raw text/images stored | Clear button |
| Threat Radar cache, prefs, bookmarks | `SharedPreferences` | No | Refresh/reset or uninstall |

## Permissions Justification

| Permission | Platform | Justification | Play Store Handling |
| --- | --- | --- | --- |
| `INTERNET` | Android | Optional Gemini API, public Threat Radar manifest, update checks, external help links | Allowed |
| `ACCESS_NETWORK_STATE` | Android | Detect reconnect to trigger optional content/update check | Allowed |
| `USE_BIOMETRIC` / `USE_FINGERPRINT` | Android | Optional **Cyber Guardian** local app lock via native OS biometric prompt | Allowed |
| `REQUEST_INSTALL_PACKAGES` | Android | Direct GitHub signed APK self-update only | **Omitted when `CYBERELLE_PLAY_BUILD=true`** |
| `NSFaceIDUsageDescription` | iOS | Optional Face ID/Touch ID unlock for Cyber Guardian | Required in `Info.plist` |
| Photo Picker (`image_picker`) | Android/iOS | User-selected screenshot for optional BASIRAH AI analysis (never requests broad media library permission on Android 13+) | Allowed |
