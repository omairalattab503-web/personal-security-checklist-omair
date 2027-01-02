# CYBERELLE — Platform Evolution
## Phase 04 (M1): Detailed Implementation Plan (M1 → M10)

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin` (from `5d310300c11323e20cef376f9af7b9de52335ba3`)  
**Status:** **Awaiting Project Owner Approval before M2**  
**Related Documents:**
- [PHASE_04_ARCHITECTURE_AUDIT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_ARCHITECTURE_AUDIT.md)
- [PHASE_04_SECURITY_DESIGN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_SECURITY_DESIGN.md)
- [PHASE_04_DATA_MODEL.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_DATA_MODEL.md)
- [PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md)

---

## 1. Non-Negotiable Preservation & Safety Rules

- Work exclusively on `feat/phase04-dynamic-publishing-admin`.
- **Never** modify `master`, `origin/master`, `feat/phase02-firebase-auth`, `feat/phase03-personalized-onboarding`, or the latest public release **`mobile-v1.0.53`**.
- **Never** rebuild the Flutter app, replace Firebase Auth/Firestore, alter `web/` / `NEXARYX Studio`, modify the 20 existing themes/palettes/logo/gradients/fonts, remove any of the 258 lessons / 6 pathways / 9 stories / 5 guides, or touch BASIRAH AI / Cyber Guardian Tier 1 encrypted stores.
- **Never** commit, log, or embed Cloudinary API Secret, service-account keys, or hardcoded admin credentials.
- **100% of M2–M9 backend & rules testing runs on Firebase Emulator Suite (\$0)** — no production Blaze upgrade, rules deployment, or public release happens without explicit separate owner approval.

---

## 2. Target New Directory Layout (Minimal, Modular, Zero Disruption)

```text
personal-security-checklist-omair/
├── functions/                          # Trusted backend (Option A: Cloud Functions v2 TS; or worker/ for Option B)
│   ├── package.json / tsconfig.json
│   ├── src/
│   │   ├── index.ts                    # Exported callable/HTTPS endpoints & scheduled triggers
│   │   ├── auth/rbac.ts                # ID token + custom claim + /admin_roles active check
│   │   ├── cloudinary/                 # signing.ts, verify.ts, delete.ts, usage.ts (mockable adapter)
│   │   ├── publishing/                 # posts.ts, categories.ts, tags.ts, scheduler.ts, transitions.ts
│   │   ├── notifications/              # dispatch.ts (FCM HTTP v1 + idempotency ledger)
│   │   ├── audit/log.ts                # Immutable admin_activity_logs writer
│   │   └── validation/schemas.ts       # Zod strict runtime schemas (zero raw HTML, URL allowlist)
│   ├── scripts/
│   │   └── bootstrap-super-admin.mjs   # Controlled one-time ADC provisioning script (no hardcoded email/pw)
│   └── test/                           # Backend unit & Emulator integration tests
├── admin-portal/                       # Independent React 19 + TypeScript + Vite SaaS portal
│   ├── package.json / vite.config.ts / tsconfig.json / vitest.config.ts
│   ├── index.html
│   └── src/
│       ├── app/                        # Router, protected route guards, Auth & Theme/i18n providers
│       ├── design-system/              # Tokens, sidebar shell, tables, skeletons, modals, toasts, charts
│       ├── i18n/                       # Full AR (RTL) & EN (LTR) dictionaries
│       ├── services/                   # firebase.ts, api.ts, cloudinaryUpload.ts, validation.ts
│       ├── features/
│       │   ├── auth/                   # Sign-in, unauthorized screen, session-timeout guard
│       │   ├── dashboard/              # Honest KPI cards, recent activity, Cloudinary credit meter
│       │   ├── posts/                  # Post list, structured block/MD editor, live mobile phone preview
│       │   ├── categories/             # 10 default + editable bilingual categories
│       │   ├── tags/                   # Create/rename/merge/filter bilingual tags
│       │   ├── media/                  # Drag-drop signed uploader, gallery, usage refs, safe delete
│       │   ├── notifications/          # Compose, target topic, send confirmation, history
│       │   ├── users-roles/            # Super-admin role assignment/revocation
│       │   ├── activity-logs/          # Immutable filterable audit trail
│       │   └── settings/               # Upload caps, feature flags, platform status
│       └── test/                       # Vitest + React Testing Library specs
├── mobile/lib/features/publishing/     # New isolated Flutter dynamic publishing module
│   ├── publishing_models.dart          # Post, ContentBlock, Category, Tag, PostBookmarkState
│   ├── publishing_repository.dart      # Firestore paginated queries (limit 15) + offline cache
│   ├── post_bookmarks_repository.dart  # Account-scoped favorites (/users/{uid}/private/post_bookmarks)
│   ├── dynamic_posts_controller.dart   # ChangeNotifier matching existing app architecture
│   ├── push_notification_service.dart  # FCM listener, topic prefs, safe deep-link router
│   ├── posts_feed_screen.dart          # Paginated feed, category chips, search, saved filter, skeletons
│   ├── post_detail_screen.dart         # Cover/gallery, structured blocks via NexaryxMarkdown, video, share
│   └── widgets/                        # post_card.dart, post_media_viewer.dart, home_latest_posts_section.dart
└── .github/workflows/
    ├── admin-portal.yml                # Lint, typecheck, Vitest, build, CSP verification
    └── firebase-backend.yml            # TS build, backend unit tests, Emulator + RBAC rules tests
