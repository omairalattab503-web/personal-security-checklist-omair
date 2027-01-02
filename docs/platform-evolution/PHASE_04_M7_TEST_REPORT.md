# CYBERELLE — Phase 04 / M7
## Automated Test & CI Verification Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Commit:** `41cfe0eb67f2576d0a708d95597eda055037e685`

---

## 1. Summary Matrix (Actual Verified Runs)

| Suite / Workflow | Commit | Run ID / Mode | Result | Counts / Metrics |
| --- | --- | --- | :---: | --- |
| **NEXARYX Mobile — Analyze & Test** | `41cfe0e` | [53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933) | **PASS** (`2m20s`) | `0` errors, `0` warnings, **186/186** passed, **72.9%** LCOV (`16282 / 22330` lines) |
| **NEXARYX Mobile — Firestore Rules** | `41cfe0e` | [53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933) | **PASS** (`51s`) | **16/16** passed (`8` suites, `0` failed) |
| **NEXARYX Mobile — Android APK + Play AAB** | `41cfe0e` | [53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933) | **PASS** (`9m56s`) | Direct APK (`REQUEST_INSTALL_PACKAGES` present) + Play AAB (`AAB_PROTOBUF_MANIFEST_OK`) |
| **NEXARYX Mobile — iOS Unsigned Release** | `41cfe0e` | [53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933) | **PASS** (`17m0s`) | `22,834,705` B (`22M`), `privacyBlurTag` verified |
| **CYBERELLE Firebase Backend** | `172cfc0` | [53237206601](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53237206601) | **PASS** (`20s` + `59s`) | Unit **24/24** + Emulator suite PASS |
| **Functions Local Unit Regression** | Pre-commit | Local (`npm test`) | **PASS** | **24/24** passed (`11` suites, `1.27s`) |
| **Admin Portal Local Regression** | Pre-commit | Local (`vitest` + `vite build`) | **PASS** | **20/20** passed (`4` files, `10.67s`), clean production bundle |

*(Note: `Publish Signed GitHub Release` stayed skipped as required.)*

---

## 2. New M7 Flutter Test Coverage (`mobile/test/phase04_m7_publishing_test.dart`)

12 new tests added (`174` prior baseline → **`186`** total passing):
- Defense-in-depth status/visibility/future-date rejection and editorial field exclusion.
- HTML/script tag stripping and rejection of unsafe `javascript:`, off-origin, and `/authenticated/` media URLs.
- `CloudinaryUrlPolicy` prefix/host/traversal validation and responsive `thumb400` / `card800` / `hero1200` selection.
- `CloudFunctionsPrivateMediaGateway` guest rejection (zero calls), RAM-only TTL caching, expiry renewal, logout wipe, and zero `SharedPreferences` persistence.
- Cursor pagination (`loadMore`, `hasMore`), deduplication, offline cached fallback, and `permissionDenied` error state.
- Per-account `PostBookmarksRepository` isolation (`guest` vs `uid_a` vs `uid_b`), max `300` cap, and cloud schema v1 verification.
- Legacy coexistence check (`bundle.totalItems >= 250`, `5` guides, `9` stories) and dynamic story deduplication.
- `CyberelleVideoPlayer` lazy poster load, play/pause/mute controls, guaranteed controller disposal on unmount, and codec failure fallback with Retry.
- Compact `320×568` AR RTL (`1.3x`) & EN LTR (`1.2x`) zero-overflow rendering across `PostsFeedScreen`, `PostDetailScreen`, `ArticlesScreen`, `StoriesScreen`, and `HomeScreen`.
- BASIRAH AI prompt, Cyber Guardian `AppSecurityGate`, and Tier 1 zero-import boundary regression.
- `MaterialApp` rebuild isolation confirming `DynamicPostsController` mutations cause `0` extra `MaterialApp` rebuilds.
- Screenshot test harness skip guard (runs when `CAPTURE_PHASE04_M7_SCREENSHOTS=true`).

---

## 3. Iteration & Issue Resolution Log

1. **Run `53237207372` (`172cfc0`):** `Static analysis` flagged 1 missing `PostGalleryItem` import and 2 unused optional test parameters. Fixed in `20201a5`.
2. **Run `53237386769` (`20201a5`):** `Static analysis` passed (`0` errors, `0` warnings). `184/186` passed; caught real `image`/`video` block fallback bug + `17px` horizontal overflow in `PostDetailScreen` `_DetailMeta` at `320×568`. Fixed in `a9a6e99`.
3. **Run `53237708038` (`a9a6e99`):** `185/186` passed; `ArticlesScreen` assertion checked below-fold card without scrolling inside lazy `ListView`. Added `scrollUntilVisible` in `653b8c5`.
4. **Run `53238063705` (`653b8c5`):** `185/186` passed; `HomeLatestPostsSection` horizontal card overflowed `24px` vertically at `320×568`. Raised height and expanded title slot in `8117907`.
5. **Run `53238357068` (`8117907`):** **186/186** tests & Android APK/AAB passed; `Build iOS` failed because `video_player_avfoundation 2.12.6` uses Swift's `isolation:` parameter unsupported by `macos-15-intel` Xcode. Pinned `<2.12.0` + applied 4 visual polish improvements in `41cfe0e`.
6. **Run `53240172933` (`41cfe0e`):** **ALL 4 JOBS GREEN** (`186/186`, `16/16`, Direct APK + Play AAB, unsigned iOS).

---

## 4. Untested / Deferred Scenarios

- Live Firestore reads/writes against production `cyberelle-security` (deferred — rules & indexes not yet deployed).
- Live Cloudinary CDN image/video streaming and real-device ExoPlayer/AVPlayer codec checks.
- Physical Android/iOS device testing (no physical devices connected in CI).
