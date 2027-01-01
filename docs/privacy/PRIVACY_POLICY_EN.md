# Privacy Policy — CYBERELLE (Draft for Owner Review)

> **Legal Notice:** This draft reflects the actual application implementation and requires review and approval by the project owner prior to publication.

- **Application:** CYBERELLE (`سايبر إيل`)
- **Developer:** Eng. Omair Alattab (`[SUPPORT_EMAIL_PLACEHOLDER]`)
- **Legal Entity / Address:** `[OWNER_TO_FILL]`
- **Jurisdiction:** `[OWNER_TO_FILL]`
- **Last Updated:** `2027-01-01`

## 1. Data Stored Locally on Your Device
- Learning progress, bookmarks, XP ledger, badges, Digital Safety Checklist state, Security Score self-assessment, theme/language/font preferences, Threat Radar bookmarks/read states, optional local personalization & notification settings, and optional display name.
- **Sensitive items (stored via platform secure storage `flutter_secure_storage` with Android Keystore and iOS Keychain `unlocked_this_device`):**
  - Your optional user-supplied **Google Gemini API key** (for BASIRAH AI).
  - Trusted emergency contact and **Cyber SOS** private incident notes (never transmitted by CYBERELLE).
- **BASIRAH AI conversations & optional analysis history (locally encrypted with `AES-256-GCM`):**
  - Protected with an OS-backed 256-bit Data Encryption Key (DEK) stored in secure storage — never stored as plaintext in `SharedPreferences`.
  - Users can toggle conversation retention off at any time in BASIRAH Settings (turning it off immediately erases saved chats).
- **What we do NOT do:** No ads, no trackers, no hidden analytics, no mandatory accounts, no contacts/location/SMS/microphone access, and no monitoring of other installed apps.

## 2. Network Requests (Only When Applicable)
- **BASIRAH AI (optional — Google Gemini API):** Only after explicit user consent, the text you submit (with redaction warnings/options for EN & Arabic-Indic OTPs, cards, keys, JWTs, and URL tokens/userInfo) or screenshot (validated JPEG/PNG magic bytes & dimensions, metadata stripped from both JPEG APP/EXIF and PNG `eXIf`/`tEXt`/`iTXt` chunks, app-owned temp cache copy deleted immediately while **never touching original gallery images**) is transmitted directly over `HTTPS` (redirects blocked) to Google's Gemini API using your own API key. Data handling by Google depends on your Gemini API account tier and Google's terms.
- **Threat Radar updates:** Fetches public `threat_intel_manifest.json` from GitHub over HTTPS without sending personal data or personalization settings.
- **App updates:** In **direct distribution APKs** only, checks `update.json` and signed release files from GitHub Releases over HTTPS. **Google Play builds** disable external APK self-updates and are updated exclusively through Google Play.

## 3. Retention, Deletion & User Controls
- BASIRAH AI analysis history is **off by default** (`Opt-in = false`) and never saves raw messages or screenshots.
- Users can delete API keys, chat history, incident notes, trusted contacts, personalization, or reset progress at any time in-app, or remove all local data by uninstalling the app.
- On **iOS**, `KeychainInstallGuard` removes CYBERELLE's own Keychain entries on a fresh install after uninstall while preserving data on upgrades and restores.
- Android automatic backups are disabled (`allowBackup="false"` and `data_extraction_rules.xml`).
