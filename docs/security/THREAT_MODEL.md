# CYBERELLE — STRIDE Security Threat Model

## 1. Protected Assets & Trust Boundaries

- **Assets:** User-provided Gemini API key, trusted contact phone/name, Cyber SOS incident notes, optional AI analysis history, learning/checklist progress, application signing identity, curated threat manifest integrity.
- **Trust Boundaries:** (1) Device UI ↔ Native OS (`local_auth`, `FileProvider`, `PackageManager`); (2) Device ↔ Google Gemini API (user-initiated HTTPS); (3) Device ↔ GitHub Releases / raw manifest (HTTPS allowlist); (4) External/User untrusted text ↔ AI prompt context & Markdown renderer.

## 2. STRIDE Analysis Matrix

| Threat Category | Scenario | Likelihood | Impact | Existing / Hardened Controls | Residual Risk |
| --- | --- | --- | --- | --- | --- |
| **Spoofing** | Fake update server or tampered APK claiming to be CYBERELLE | Low | Critical | GitHub HTTPS host allowlist, manual redirect checks, SHA-256 manifest verification, **native `MainActivity.kt` packageName + signing cert SHA-256 match + anti-downgrade** | Low (compromised GitHub repo account remains residual trust root) |
| **Tampering** | Altered remote threat alert manifest injecting malicious links/scripts | Low | High | Strict schema validator, canonical `contentSha256`, monotonic version check, official source host allowlist, HTML/script stripping, `draft` rejection | Medium (no asymmetric `Ed25519` manifest signature yet) |
| **Repudiation** | Unverified AI or alert claims misattributed as official | Low | Medium | Source org/URL preserved separately from AI prompt; UI clearly separates local heuristics, AI context, and official sources | Low |
| **Information Disclosure** | Gemini API key leaked in logs, URLs, backups, or error messages | Medium | High | Key stored in `flutter_secure_storage`, sent solely via `x-goog-api-key` header, error redaction (`sanitizeErrorMessage`), Android backups disabled (`allowBackup=false`, `data_extraction_rules.xml`), JPEG EXIF stripping | Medium (client-side user key inherently accessible on rooted device or via runtime inspection) |
| **Information Disclosure** | Sensitive OTP/card/password sent unintentionally to Gemini | Medium | High | `BasirahPrivacyGuard.redactSensitiveData` previews redactions before explicit consent checkbox | Low |
| **Information Disclosure** | Intimate images uploaded to app/AI or exposed on device | Low | Critical | Non-judgmental StopNCII/Take It Down guidance explains local hashing; app warns never to upload intimate imagery; history opt-in defaults `false` | Low |
| **Denial of Service** | Oversized manifest/APK download or slow HTTP hangs app | Medium | Medium | Streaming byte caps (`512 KB` manifest, `4 MB` bundle, `80 MB` APK), timeouts (`12–45s`), bounded caches & lists, offline-first fallback | Low |
| **Elevation of Privilege** | Prompt injection in pasted message/alert/screenshot overrides AI rules | Medium | Medium | `BasirahPrivacyGuard.detectPromptInjectionPatterns`, quoted untrusted data framing, zero autonomous tool/execution grants to AI | Low |
| **Elevation of Privilege** | Unsafe URL schemes (`javascript:`, `file:`, `intent:`) opened from Markdown or alerts | Medium | High | `LinkLauncher.isSafeExternalUrl` restricts to `https`/`http`/`mailto` (plus confirmation-gated `tel`/`sms`), rejects control chars and userInfo | Low |
| **Tampering / Bypass** | Biometric screen bypassed on resume or deep link | Low | Medium | `WidgetsBindingObserver` relock grace window (30s) renders `CyberGuardianScreen` with `PopScope(canPop: false)` overlay | Low (rooted OS bypass always possible for local app lock) |
