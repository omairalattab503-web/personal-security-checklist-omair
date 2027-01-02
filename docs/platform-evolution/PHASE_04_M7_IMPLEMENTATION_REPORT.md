# CYBERELLE — Phase 04 / M7
## Complete Flutter Mobile Integration — Implementation Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Code Commit:** `41cfe0eb67f2576d0a708d95597eda055037e685`  
**Base Commit (end of M6):** `8bb3f3f233c7a8bffe1ce317d97214e853469820`  
**Firebase Project:** `cyberelle-security` (Spark — Free, region `me-central1` Doha)  
**Cloudinary Account:** `un4xuu8y` (signed preset `cyberelle_media`)  
**Status:** **COMPLETE & CI-VERIFIED (Pending Owner Review — Do Not Begin M8)**

---

## 1. Executive Summary

Milestone **M7** connects the existing CYBERELLE Flutter mobile application (Android & iOS) to the Phase 04 M2–M6 Firebase publishing backend and Cloudinary media delivery infrastructure without rebuilding the app, modifying branding/themes, or removing any existing educational content.

All **4 jobs** in `NEXARYX Mobile` GitHub Actions ([Run 53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933)) passed on `41cfe0eb67f2576d0a708d95597eda055037e685`:
- `Analyze & Test (Zero Secrets)`: **PASS** (`0` errors, `0` warnings, **186/186** tests passing, **72.9%** LCOV coverage)
- `Firestore Security Rules (Emulator Suite)`: **PASS** (**16/16** tests passing)
- `Build Direct APK & Play Store AAB`: **PASS** (`AAB_PROTOBUF_MANIFEST_OK` — zero `REQUEST_INSTALL_PACKAGES`, zero `FileProvider` in Play AAB)
- `Build iOS (unsigned verification)`: **PASS** (`22,834,705` B unsigned archive, `privacyBlurTag` verified)
- `Publish Signed GitHub Release`: **SKIPPED** (strictly preserved)

Additionally, `CYBERELLE Firebase Backend` ([Run 53237206601](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53237206601)) passed (**24/24** unit tests + Emulator integration tests), and local `admin-portal` Vitest (**20/20**) + Vite production build passed.

---

## 2. Integration Architecture

- **Reused Infrastructure (Zero Duplication):**
  - `FirebaseBootstrap.initialize()` (25 MiB offline persistence cap; offline Guest Mode fallback preserved).
  - Existing `FirebaseAuth` session and `AccountScopeManager` storage scoping.
  - Existing M2/M5 Firestore collections: `/posts`, `/categories`, `/tags`, `/platform_settings/public`, and `/users/{uid}/private/post_bookmarks`.
  - Existing M3/M6 Cloud Function `getPrivateMediaUrl` (called via Firebase Callable HTTPS wire protocol with Bearer ID token and optional App Check token).
  - Existing `NexaryxMarkdown`, `LinkLauncher`, `NexaryxCard`, `NexaryxSkeleton`, `BookmarkBounceButton`, `ScaleTap`, and `NexaryxPalette` / `CyberelleSurfaceTokens` across all 20 themes.
