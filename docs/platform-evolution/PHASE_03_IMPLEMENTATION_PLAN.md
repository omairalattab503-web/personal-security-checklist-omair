# CYBERELLE — Platform Evolution
## Phase 03: Implementation Plan
### Premium Personalized Onboarding, Adaptive Visual Experience & Original Portrait Integration

**Date:** 2027-01-02  
**Branch:** `feat/phase03-personalized-onboarding`  
**Base Commit:** `6c7f72aafcb25d02edac7e8e0b35228e7e92cf79` (`feat/phase02-firebase-auth`, CI run `53205322145`)  
**Untouched Production Ref:** `master` / `origin/master` (`936b7fb913304df6a7981aedccaf2cef10e7f2a7`, `mobile-v1.0.53`)  
**Backend:** Firebase `cyberelle-security` (`573531028027`), Firestore `me-central1` (Doha), Spark free tier (unchanged)

---

## 1. Objectives & Strict Guardrails

- Deliver a commercial-grade **6-step personalized onboarding journey** with bilingual Arabic RTL / English LTR parity, smooth reduced-motion-aware transitions, optional illustrated avatars, seamless Phase 02 Firebase Auth / Guest integration, and versioned upgrade-safe lifecycle state.
- Import and optimize **2 owner-provided youth cybersecurity portraits** from `E:\NEXARYX\Omair-Portraits` into project-relative WebP assets (`mobile/assets/images/personalization/youth/`), ensuring GitHub Actions builds independently of local Windows paths.
- Introduce a lightweight, pure-Dart **Adaptive Visual Presentation Layer** (`ArtworkFamily`: `youth` / `feminine` / `neutral`) derived strictly from the active `CyberelleThemeId` after onboarding — zero gender persistence, zero cloud schema changes, zero `firestore.rules` modifications.
- Preserve existing **49 `CyberelleAssets`**, app name (`CYBERELLE`), official logo/icon, **all 20 themes** (4 originals byte-for-byte unchanged), **BASIRAH AI**, **Cyber Guardian**, and all existing user data. Existing users upgrading from `v1.0.53`/Phase 01/Phase 02 are **never** forced through new onboarding.

---

## 2. Privacy & Non-Storage Guarantee

The optional onboarding choice (`شاب` / `شابة` / `أختار بنفسي`, modeled as `OnboardingVisualCue`) lives **exclusively in temporary widget State RAM during onboarding** and is cleared immediately on completion or dismissal. It is **never**:
- persisted to `SharedPreferences` or `FlutterSecureStorage`,
- written to `BackupCodec` exports,
- sent to Firestore, Auth claims, or Gemini,
- logged or used for access control, analytics, or identity inference.

Only approved non-sensitive preferences are persisted:
- Selected `CyberelleThemeId` (existing Phase 01 keys)
- Language (`ar` / `en`, existing key)
- Optional `avatarPresetId` (bundled non-portrait icon preset `<= 40` chars, compatible with existing `firestore.rules`)
- Versioned onboarding state (`nx_onboarding_done_v1`, `nx_onboarding_version_v2`, transient `nx_onboarding_step_v2` cleared on completion)

---

## 3. Onboarding Flow (6 Consolidated Steps)

1. **Step 0 — Welcome & Language:** Common CYBERELLE brand identity (inclusive, neutral), instant AR/EN toggle, concise welcome copy, primary CTA (`ابدأ رحلتك` / `Get Started`), Skip.
2. **Step 1 — Personalization:** Three rich visual cards (`شاب`, `شابة`, `أختار بنفسي`) with inline temporary-only privacy note and accessible non-color selection indicator.
3. **Step 2 — Personalized Intro & Theme Recommendations:** Adaptive hero intro + curated recommendations from the existing 20-theme catalog + **View All Themes (20)** expansion granting unrestricted access to all 20 themes.
4. **Step 3 — Optional Avatar Selection:** Responsive grid of 8 bundled non-portrait illustrated cybersecurity avatars (`AvatarCatalog`) + Skip.
5. **Step 4 — Account / Guest & Privacy Info:** Reuses Phase 02 `AccountScopeProvider` → `AuthScreen` (`إنشاء حساب`, `تسجيل الدخول`, `المتابعة كضيف`) + concise privacy highlights + safe cancel/offline recovery.
6. **Step 5 — Completion:** Adaptive hero artwork + preference summary chips (Language, Theme, Avatar, Mode — never gender) + CTA (`انطلق الآن` / `Launch CYBERELLE`).