```

---

## 3. Milestone Execution Plan (`M1` → `M10`)

### M1 — Architecture Audit and Technical Design *(Current — Complete)*
- Deliverables: All 5 `docs/platform-evolution/PHASE_04_*.md` files.
- Exit Criteria: Owner approves architecture & chooses Option A (Blaze Cloud Functions v2) vs Option B (Spark + Cloudflare Workers).

### M2 — Firebase Data Model, Authorization & Security Rules
- **Scope:**
  - Extend `firestore.rules` (using `firestore-rules-author` + `firebase-security-rules-auditor` specialist workflow) preserving all 4 Phase 02 `/users/{uid}` rules verbatim.
  - Define composite indexes in `firestore.indexes.json` and update `firebase.json` (`emulators` + `functions` + `hosting` CSP headers).
  - Create backend scaffold (`functions/` or `worker/`), `rbac.ts`, Zod schemas, `audit/log.ts`, and `bootstrap-super-admin.mjs`.
  - Expand `firebase/rules-tests/firestore.rules.test.mjs` covering `anon`, `user`, `editor`, `admin`, and `super_admin` positive & negative matrix (35+ assertions).
- **Exit Criteria:** `firebase-tools` Emulator Suite passes 100% (including all 11 Phase 02 regression tests); specialist rules audit clean; zero client write privilege escalation paths.
- **Rollback:** Revert commit on feature branch; live `cyberelle-security` rules remain untouched until approved deploy.

### M3 — Secure Cloudinary Integration
- **Scope:**
  - Implement backend endpoints (with injectable Cloudinary adapter for zero-secret CI testing):
    - `createMediaUploadTicket` (auth + RBAC + MIME/size/type checks + single-use 10-min ticket + HMAC-SHA1 signature locked to `upload_preset=cyberelle_media`, `folder=cyberelle`, `overwrite=false`).
    - `finalizeMediaUpload` (validates ticket + calls `cloudinary.api.resource()` server-side + enforces real format/dimension/duration + stores `/media/{mediaId}` + audit log).
    - `deleteMediaAsset` (checks `referencedByPostIds` → HTTP 409 if in use; two-phase destroy with `invalidate: true` + `publishing_jobs` retry cleanup).
    - `getMediaUsage` (cached 1h Cloudinary Admin `usage` API proxy for 25-credit free plan monitoring).
  - Add unit tests for signature tampering, expired/replayed ticket rejection, disallowed MIME/size/duration, reference-blocked delete, partial-failure retry, and secret non-leakage.
- **Exit Criteria:** All mocked + Emulator backend media tests pass; static grep confirms zero `CLOUDINARY_API_SECRET` references in client dirs.

### M4 — Administrative Portal Foundation & Authentication (`admin-portal/`)
- **Scope:**
  - Initialize React 19 + TypeScript + Vite + Tailwind CSS v4 (or clean CSS tokens) + Vitest + React Testing Library.
  - Register Firebase Web App (`CYBERELLE Admin Portal`) in `cyberelle-security` (read-safe public Web SDK config only, or env-injected).
  - Build commercial SaaS shell: collapsible RTL/LTR sidebar, top bar with AR/EN switcher, light/dark surface tokens harmonizing with CYBERELLE brand gradient (`#F59E0B → #EC4899 → #8B5CF6` used tastefully for logo/accents, slate/obsidian neutral workspace surfaces), loading skeletons, toast notifications, confirm dialogs, accessible focus rings.
  - Implement Firebase Auth login (Email/Password + Google Sign-In optional, **no public signup route**), protected route guards verifying custom claim `cyberelleRole`, unauthorized screen, inactivity session timeout, and forced sign-out on revocation.
  - Build **Dashboard** (honest KPI counts from Firestore/backend — zero fabricated analytics; explicit empty states when unavailable; Cloudinary credit widget).
- **Exit Criteria:** Portal builds cleanly, passes Vitest auth/route-guard/RTL/LTR/responsive tests, and renders zero console/CSP errors.

