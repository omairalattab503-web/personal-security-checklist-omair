# CYBERELLE — Phase 04 / M7
## Mobile Security & Privacy Audit Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Commit:** `41cfe0eb67f2576d0a708d95597eda055037e685`  
**CI Run:** [53240172933](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53240172933)

---

## 1. Security Controls Implemented & Verified

| Control Area | Implementation | Verification |
| --- | --- | --- |
| **Authoritative Publication Filtering** | Every `/posts` query includes `status == 'published'` and `visibility == 'public'`; `/categories` and `/tags` filter `active == true`; `/platform_settings/public` uses `get()` only. | `Firestore Security Rules` Emulator **16/16** PASS + `PublishingGateway` code review |
| **Defense-in-Depth Client Filter** | `PublishedPost.tryFromMap()` rejects `status != 'published'`, `visibility != 'public'`, missing `publishedAt`, and future `publishedAt > now + 2 min`. | Verified in `phase04_m7_publishing_test.dart` |
| **Editorial Metadata Exclusion** | `lastReviewNote`, `authorUid`, `updatedByUid`, `scheduledAt`, `notificationSentAt`, and `currentVersion` are never parsed, cached, or displayed. | Verified by unit test inspecting `toCacheJson()` |
| **XSS / Unsafe Content Prevention** | Zero raw HTML rendering; `sanitizeRemoteText()` strips `<script>`, `<style>`, `<iframe>`, `<object>`, `<embed>`, HTML tags, and control chars. Paragraphs use pure-Flutter `NexaryxMarkdown`. `link_card` URLs strictly validated via `LinkLauncher.isSafeExternalUrl`. | Verified by unit test rejecting `<script>` and `javascript:` URLs |
| **Cloudinary URL Allowlist** | `CloudinaryUrlPolicy` pins `https://res.cloudinary.com/un4xuu8y/`, rejects HTTP, wrong hosts, userinfo, control chars, `..` traversal, and URLs `> 2048` chars. Public `image`/`video` blocks reject invalid or `/authenticated/` URLs. | Verified by unit tests (including fix in `a9a6e99` closing fallback bypass) |
| **Private Media Authorization** | `CloudFunctionsPrivateMediaGateway` invokes M3 `getPrivateMediaUrl` over HTTPS callable protocol with Bearer ID token (+ App Check when present), `followRedirects = false`, `12s` timeout, `64 KB` response cap. Guests fail locally with `unauthenticated` (zero network calls). | Verified via `MockClient` unit test |
| **Zero Disk Persistence of Signed URLs** | Authenticated URLs are cached strictly in RAM (`10 min` TTL, max `40` entries), wiped on account switch/logout/delete, rejected from `PublishingLocalCache`, and never logged. | Verified by asserting `SharedPreferences` stays empty |
| **Tier 1 Isolation Boundary** | `basirah/`, `protection/`, and `core/security/` never import `features/publishing/` or Firebase/Sync. | Verified by automated import-guard tests in Phase 02 + M7 |
| **Account-Scoped Post Bookmarks** | `nx_post_bookmarks_v1` prefixed via `AccountScopeManager`; cloud writes strictly match `/users/{uid}/private/post_bookmarks` (`schemaVersion: 1`, `postIds <= 300`, `updatedAt == serverTimestamp()`); deleted atomically in `deleteAllUserDocuments()`. | Verified by isolation & schema unit tests |
| **No Secrets in Client Bundle** | Zero Cloudinary API secrets or service-account credentials added to `mobile/` or `admin-portal/`. | Verified by repo inspection & Admin Portal security gate |
| **Android & iOS Binary Hardening** | Play AAB omits `REQUEST_INSTALL_PACKAGES` and `FileProvider` (`AAB_PROTOBUF_MANIFEST_OK`). Direct APK retains `REQUEST_INSTALL_PACKAGES` for self-update only. iOS keeps `privacyBlurTag` task-switcher veil and `ITSAppUsesNonExemptEncryption: false`. | Verified in Run `53240172933` |

---

## 2. Vulnerability Discovered & Fixed During M7

- **Unsafe/Private Media Block Fallback (Fixed in `a9a6e99`):** Initially, `PostContentBlock.tryFromMap` accepted an `image` or `video` block with a rejected/private `url` as long as `mediaId` was non-empty. Tightened so public `image` and `video` blocks strictly return `null` whenever `url`/`streamUrl` is missing, off-origin, or `/authenticated/`.

---

## 3. Known Limitations & Non-Blocking Notices

1. **Firebase Spark Boundary:** Live App Check enforcement remains in monitoring mode (`enforceAppCheck: false`) pending physical-device verification of Play Integrity (Android) and App Attest / DeviceCheck (iOS).
2. **Mocked Private Media Verification:** Live end-to-end `getPrivateMediaUrl` verification requires Blaze + Secret Manager credentials (`CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`).
3. **Device Clock Skew:** Client future-date guard uses a `+2 min` tolerance window; authoritative enforcement lives in backend state transitions and `firestore.rules`.
4. **CI Action Annotation:** `actions/setup-java@v4` emitted a non-blocking Node 20 deprecation warning in `mobile.yml` and `firebase-backend.yml` (tracked for workflow hardening).
5. **Flutter SPM Notice:** `flutter_secure_storage` logged a non-blocking future-Flutter Swift Package Manager deprecation notice during iOS build.
