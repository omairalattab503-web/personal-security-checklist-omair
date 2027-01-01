# Privacy Policy — CYBERELLE (Draft for Owner Review)

> **Legal Notice:** This draft reflects the actual application implementation and requires review and approval by the project owner prior to publication.

- **Application:** CYBERELLE (`سايبر إيل`)
- **Developer:** Eng. Omair Alattab (`[SUPPORT_EMAIL_PLACEHOLDER]`)
- **Legal Entity / Address:** `[OWNER_TO_FILL]`
- **Jurisdiction:** `[OWNER_TO_FILL]`
- **Last Updated:** `2027-01-01`

## 1. Data Stored Locally on Your Device
- Learning progress, bookmarks, XP ledger, badges, Digital Safety Checklist state, Security Score self-assessment, theme/language/font preferences, Threat Radar bookmarks/read states, optional local personalization & notification settings, and optional display name.
- **Sensitive items (stored via platform secure storage `flutter_secure_storage`):**
  - Your optional user-supplied **Google Gemini API key** (for BASIRAH AI).
  - Trusted emergency contact and **Cyber SOS** private incident notes (never transmitted by CYBERELLE).
- **What we do NOT do:** No ads, no trackers, no hidden analytics, no mandatory accounts, no contacts/location/SMS/microphone access, and no monitoring of other installed apps.

## 2. Network Requests (Only When Applicable)
- **BASIRAH AI (optional — Google Gemini API):** Only after explicit user consent, the text you submit (after local redaction attempts for OTPs, cards, and keys) or screenshot (after JPEG EXIF stripping) is transmitted directly from your device to Google's Gemini API using your own API key. Data handling by Google depends on your Gemini API account tier and Google's terms.
- **Threat Radar updates:** Fetches public `threat_intel_manifest.json` from GitHub over HTTPS without sending personal data or personalization settings.
- **App updates (when enabled):** Checks `update.json` and signed release files from GitHub Releases over HTTPS.

## 3. Retention, Deletion & User Controls
- BASIRAH AI analysis history is **off by default** (`Opt-in = false`) and never saves raw messages or screenshots.
- Users can delete API keys, chat history, incident notes, trusted contacts, personalization, or reset progress at any time in-app, or remove all local data by uninstalling the app.
- Android automatic backups are disabled (`allowBackup="false"` and `data_extraction_rules.xml`).
