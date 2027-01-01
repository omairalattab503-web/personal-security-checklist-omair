# Changelog — CYBERELLE Mobile

## Phase 6 — Production Readiness, Security Hardening & Quality Excellence
- Hardened native Android `MainActivity.kt` APK updater with `packageName`, anti-downgrade `longVersionCode`, and signing certificate SHA-256 verification before launching installer.
- Added `DIAL` (`tel`) and `SENDTO` (`sms`/`smsto`) Android `<queries>` for Cyber SOS on Android 11–16.
- Added `CYBERELLE_PLAY_BUILD=true` build toggle in `mobile/scripts/configure_android.py` to omit `REQUEST_INSTALL_PACKAGES` for Google Play builds while preserving direct GitHub self-update APKs.
- Cleaned all actionable non-deprecated static analysis infos (`basirah_analysis_models.dart`, `basirah_intelligence_controller.dart`).
- Added WCAG 2.2 accessibility semantics to `ThreatRadarVisualization`, `RadialProgress`, and `ExcludeSemantics` on decorative `CyberelleArtBadge`/`CyberelleEmptyArt`.
- Added `mobile/test/phase6_production_hardening_test.dart` covering `UpdateController`, corruption/migration resilience, Markdown security, BASIRAH consent gate, multi-viewport responsiveness, and accessibility semantics.
- Added complete Phase 6 documentation suite under `docs/`, CycloneDX 1.5 SBOM (`docs/security/sbom.cdx.json`), privacy policy drafts, store listing drafts, and final manual acceptance checklist.

## Phase 5 — `mobile-v1.0.46` (`7dbdae2`)
- Cyber Threat Radar, 8 verified bundled awareness alerts (`threat_intel_manifest.json`), hardened HTTPS client, strict schema/SHA-256/anti-rollback validator, 12-entry Scam Watch, 10-platform Social Safety Center + StopNCII/Take It Down, 3-tab in-app Notification Center & local personalization, and isolated 12h editorial draft collector workflow (`threat-intel-drafts.yml`).

## Visual Assets Integration — `mobile-v1.0.43` (`c1681c0`)
- Integrated and optimized 49 curated CYBERELLE WebP artworks (`82.1%` size reduction), fixed onboarding 3:4 portrait aspect ratio and mascot single-axis decoding.

## Phases 1–4
- **Phase 4 (`mobile-v1.0.41`):** BASIRAH AI Intelligence Center (message/link/situation/screenshot analysis, privacy guard, 20 offline scenarios).
- **Phase 3 (`mobile-v1.0.38`):** Protection Center, 32-item checklist, Security Score (0–100), Cyber SOS (6 workflows, encrypted notes).
- **Phase 2 (`mobile-v1.0.35`):** 6 learning pathways, XP ledger, 5 levels, 8 badges, Daily Cyber Challenge.
- **Phase 1 & Brand (`mobile-v1.0.29` / `mobile-v1.0.32`):** Unified 5-tab navigation, CYBERELLE brand identity, Cyber Guardian biometric lock, BASIRAH AI foundation, 4 preserved themes.
