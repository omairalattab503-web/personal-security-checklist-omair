# CYBERELLE — OWASP MASVS v2 Assessment

> **Disclaimer:** This is an engineering source-code and CI-configuration assessment referencing [OWASP MASVS](https://mas.owasp.org/MASVS/) and [MASTG](https://mas.owasp.org/MASTG/). **It is NOT a formal third-party MASVS certification or dynamic penetration test.**

| Control Group | Applicable Scope | Implementation & Evidence | Status / Limitation |
| --- | --- | --- | --- |
| **MASVS-STORAGE** | API keys, trusted contacts, incident notes, preferences | Secrets in `flutter_secure_storage`; non-secrets in `SharedPreferences`; `android:allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml` | Source-verified & unit-tested; rooted-device extraction remains residual risk |
| **MASVS-CRYPTO** | Integrity checks, hashing, OS keystore | Standard `package:crypto` SHA-256; Android Keystore/Tink via `flutter_secure_storage`; zero custom cryptography | Verified; asymmetric manifest signature (`Ed25519`) deferred |
| **MASVS-AUTH** | Local app lock (`Cyber Guardian`) | Native `local_auth` (`biometricOnly: true`, `stickyAuth: true`), `FlutterFragmentActivity`, `PopScope(canPop: false)` relock overlay | Automated unit tests passed; physical-device biometric sensor test NOT RUN |
| **MASVS-NETWORK** | Gemini API, threat manifest, self-updater | `usesCleartextTraffic="false"`, `network_security_config.xml`, HTTPS-only allowlists, manual redirect validation (`followRedirects=false`), bounded streams & timeouts | Automated `MockClient` tests passed; dynamic MITM proxy test NOT RUN |
| **MASVS-PLATFORM** | Manifest, `FileProvider`, external intents, WebViews | Zero WebViews; `FileProvider` `exported="false"` scoped to `cache/updates/`; `LinkLauncher` scheme allowlist; explicit call/SMS confirmation; `DIAL`/`SENDTO` `<queries>` added | Merged APK checked via `aapt2`; `CYBERELLE_PLAY_BUILD=true` drops `REQUEST_INSTALL_PACKAGES` |
| **MASVS-CODE** | Static analysis, obfuscation, error handling | `flutter analyze` `0` errors / `0` warnings / `0` actionable infos; `--obfuscate --split-debug-info`; no hardcoded secrets; safe JSON parsing | Verified via GitHub Actions |
| **MASVS-RESILIENCE** | Release APK verification, anti-tampering | `apksigner` V2 signature verification in CI; native `verifyDownloadedApkIdentity` (packageName + versionCode + signer SHA-256); anti-rollback manifest checks | Verified in source & CI; no intrusive root-detection/anti-debug blocks added |
| **MASVS-PRIVACY** | Data minimization, consent, permissions | Zero ads/analytics/tracking; minimal permissions (no location/contacts/mic/camera); explicit AI consent; local secret redaction; EXIF stripping; opt-in history default `false` | Verified in source & tests |