### M5 — Content Management & Publishing Workflow
- **Scope:**
  - Backend endpoints for validated state transitions (`draft ↔ in_review → scheduled → published ↔ archived`), post CRUD, slug uniqueness, category CRUD (seeded with the 10 approved bilingual categories), tag CRUD, scheduled-publish cron worker (`runScheduledPublishing`, idempotent), and `admin_activity_logs` recording.
  - Admin Portal screens: **Posts** (paginated table, search, status/category/tag/date filters, bulk-safe confirm actions), **Post Editor** (bilingual AR/EN tabs, structured content blocks — heading, paragraph, list, quote, link, image, video, security warning — plus Markdown sync, SEO metadata, featured toggle, autosave draft, **realistic interactive Mobile Phone Preview** toggling AR/EN & light/dark CYBERELLE themes), **Categories**, and **Tags**.
- **Exit Criteria:** Full lifecycle create → draft → review → schedule → publish → unpublish → archive → restore → safe delete tested in Emulator + Vitest; stored-XSS payloads rejected/escaped cleanly.

### M6 — Media Library & Video Management
- **Scope:**
  - Admin Portal **Media Library** connected to M3 signed upload endpoints: drag-and-drop image/video uploader with real client-side magic-byte inspection + optional downscaling for >16MP images + XHR progress bar + cancellation; searchable/filterable grid/table; metadata drawer (dimensions, MIME, size, duration, `referencedByPostIds`, alt AR/EN editor); reusable **Media Picker modal** embedded directly inside Post Editor; safe-delete dialog showing blocking post links if referenced.
- **Exit Criteria:** Upload, verify, associate, filter, preview, reference-block delete, and unreferenced delete verified in Vitest + Emulator backend tests.

### M7 — Flutter Dynamic Publishing Integration
- **Scope:**
  - Carefully evaluate minimal Flutter dependencies before adding (justify each in PR/report):
    - `cached_network_image` (bounded disk/RAM cache for Cloudinary `f_auto,q_auto` responsive images — avoids unbounded `Image.network` churn).
    - `share_plus` (native share sheet for public posts with title + safe HTTPS link).
    - `video_player` (bounded playback for Cloudinary MP4/WebM with poster frame & play-on-demand — OR fallback to secure HTTPS launch if binary size impact is undesirable; confirm during M7).
  - Implement `mobile/lib/features/publishing/`: models, paginated Firestore repository (`limit(15)` + `startAfterDocument`), `DynamicPostsController`, account-scoped bookmarks (`post_bookmarks_repository.dart`), `PostsFeedScreen`, `PostDetailScreen` (reusing `NexaryxMarkdown` + `LinkLauncher` + all 20 themes + `NexaryxTheme.fontFallback`), and `HomeLatestPostsSection` integrated cleanly on `HomeScreen` + `Posts` entry inside `LearningHubScreen` (preserving all 5 tabs and all 258 lessons).
  - Verify full offline behavior (Firestore 25 MiB persistence + graceful empty/error/retry states), Arabic RTL, English LTR, compact `320×568`, and Guest Mode browsing.
- **Exit Criteria:** Zero analyzer errors/warnings, all 174+ existing tests stay green + new publishing unit/widget/offline/theme/RTL tests pass, Direct APK + Play AAB (`AAB_PROTOBUF_MANIFEST_OK`) + unsigned iOS build cleanly.

### M8 — Notifications, Users/Roles, Activity Logs & Settings
- **Scope:**
  - Backend: `dispatchNotification` (admin-only, explicit trigger, `idempotencyKey` dedup, topic broadcast via FCM HTTP v1 — `posts_ar`, `posts_en`, `security_alerts_ar`, `security_alerts_en`), `setAdminRole` (super_admin-only, cannot demote self/last super_admin, updates custom claim + `/admin_roles/{uid}` + audit log), `platform_settings` read/write endpoints.
  - Admin Portal: **Notifications** (composer, target audience/topic, explicit confirm, delivery history), **Users & Permissions** (super_admin-only role management), **Activity Logs** (filterable immutable audit table), **Settings** (configurable upload caps, publishing defaults, Cloudinary & Firebase status).
  - Flutter: optional `firebase_messaging` wiring (`push_notification_service.dart`) connected to `SecurityNotificationCenterScreen` Controls tab (opt-in topic subscriptions per language/type, never auto-spamming on edits, safe deep-link routing into `PostDetailScreen` respecting Cyber Guardian `AppSecurityGate` lock!).
- **Exit Criteria:** Unauthorized notification/role calls rejected; duplicate `idempotencyKey` prevented; deep link routes safely behind biometric lock when enabled.

