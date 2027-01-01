# CYBERELLE — Dependency & Supply Chain Audit

- **Direct Runtime Dependencies:** 7 packages (`flutter`, `flutter_localizations`, `shared_preferences`, `url_launcher`, `http`, `crypto`, `local_auth`, `flutter_secure_storage`, `image_picker` — see `docs/security/sbom.cdx.json`)
- **Direct Dev Dependencies:** 3 packages (`flutter_test`, `flutter_lints`, `flutter_launcher_icons`)
- **Phase 5 & Phase 6 New Dependencies Added:** **0**
- **SBOM:** [sbom.cdx.json](./sbom.cdx.json) (CycloneDX 1.5, generated deterministically from `mobile/pubspec.yaml`; transitive resolution via `dart pub` occurs inside GitHub Actions where `dart pub outdated --no-dev-dependencies` runs on every build).

## Key Audit Observations
1. **Flutter 3.47+ SDK migration notice:** 108 `info` findings reflect upstream `deprecated_member_use` notices (`package:flutter/material.dart` → `package:material_ui/material_ui.dart`, `GlobalCupertinoLocalizations`, etc.). Mass-migrating is intentionally deferred until ecosystem plugin stability warrants it.
2. **Known AGP/JDK-17 upstream workaround:** `mobile/scripts/configure_android.py` disables only `:image_picker_android:lintVitalAnalyzeRelease` to bypass an upstream AGP `CommentDetector` `List.removeLast()` crash on JDK 17. All application lint checks remain enabled.
3. **Hardcoded Secret Scan (Phase 6):** `0` hits across `mobile/lib/**/*.dart` for Google API keys, PEM private keys, or GitHub PATs.
4. **Limitations:** No local `osv-scanner` / `gitleaks` / `MobSF` binary is installed on the development host; transitive CVE scanning relies on future CI integration (see DevSecOps recommendations in final report).
