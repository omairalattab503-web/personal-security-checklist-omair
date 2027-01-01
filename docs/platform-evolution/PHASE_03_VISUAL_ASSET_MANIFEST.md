# CYBERELLE — Phase 03 Visual Asset Manifest

**Date:** 2027-01-02  
**Branch:** `feat/phase03-personalized-onboarding`  
**External Source Directories (Read-Only, Never Referenced at Runtime):**
- Youth portraits: `E:\NEXARYX\Omair-Portraits`
- Existing feminine/brand artwork: `E:\NEXARYX\CYBERELLE-Images` (49 curated WebP assets already bundled under `mobile/assets/images/cyberelle/`)

---

## 1. Newly Imported Youth Cybersecurity Portraits (2 Optimized WebP Assets)

| Original Filename | Source Specs | Imported Relative Path | Dimensions | Aspect Ratio | Optimized Size | Savings | Metadata | Focal Point |
| --- | --- | --- | :---: | :---: | ---: | :---: | :---: | :---: |
| `omair-portrait-3072x4096.png` | PNG RGB `3072×4096`, `16,809,836` B, DPI info | `mobile/assets/images/personalization/youth/youth_portrait_hero.webp` | `840×1120` | `3:4` (vertical) | `103,320` B (`100.9 KB`) | `99.39%` | EXIF/DPI/ICC stripped (`exif=0`) | `Alignment(0.0, -0.32)` |
| `omair-wide-3840x2160.png` | PNG RGB `3840×2160`, `8,087,013` B, DPI info | `mobile/assets/images/personalization/youth/youth_wide_hero.webp` | `1280×720` | `16:9` (wide) | `64,426` B (`62.9 KB`) | `99.20%` | EXIF/DPI/ICC stripped (`exif=0`) | `Alignment(0.55, -0.32)` |

**Total New Runtime Asset Size:** **`167,746` B (`163.8 KB`)**

### Excluded Source Files (Duplicates Avoided)
| File | Reason Excluded |
| --- | --- |
| `Originals\omair-portrait-1086x1448.png` (`2,302,177` B) | Exact lower-resolution duplicate of `omair-portrait-3072x4096.png` |
| `Originals\omair-wide-1672x941.png` (`1,771,906` B) | Exact lower-resolution duplicate of `omair-wide-3840x2160.png` |

> **Privacy & External Processing Guarantee:** Both portraits were resized and converted locally with Python Pillow (`LANCZOS`, WebP `quality=86`, `method=6`, `exif=b""`). Originals in `E:\NEXARYX\Omair-Portraits` were left completely untouched. No portraits were uploaded to Firebase, Cloudinary, Gemini, or any external service.

---

## 2. Exact Placements & Composition Rules

| Asset | Approved Placements | Composition Rule | Compatible Themes (`ArtworkFamily.youth`) |
| --- | --- | --- | --- |
| `youth_portrait_hero.webp` (`840×1120`, `3:4`) | Onboarding Personalization ("شاب" card), Onboarding Intro (youth), Onboarding Completion (youth), Protection Center educational intro card, Theme Studio preview badge | `PortraitFocalFrame` with `Alignment(0.0, -0.32)` preserving eyes, glasses, and glowing shield symbol. Never cropped aggressively or stretched; never used as account avatar or AI persona. | `quantumBlue`, `cyberMatrix`, `neonCyberpunk`, `obsidianGold`, `rainyNight`, `moonlight`, `newYear` |
| `youth_wide_hero.webp` (`1280×720`, `16:9`) | Home Learning Progress Hero cap (youth themes), Learning Journey Hero cover strip (youth themes), Theme Studio wide preview | `YouthWideHeroBanner`: **never horizontally flipped**. On widths `>= 340 px` & `textScale <= 1.25`, native localized text sits in the **physical LEFT 54%** over a left-to-right dark scrim (negative space). On compact widths (`< 340 px`) or large text (`> 1.25×`), image stacks cleanly above the text panel. | `quantumBlue`, `cyberMatrix`, `neonCyberpunk`, `obsidianGold`, `rainyNight`, `moonlight`, `newYear` |

---

## 3. Reused Existing CYBERELLE Feminine & Neutral Assets (Zero Duplication)

All 49 curated assets in `mobile/assets/images/cyberelle/` remain registered and untouched:

| Artwork Family | Reused Existing Assets | Placements |
| --- | --- | --- |
| **Brand Common (Fresh Splash / Welcome)** | `splash/cyberelle_mobile.webp` (`900×1600`), `cyberelle_hero_wide.webp` (`1600×900`) | Common SplashScreen & inclusive Welcome screen |
| **Feminine (`ArtworkFamily.feminine` — 7 themes)** | `mascot/cyberelle.webp` (`640×910`), `onboarding/privacy.webp` (`720×960`), `onboarding/empowerment.webp` (`720×960`), `cyberelle_hero_wide.webp` (`1600×900`), `cyberelle_icon_portrait.webp` (`512×512`) | Personalization ("شابة" card), Onboarding Intro/Completion, Home Hero cap, Protection intro, Learning Journey cover, optional `cyberelle_spark` avatar preset |
| **Neutral (`ArtworkFamily.neutral` — 6 themes & fallbacks)** | `learning/fundamentals.webp` (`384×384`), `protection/smartphone_protection.webp` (`384×384`), `achievements/learning_milestone.webp` (`384×384`), `empty_states/no_learning_progress.webp` (`320×320`) | Manual personalization fallback, neutral Home/Protection/Learning fallback, `errorBuilder` safe fallback |

---

## 4. `pubspec.yaml` Registration & Linux Case-Sensitivity

- Registered `- assets/images/personalization/youth/` under `flutter.assets` in `mobile/pubspec.yaml`.
- All filenames are strictly lowercase ASCII with underscores (`youth_portrait_hero.webp`, `youth_wide_hero.webp`) for full compatibility with Linux GitHub Actions runners and Android/iOS bundles.
- No portrait is assigned as a default user avatar, developer profile photo, or AI assistant persona.