### M9 — Security Testing, Performance Optimization & CI/CD
- **Scope:**
  - Add `.github/workflows/admin-portal.yml` & `.github/workflows/firebase-backend.yml` (all third-party Actions SHA-pinned, least-privilege `permissions: contents: read`, zero secrets in PR jobs, `actionlint` + `zizmor` clean).
  - Security regression checks: stored XSS vectors, SSRF/redirect URLs, forged role claims, Cloudinary secret scan (`git grep` + bundle scan of `admin-portal/dist/` and APK/AAB), rate-limiting tests, CSP header validation.
  - Performance checks: Admin Portal bundle splitting (`manualChunks`), lazy routes, Firestore query count audit (zero unpaginated reads), Cloudinary fixed breakpoint URL check (`w_400`/`w_800`/`w_1200`).
  - Full GitHub Actions CI run across **all** workflows (`mobile.yml`, `admin-portal.yml`, `firebase-backend.yml`).
- **Exit Criteria:** 100% green CI across Flutter, Firestore Rules Emulator, Backend, and Admin Portal; zero HIGH/CRITICAL security findings; clean bundle secret scan.

### M10 — Final Verification, Documentation & Owner Handoff
- **Scope:**
  - Author/finalize all 8 required docs:
    1. `PHASE_04_ARCHITECTURE.md`
    2. `PHASE_04_IMPLEMENTATION_REPORT.md`
    3. `PHASE_04_SECURITY_REPORT.md`
    4. `PHASE_04_CLOUDINARY_REPORT.md`
    5. `PHASE_04_FIREBASE_SCHEMA.md`
    6. `PHASE_04_TEST_REPORT.md`
    7. `PHASE_04_DEPLOYMENT_GUIDE.md` (with exact rollback procedures!)
    8. `PHASE_04_ADMIN_GUIDE.md` (AR/EN operational handbook incl. first super-admin bootstrap)
  - Capture real rendered screenshots for **Admin Portal** (desktop + tablet, AR RTL + EN LTR, light/dark, editor + mobile preview, media library) and **Flutter Dynamic Posts** (feed + detail across themes, AR/EN).
  - Deliver complete evidence-based handoff report with CI URLs, artifact digests, and explicit deployment checklist. **Stop before merging to `master` or publishing any release.**

---

## 4. Key Risks & Mitigations

| Risk | Severity | Mitigation |
| --- | :---: | --- |
| Blaze billing requirement for Cloud Functions v2 | High | Present Option A vs Option B before M2; run 100% of M2–M9 on Emulator (\$0); set \$1/\$5 GCP budget alert if Option A approved |
| Cloudinary 25-credit free-plan exhaustion (especially video) | High | Enforce `<= 8 MB` images, `<= 50 MB` / `<= 180s` videos, fixed 3-width transformation URLs (`w_400`/`w_800`/`w_1200`), 1h-cached `usage` monitor with 70%/85% alerts |
| Stored XSS via rich-text editor | Critical | Typed JSON content blocks + sanitized Markdown; zero raw HTML; zero `dangerouslySetInnerHTML`; pure-Flutter `NexaryxMarkdown`; strict Firebase Hosting CSP |
| Privilege escalation / self-assigned admin role | Critical | Custom claim + live `/admin_roles/{uid}.active` check; `allow write: if false` on `admin_roles` for all clients; controlled ADC bootstrap script |
| Breaking Phase 02 user data or Phase 03 onboarding/themes | High | Keep `/users/{uid}/private/{preferences|learning|gamification}` unchanged; add separate `post_bookmarks` doc; keep 5-tab `AppShell` and all 20 themes untouched |
| Binary size growth in Flutter from video/messaging SDKs | Medium | Measure exact APK/AAB/iOS delta in CI during M7/M8; keep `video_player` optional or evaluate native HTTPS player if delta exceeds budget |
| Pre-existing `web/` CI format/sitemap failures | Low | Do not touch `web/`; isolate `admin-portal.yml` and `firebase-backend.yml` |

---

## 5. Required Owner Decisions Before Starting M2

1. **Trusted Backend Choice:** Confirm **Option A (Firebase Cloud Functions v2 — requires Blaze plan with \$1/\$5 budget alert at go-live; \$0 Emulator during dev)** OR **Option B (Keep Spark strictly + Cloudflare Workers Free Tier)**.
2. **Hosting URL for Admin Portal:** Confirm using default `https://cyberelle-security.web.app` OR creating a dedicated Firebase Hosting site (e.g., `cyberelle-admin.web.app`) inside `cyberelle-security`.
3. **Media Caps (protecting Cloudinary 25-credit free pool):** Confirm default caps (`8 MB` image / `25 MP`, `50 MB` video / `180 s` / `1080p`) — adjustable later from Settings.
4. **Video Playback Approach in Flutter:** Confirm `video_player` in-app playback (adds ~small native decoder overhead) vs poster + external/system player (zero extra native binary size).
5. **First Super Admin Email:** Do **not** send passwords or secrets — after M2/M4 approval, you will run `bootstrap-super-admin.mjs` locally with your own ADC session to grant your Firebase Auth account `super_admin`.
