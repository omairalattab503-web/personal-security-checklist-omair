# CYBERELLE — Dependency & Supply Chain Audit (Phase 00.1 Updated)

- **Direct Runtime Dependencies:** 8 packages (`shared_preferences`, `url_launcher`, `http`, `crypto`, `local_auth`, `flutter_secure_storage`, `image_picker`, **`cryptography ^2.7.0`** — see `docs/security/sbom.cdx.json`) + Flutter SDK (`flutter`, `flutter_localizations`).
- **Direct Dev Dependencies:** 3 packages (`flutter_test`, `flutter_lints`, `flutter_launcher_icons`).
- **Phase 00.1 Dependency Added:** `cryptography: ^2.7.0` (pure Dart AES-256-GCM authenticated encryption for BASIRAH local records — `F-04`).
- **SBOM:** [sbom.cdx.json](./sbom.cdx.json) (CycloneDX 1.5, synced with `mobile/pubspec.yaml`).

## Key Audit Observations
1. **CI/CD Supply Chain Hardened (`F-02`):** Every GitHub Action in `.github/workflows/mobile.yml` is pinned to a verified immutable 40-char commit SHA with upstream release tag comments; unpinned `npm install js-yaml` was replaced by lockfile-backed `./.github/actions/setup-web` (`yarn install --frozen-lockfile`); `validate` (zero secrets) is separated from `build_android` (signing).
2. **Flutter 3.47+ SDK migration notice:** `111` `info` findings reflect upstream `deprecated_member_use` notices (`package:flutter/material.dart` → `package:material_ui/material_ui.dart`, etc.). Deferred until ecosystem plugins stabilize.
3. **Major Upgrades Pending (Owner Decision `D-06`):** `flutter_secure_storage` (`9.2.4` → `11.2.0`) and `local_auth` (`2.3.0` → `3.0.4`).
4. **Known AGP/JDK-17 upstream workaround:** `mobile/scripts/configure_android.py` disables only `:image_picker_android:lintVitalAnalyzeRelease` to bypass an upstream AGP `CommentDetector` JDK-17 crash.
5. **Hardcoded Secret Scan:** `0` real hits across the repository (dummy test fixtures only).
6. **Limitations:** Automated transitive Dart CVE scanning (`osv-scanner`) is not yet integrated into CI (`F-11`).