- **Minimal Dependency Addition:**
  - `video_player: ^2.9.2` (native MP4/WebM playback, lazy-loaded after user taps Play on poster frame).
  - `video_player_avfoundation: '>=2.9.0 <2.12.0'` (explicitly pinned below `2.12.0` to maintain Xcode Swift compiler compatibility on `macos-15-intel`, resolving the `withCheckedThrowingContinuation(isolation:)` build error seen in Run `53238357068`).
  - No `share_plus` (Share sheet uses `Clipboard` to avoid adding `FileProvider` to the Play AAB).
  - No `cached_network_image` (uses Flutter's bounded `ImageCache` + `ResizeImage`/`cacheWidth` + strict Cloudinary breakpoint selection).
- **Zero Rebuild Overhead:**
  - `DynamicPostsController` is exposed via `DynamicPostsScope` (`InheritedWidget`) outside the `MaterialApp` `ListenableBuilder`, verified by an automated test proving zero `MaterialApp` rebuilds on post loading or bookmarking.

---

## 3. Commit History on `feat/phase04-dynamic-publishing-admin`

| Commit | Description |
| --- | --- |
| `172cfc02035f0a43830aa6d150b9132636cbec61` | Core M7 publishing module, Cloudinary media service, video player, UI screens, wiring, tests, screenshot harness, CI step, and mapping doc |
| `20201a58195816f800e83d41c866f2a089aa1ceb` | Restore `PostGalleryItem` import and remove 2 unused test parameters |
| `a9a6e999f0d5afbb85491640855f6c852df44585` | Reject invalid/private `image`/`video` blocks and prevent 320px metadata row overflow |
| `653b8c585fd7e8e8de5e63d880b6b95dc5e88693` | Scroll lazy `ListView`s before asserting below-fold items in M7 tests/screenshots |
| `8117907b24bc9927115330cb0d1ec5029a01f14c` | Increase `HomeLatestPostsSection` card height and expand title slot to prevent bottom overflow |
| `41cfe0eb67f2576d0a708d95597eda055037e685` | Pin `video_player_avfoundation` `<2.12.0` for Xcode and apply 4 visual polish fixes + screenshot precache |

---

## 4. Exact Files Added & Modified

### Added
- `docs/platform-evolution/PHASE_04_M7_INTEGRATION_MAPPING.md`
- `mobile/lib/features/publishing/cloudinary_media_service.dart`
- `mobile/lib/features/publishing/publishing_models.dart`
- `mobile/lib/features/publishing/publishing_repository.dart`
- `mobile/lib/features/publishing/post_bookmarks_repository.dart`
- `mobile/lib/features/publishing/dynamic_posts_controller.dart`
- `mobile/lib/features/publishing/dynamic_posts_scope.dart`
- `mobile/lib/features/publishing/posts_feed_screen.dart`
- `mobile/lib/features/publishing/post_detail_screen.dart`
- `mobile/lib/features/publishing/widgets/cloudinary_media_widgets.dart`
- `mobile/lib/features/publishing/widgets/post_content_blocks_view.dart`
- `mobile/lib/features/publishing/widgets/post_card.dart`
- `mobile/lib/features/publishing/widgets/home_latest_posts_section.dart`
- `mobile/test/phase04_m7_publishing_test.dart`
- `mobile/test/phase04_m7_screenshots_test.dart`

### Modified
- `firestore.indexes.json` (1 new composite index on `posts`: `status ASC, visibility ASC, contentType ASC, publishedAt DESC`)
- `mobile/pubspec.yaml` (`video_player: ^2.9.2` + `video_player_avfoundation: '>=2.9.0 <2.12.0'`)
- `mobile/lib/core/l10n/app_strings.dart` (bilingual `pub*` getters, zero Unicode emoji)
- `mobile/lib/features/sync/firestore_user_repository.dart` (delete `/users/{uid}/private/post_bookmarks` in `deleteAllUserDocuments`)
- `mobile/lib/features/account/account_coordinator.dart` (scope reload & private media RAM cache wipe on sign-in/switch/logout/delete)
- `mobile/lib/main.dart` (non-blocking `DynamicPostsController.init()` with offline fallback)
- `mobile/lib/app.dart` (`DynamicPostsScope` provider outside `MaterialApp` rebuild listener)
- `mobile/lib/features/shell/app_shell.dart` (`_openPublishedPost`, `_openPostsFeed`, `/post/<slug>` route handling)
- `mobile/lib/features/home/home_screen.dart` (`HomeLatestPostsSection` integration)
- `mobile/lib/features/learning/learning_hub_screen.dart` (forwards publishing callbacks to `StoriesScreen` and `ArticlesScreen`)
- `mobile/lib/features/articles/articles_screen.dart` (coexistence of all 5 offline guides + dynamic articles, horizontal single-row chips)
- `mobile/lib/features/stories/stories_screen.dart` (coexistence of all 9 curated stories + deduplicated dynamic stories)
- `.github/workflows/mobile.yml` (capture & upload `NEXARYX-Phase04-M7-Screenshots`)

---

## 5. Legacy Content Preservation & Coexistence

- All **258 lessons / 12 sections**, **5 built-in offline guides**, and **9 curated real-world stories** with their bundled artwork remain untouched inside `assets/data/`.
- `ArticlesScreen` keeps all 5 offline guides visible by default alongside any dynamically published articles, with `All`, `Published`, `Offline Guides`, and `Saved` filters.
- `StoriesScreen` keeps all 9 curated stories visible with their bundled illustrations and quizzes, showing dynamically published stories (deduplicated by `id`/`slug`) in a separate section above when present.
- Legacy `nx_completed_v1`, `nx_ignored_v1`, `nx_bookmarks_v1`, `nx_viewed_v1`, `nx_read_stories_v1`, `BackupCodec` v1/v2, **BASIRAH AI**, **Cyber Guardian**, and all **20 themes** remain completely unchanged.

---

## 6. Build Artifacts (CI Run `53240172933`)

- **Android Direct APK (`com.nexaryx.nexaryx_security`, v`1.0.83` / build `2183`):** `NEXARYX-Security-APK` artifact SHA-256 `51d3013347b478172d20604b450d112bf402752e72f42d6d9e42186cc8729838` (`REQUEST_INSTALL_PACKAGES` retained as intended).
- **Android Google Play AAB (`com.nexaryx.nexaryx_security`, v`1.0.83` / build `2183`):** `NEXARYX-Security-AAB` artifact SHA-256 `a167703c945f47abf2b3e4efb6f51b9141f2222fd20b4db7c8a92d1c778e1bcd` (`AAB_PROTOBUF_MANIFEST_OK`: NO `REQUEST_INSTALL_PACKAGES`, NO `FileProvider`).
- **Debug Symbols:** `NEXARYX-Security-Debug-Symbols` SHA-256 `9a5c15baf38ac08569f86e8c20a463a4413fda841f7f7c29db86686ed8932dd5`.
- **iOS Unsigned Release (`com.nexaryx.nexaryxSecurity`, v`1.0.83` / build `183`):** `CYBERELLE-iOS-unsigned.zip` (`22,834,705` bytes / `22M`), SHA-256 `e9a306928e4bef0a16c594ac16843dfa17bc421d8ac671ad733856079121b50a`.

---

## 7. Remaining Production Blockers & Deferred Items

- **Blocked by Billing (Spark Free Plan):** Live Cloud Functions v2 deployment (`getPrivateMediaUrl` and publishing callables), Secret Manager (`CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`), Cloud Scheduler (`scheduledPublishWorker`), live `firestore.indexes.json` / `firestore.rules` deployment, and `cyberelle-admin.web.app` Hosting deployment remain deferred until owner approves Blaze upgrade.
- **Physical Device Verification Pending:** Real-device testing of live Firestore pagination, live Cloudinary image/video streaming & AV/ExoPlayer codec playback, iOS Face ID / task-switcher veil, and Android Play Integrity App Check remains pending on physical devices.
- **M8 Scope (Not Started):** FCM push notifications (`firebase_messaging`), deep-link notification routing, Admin Portal Users/Roles, Activity Logs, and Settings UI remain strictly deferred to **M8**.

---

## 8. Rollback Strategy

Because no production Firebase resources, `master`, or `mobile-v1.0.53` were modified, rollback is instantaneous and risk-free:
1. Revert M7 commits back to `8bb3f3f233c7a8bffe1ce317d97214e853469820` on `feat/phase04-dynamic-publishing-admin`.
2. Production mobile users remain completely unaffected on `mobile-v1.0.53`.
