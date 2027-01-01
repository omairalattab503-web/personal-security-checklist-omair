# CYBERELLE — Phase 6 Baseline & Screen Audit Matrix

- **Product:** CYBERELLE (`سايبر إيل`) — *Her Digital World. Her Power.*
- **Developer:** م. عمير العطاب
- **Baseline Commit:** `7dbdae2b9a741ec530dceaadfb52440f254042bb` (`mobile-v1.0.46`)
- **Historical Pre-Phase-5 Baseline:** `c1681c0` (`mobile-v1.0.43`)
- **CI Authority:** GitHub Actions (`NEXARYX Mobile` #53147029393, `NEXARYX Studio` #53147029367, `CYBERELLE Threat Intel Drafts` #53146739023)

## 1. Historical vs Phase 5 Verified Measurements

| Metric | Historical (`v1.0.43` / `c1681c0`) | Phase 5 (`v1.0.46` / `7dbdae2`) |
| --- | ---: | ---: |
| Automated Tests Passed / Failed | 97 / 0 | **110 / 0** |
| `flutter analyze` Errors / Warnings | 0 / 0 | **0 / 0** |
| `flutter analyze` Infos | 99 | **110** (`108` SDK `deprecated_member_use` + `2` actionable) |
| Line Coverage (LCOV) | 9,502 / 12,963 (`73.3%`) | **10,922 / 15,143 (`72.13%`)** |
| ARM64 APK Size | `24,730,821 B` (`23.59 MiB`) | **`25,069,331 B` (`23.91 MiB`)** |
| Universal APK Size | `60,127,823 B` (`57.34 MiB`) | **`61,154,465 B` (`58.32 MiB`)** |
| Release AAB Size | `59,700,276 B` (`56.93 MiB`) | **`60,590,039 B` (`57.78 MiB`)** |
| Physical Device Testing | NOT RUN | NOT RUN (deferred to final review) |
| Emulator Screenshots (CI) | NOT RUN | NOT RUN (no emulator job in locked `mobile.yml`) |
| iOS Build (macOS) | NOT RUN | Triggered in Phase 6 |

## 2. Screen-by-Screen Audit Matrix

| # | Screen | Automated Test Status | Manual Device Status | Key Notes |
| --- | --- | --- | --- | --- |
| 1 | Splash (`splash_screen.dart`) | Covered | NOT TESTED | Portrait `cyberelle_mobile.webp` + wide hero fallback |
| 2 | Onboarding (`onboarding_screen.dart`) | Passed (4 slides × 4 themes) | NOT TESTED | Fixed 3:4 portrait aspect ratio |
| 3 | Cyber Guardian (`cyber_guardian_screen.dart`) | Passed (`biometric_auth_test.dart`) | NOT TESTED | Native `local_auth`, biometric-only, no custom PIN |
| 4 | Home (`home_screen.dart`) | Passed (multi-viewport) | NOT TESTED | Includes Pulse, XP, BASIRAH, Protection, Radar cards |
| 5 | Learning Hub (`learning_hub_screen.dart`) | Passed | NOT TESTED | Sub-tabs: Checklists / Journey / Stories / Guides |
| 6 | Checklists (`checklists_screen.dart`) | Passed | NOT TESTED | 12 sections, 258 lessons, search + filters |
| 7 | Section Detail (`section_detail_screen.dart`) | Passed | NOT TESTED | Toggle switches + progress tracking |
| 8 | Lesson Detail (`lesson_detail_screen.dart`) | Passed | NOT TESTED | Markdown rendering, safe links, bookmark |
| 9 | Learning Journey (`learning_journey_view.dart`) | Passed | NOT TESTED | 6 pathways mapped from 258 items |
| 10 | Daily Challenge (`daily_challenge_screen.dart`) | Passed | NOT TESTED | Duplicate-reward prevention |
| 11 | Achievements & XP (`achievements_xp_screen.dart`) | Passed | NOT TESTED | 5 levels, 8 badges, bounded ledger |
| 12 | Stories (`stories_screen.dart`) | Passed | NOT TESTED | 9 documented real-world incidents (4:3 covers) |
| 13 | Story Detail (`story_detail_screen.dart`) | Passed | NOT TESTED | Verified references, status badges |
| 14 | Articles (`articles_screen.dart`) | Passed | NOT TESTED | 5 long-form guides |
| 15 | Article Detail (`article_detail_screen.dart`) | Passed | NOT TESTED | Safe `NexaryxMarkdown` |
| 16 | BASIRAH Chat (`basirah_chat_screen.dart`) | Passed | NOT TESTED | Dynamic Gemini models, no hardcoded key |
| 17 | BASIRAH Settings (`basirah_settings_screen.dart`) | Passed | NOT TESTED | `flutter_secure_storage`, real connection test |
| 18 | BASIRAH Analyzer (`basirah_analyzer_screen.dart`) | Passed | NOT TESTED | Explicit consent gate, prefill support |
| 19 | BASIRAH Result (`basirah_analysis_result_screen.dart`) | Passed | NOT TESTED | Structured parsed output, safe rendering |
| 20 | BASIRAH History (`basirah_analysis_history_screen.dart`) | Passed | NOT TESTED | Opt-in defaults to `false` |
| 21 | BASIRAH Scenarios (`basirah_scenarios_screen.dart`) | Passed | NOT TESTED | 20 offline educational scenarios |
| 22 | Protection Center (`protection_center_screen.dart`) | Passed | NOT TESTED | Score + Checklist + SOS + Link Check + Radar |
| 23 | Digital Safety Checklist | Passed | NOT TESTED | 32 actions across 6 categories |
| 24 | My Security Score (`security_score_screen.dart`) | Passed | NOT TESTED | Self-assessment only (0–100) |
| 25 | Cyber SOS (`cyber_sos_screen.dart`) | Passed | NOT TESTED | Offline-first, dial/SMS confirmation |
| 26 | Incident Workflow (`incident_workflow_screen.dart`) | Passed | NOT TESTED | 6 categories, encrypted notes |
| 27 | Threat Radar (`threat_radar_screen.dart`) | Passed | NOT TESTED | CustomPainter + semantics, no fake scan |
| 28 | Threat Detail (`threat_detail_screen.dart`) | Passed | NOT TESTED | 13 editorial sections + BASIRAH handoff |
| 29 | Scam Watch (`scam_watch_screen.dart`) | Passed | NOT TESTED | 12 evergreen entries, reserved example domains |
| 30 | Platform Safety (`platform_safety_screen.dart`) | Passed | NOT TESTED | 10 platforms + StopNCII & Take It Down |
| 31 | Notification Center (`security_notification_center_screen.dart`) | Passed | NOT TESTED | In-app only (no FCM/APNs push) |
| 32 | Settings & Profile (`settings_screen.dart`) | Passed | NOT TESTED | Themes, fonts, AR/EN, backup, updates |
| 33 | Developer Profile (`developer_screen.dart`) | Passed | NOT TESTED | م. عمير العطاب, 4 categories, 46 services |
| 34 | Theme Studio (`theme_studio.dart`) | Passed | NOT TESTED | 4 themes preserved (`instaLight`/`instaDark`/`auroraViolet`/`obsidianGold`) |

## 3. Issue Classification Ledger (Phase 6)

| ID | Severity | Finding | Status |
| --- | --- | --- | --- |
| P6-SEC-01 | **P1 (High)** | `MainActivity.kt` `installApk` relied on Dart SHA-256 check only; lacked native packageName/versionCode/signing-cert verification before launching installer | **RESOLVED** in `configure_android.py` |
| P6-SEC-02 | **P1 (High)** | Android `<queries>` missing `DIAL`/`tel` and `SENDTO`/`sms`/`smsto` for Cyber SOS on Android 11–16 | **RESOLVED** in `configure_android.py` |
| P6-PLT-01 | **P1 (High)** | `REQUEST_INSTALL_PACKAGES` unconditional in manifest; incompatible with Google Play unless gated per distribution channel | **RESOLVED** (`CYBERELLE_PLAY_BUILD=true` opt-out flag added; direct GitHub builds keep self-update) |
| P6-A11Y-01 | **P2 (Medium)** | `ThreatRadarVisualization`, `RadialProgress`, and decorative `CyberelleArtBadge`/`CyberelleEmptyArt` lacked explicit semantics / `ExcludeSemantics` | **RESOLVED** |
| P6-QUAL-01 | **P2 (Medium)** | 2 actionable non-deprecated `flutter analyze` infos (`dangling_library_doc_comments`, `unnecessary_import`) | **RESOLVED** |
| P6-COV-01 | **P2 (Medium)** | `UpdateController` had `0%` automated coverage and data-migration corruption paths needed explicit regression tests | **RESOLVED** (`phase6_production_hardening_test.dart`) |
| P6-EXT-01 | **P2 (Medium)** | Legacy FTC RSS endpoint (`/blog/gd-rss.xml`) returned HTTP 404 in live CI check #53146739023 | **DEFERRED** (handled gracefully; manual source retained) |
| P6-EXT-02 | **P3 (Low)** | Finalized licensed social-media icon library package not yet supplied (only raw `icon-work` scratch files exist) | **BLOCKED (external asset)** — monogram fallback in place |
| P6-EXT-03 | **P3 (Low)** | Asymmetric manifest signing (`Ed25519`) and remote push (`FCM`/`APNs`) require external key/backend provisioning | **DEFERRED** |
| P6-DEV-01 | **P3 (Low)** | Physical-device visual/functional testing & real Gemini key testing pending owner review | **DEFERRED (manual gate)** |