---

## 4. Adaptive Visual Presentation Architecture

- `mobile/lib/core/presentation/visual_presentation_models.dart` — `OnboardingVisualCue`, `ArtworkFamily`, `ArtworkPlacement`, `ResolvedArtwork`.
- `mobile/lib/core/presentation/visual_presentation_resolver.dart` — deterministic mapping of all 20 `CyberelleThemeId` values to `ArtworkFamily` (`youth`: 7, `feminine`: 7, `neutral`: 6), curated recommendations, and placement resolution with neutral fallback.
- `mobile/lib/core/presentation/avatar_catalog.dart` — 8 non-portrait illustrated avatars + `CyberelleAvatarBadge`.
- `mobile/lib/core/widgets/adaptive_artwork_card.dart` — `PortraitFocalFrame` (face/glasses/shield safe crop) and `YouthWideHeroBanner` (anti-face-overlap: physical-left text over dark scrim on `>= 340 px` & `textScale <= 1.25`, stacked cleanly otherwise, never horizontally flipped).

### Selective App Placements
- **Home (`home_screen.dart`):** Welcome strip displays chosen `CyberelleAvatarBadge` (or `NexaryxLogo` default); existing Learning Progress Hero Card gets a compact theme-adaptive header cap (no duplicate banner).
- **Protection Center (`protection_center_screen.dart`):** Informational educational intro strip (never claiming live device safety).
- **Learning Journey (`learning_journey_view.dart`):** Compact adaptive cover strip inside the existing Journey Progress Hero card.
- **Theme Studio (`theme_studio_screen.dart`):** Compact theme-adaptive artwork preview badge inside `ThemePreviewStage`.
- **Splash (`splash_screen.dart`):** Preserves common CYBERELLE brand identity on fresh install, adds reduced-motion handling, preserves Cyber Guardian routing and zero artificial delay increase.
- **Settings (`settings_screen.dart`):** Adds "Personalize Experience" & Avatar picker inside existing Appearance section without duplicating settings architecture.

---

## 5. Verification Strategy (GitHub Actions Authoritative)

1. **Automated tests (`mobile/test/phase03_personalized_onboarding_test.dart`):** 35-area coverage matrix including fresh install, upgrade preservation, temporary-only RAM cue check, theme recommendations & all 20 themes, artwork resolution & neutral/missing fallbacks, avatar select/skip, guest/account/cancel/offline onboarding, account isolation, Cyber Guardian compatibility, responsive `320×568 @ 1.4×` & `390×844`, accessibility semantics, reduced motion, and static guard preventing `E:\NEXARYX` references or Firestore schema drift.
2. **Real visual verification (`mobile/test/phase03_onboarding_screenshots_test.dart`):** 22 real-font, high-DPI screenshots captured in CI (`NEXARYX-Phase03-Onboarding-Screenshots`), assembled into 6 contact sheets, and inspected directly for crops, face-overlap, contrast, RTL/LTR balance, and overflow.
3. **Full CI:** `flutter analyze --no-fatal-infos`, all Flutter tests + LCOV, Firestore Emulator Rules tests (`11/11`), Direct APK + Play AAB (`AAB_PROTOBUF_MANIFEST_OK`), unsigned iOS build, and `ci.yml` Workflow review (`actionlint` + `zizmor`). **Zero public releases; `master` untouched.**

---

## 6. Carried-Forward Phase 02 Conditions

- Firebase App Check API enablement & monitoring-mode registration (`firebaseappcheck.googleapis.com`).
- Physical Android (Direct APK + Play AAB) and iOS device validation (Google Sign-In, sync, lifecycle, biometrics, `FLAG_SECURE`, privacy veil).
- Legal review of the `18+` self-service age threshold.
- Deferred Phase 00.1 findings: `F-05`, `F-08`, `F-11`, `F-12`, `F-15`.
