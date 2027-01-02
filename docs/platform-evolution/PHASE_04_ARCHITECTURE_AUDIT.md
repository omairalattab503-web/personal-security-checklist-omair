# CYBERELLE — Platform Evolution
## Phase 04 (M1): Complete Architectural Audit

**Audit Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin` (branched cleanly from `feat/phase03-personalized-onboarding` @ `5d310300c11323e20cef376f9af7b9de52335ba3`)  
**Scope:** **M1 Read-Only Audit & Technical Design** — zero application code, security rules, Firebase configuration, billing plans, or production releases were modified.  
**Related Documents:**
- [PHASE_04_IMPLEMENTATION_PLAN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_IMPLEMENTATION_PLAN.md)
- [PHASE_04_SECURITY_DESIGN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_SECURITY_DESIGN.md)
- [PHASE_04_DATA_MODEL.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_DATA_MODEL.md)
- [PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md)

---

## 1. Verified Baseline & Preservation Contract

| Area | Verified State |
| --- | --- |
| Active Phase 04 Branch | `feat/phase04-dynamic-publishing-admin` (from `5d310300c11323e20cef376f9af7b9de52335ba3`) |
| Latest Code Verification (CI Run [`53222476007`](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53222476007)) | Code commit `5203ed64fefe7b8ea6304e3edb5951c3d4c39af2` · `0` analyzer errors, `0` warnings · **`174 / 174` Flutter tests** · **`14,895 / 19,805` (`75.2%`) LCOV** · **`11 / 11` Firestore Emulator Rules tests** |
| Android Build / Play Manifest | `1.0.77` (`2177`), `com.nexaryx.nexaryx_security`, `AAB_PROTOBUF_MANIFEST_OK` (no `REQUEST_INSTALL_PACKAGES`), Direct APK retains self-update, signing cert unchanged |
| iOS Build | `1.0.77` (`177`), `com.nexaryx.nexaryxSecurity`, unsigned `Runner.app` (`55.8 MB`), privacy veil & OAuth injection verified |
| Untouched Refs / Release | `master` / `origin/master` (`936b7fb913304df6a7981aedccaf2cef10e7f2a7`) · `feat/phase02-firebase-auth` (`6c7f72a`) · `feat/phase03-personalized-onboarding` (`5d31030`) · Latest public release **`mobile-v1.0.53`** |
| Brand & Content Preserved | Official CYBERELLE name/logo/icon/gradient, **20 themes** (`8` Light / `12` Dark), **49 `CyberelleAssets` + 2 youth WebP portraits**, **258 checklist lessons**, **6 learning pathways**, **9 stories**, **5 guides**, **BASIRAH AI**, **Cyber Guardian**, Arabic RTL / English LTR |

---

## 2. Repository Structure & Existing Components Inventory

```text
personal-security-checklist-omair/
├── mobile/                     # Flutter Android + iOS app (CYBERELLE)
│   ├── lib/
│   │   ├── core/               # assets, firebase, l10n, presentation, security, theme, utils, widgets
│   │   ├── data/               # bundle_models, story_models, update_manifest, user_state, repositories
│   │   ├── features/           # account, articles, auth, basirah, biometric, checklists,
│   │   │                       # gamification, home, learning, onboarding, protection,
│   │   │                       # settings, shell, splash, stories, sync, threat_intel
│   │   └── state/              # app_controller, update_controller
│   ├── scripts/                # configure_android.py, configure_ios.py, collect_threat_drafts.py
│   └── firebase/               # google-services.json, GoogleService-Info.plist (client configs)
├── firebase/
│   └── rules-tests/            # Node test suite (@firebase/rules-unit-testing ^5.0.0)
├── web/                        # Qwik City site + flat-file NEXARYX Studio admin (VPS Docker)
│   ├── admin/                  # server.mjs, account.mjs, catalog.mjs, editor.mjs, storage.mjs
│   └── public/admin/           # static HTML/JS/CSS for Studio
├── docker/                     # Dockerfile, studio.yml, deploy.sh (unrelated to Firebase)
├── .github/workflows/          # ci.yml, mobile.yml, studio.yml, threat-intel-drafts.yml, etc.
├── firebase.json               # firestore + auth + emulators (no functions/hosting block yet)
├── .firebaserc                 # default: cyberelle-security
├── firestore.rules             # 369-line Phase 02 rules (4 fixed per-user docs, default-deny)
└── firestore.indexes.json      # currently empty: {"indexes": [], "fieldOverrides": []}
```

### Reusable Flutter Assets & Services
| Component | Path | How Phase 04 Reuses It |
| --- | --- | --- |
| State Management Pattern | `ChangeNotifier` + `ListenableBuilder` | `DynamicPostsController` follows exact existing convention (no Provider/Riverpod/Bloc added) |
| Navigation Shell | [app_shell.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/shell/app_shell.dart) | Keeps all 5 tabs intact; surfaces dynamic posts inside `HomeScreen` + `LearningHubScreen` and pushed detail routes |
| Learning Hub | [learning_hub_screen.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/learning/learning_hub_screen.dart) | Adds `Posts` entry/sub-view cleanly without removing the 258 lessons, 6 pathways, 9 stories, or 5 guides |
| Markdown Renderer | [nexaryx_markdown.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/widgets/nexaryx_markdown.dart) | Pure-Flutter Markdown renderer supporting headings, lists, quotes, code, tables, links, and `==gold/blue/green/rose:==` tone spans — zero WebView XSS risk |
| Safe URL Launcher | [link_launcher.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/utils/link_launcher.dart) | Enforces `https://` / `http://` / `mailto:` validation, length cap (`2048`), control-char rejection |
| Design System & 20 Themes | `core/theme/nexaryx_theme.dart`, `cyberelle_theme_registry.dart` | Dynamic post screens inherit active `NexaryxPalette`, `CyberelleSurfaceTokens`, and `NexaryxTheme.fontFallback` automatically |
| Adaptive Visuals | `core/presentation/visual_presentation_resolver.dart` | Empty states & headers adapt seamlessly across youth, feminine, and neutral themes |
| Account Isolation | `features/account/account_scope_manager.dart` | Scopes post favorites/bookmarks per UID (`acct_<sha256_12(uid)>_`) and Guest Mode |
| Notification Inbox UI | [security_notification_center_screen.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/threat_intel/security_notification_center_screen.dart) | Already has 3-tab Inbox / Controls / Personalize architecture — extend cleanly to surface published post/alert notifications |
| Hardened HTTP Pattern | [threat_content_service.dart](file:///e:/personal-security-checklist-omair/mobile/lib/features/threat_intel/threat_content_service.dart) | Host allowlist, `followRedirects = false`, bounded response size, ETag caching — reuse design pattern for any direct media/metadata fetch |
| Firebase Bootstrap | [firebase_bootstrap.dart](file:///e:/personal-security-checklist-omair/mobile/lib/core/firebase/firebase_bootstrap.dart) | Already initializes `FirebaseCore`, `AppCheck` (monitoring mode), `Emulator` toggle, and **25 MiB Firestore offline persistence** |

### Existing Flutter Dependencies (`mobile/pubspec.yaml`)
- Firebase stack (pinned & iOS/Android verified): `firebase_core ^4.15.2`, `firebase_auth ^6.7.1`, `cloud_firestore ^6.10.2`, `firebase_app_check ^0.4.9`, `google_sign_in ^7.2.0` (`messagingSenderId: 573531028027` already present).
- Core: `shared_preferences ^2.3.2`, `url_launcher ^6.3.1`, `http ^1.2.2`, `crypto ^3.0.6`, `local_auth ^2.3.0`, `flutter_secure_storage ^9.2.4`, `image_picker ^1.1.2`, `cryptography ^2.7.0`.
- **Not yet present (evaluate in M7/M8):** `cached_network_image` (or lightweight bounded HTTP/disk image cache), `firebase_messaging`, `video_player` (or safe external HTTPS/in-app preview), `share_plus`.
- **Android Network Security (`configure_android.py`):** `usesCleartextTraffic="false"` + `<base-config cleartextTrafficPermitted="false">` with system trust anchors — `https://res.cloudinary.com` works out of the box over TLS without weakening `network_security_config.xml`.

---

## 3. Existing Firebase Infrastructure Audit (Live Read-Only Verification)

Verified via `npx -y firebase-tools@16.0.1`:

| Resource | Live State | Phase 04 Impact |
| --- | --- | --- |
| Firebase Projects on Account | `aqliya-app` (`989103078055`), **`cyberelle-security` (`573531028027`)**, `gen-lang-client-0266210677` (`437909980765`) | Reuse **`cyberelle-security`** exclusively; never touch other projects |
| Billing Plan | **Spark (Free)** — no billing account linked | Must decide **Option A (Blaze for Cloud Functions v2)** vs **Option B (Spark + Cloudflare Workers)** before M2/M3 |
| Android App | `1:573531028027:android:dcac020901b9062f223a1e` (`com.nexaryx.nexaryx_security`) | Ready; release SHA-1 & SHA-256 registered |
| iOS App | `1:573531028027:ios:07a328a0647ca599223a1e` (`com.nexaryx.nexaryxSecurity`) | Ready; `GIDClientID` & `REVERSED_CLIENT_ID` configured |
| **Web App (Admin Portal)** | **NOT REGISTERED** | Must register Firebase Web App (`CYBERELLE Admin Portal`) in M4 |
| Default Hosting Site | `cyberelle-security` (`https://cyberelle-security.web.app`) — exists, unused | Ready for hosting `admin-portal/` dist (Spark includes 10 GiB storage + 360 MB/day transfer) |
| Firestore Database | `(default)` · **`STANDARD`** · `FIRESTORE_NATIVE` · **`me-central1` (Doha)** | Live; Phase 02 rules deployed; **0 composite indexes** currently defined |
| Auth Providers | `anonymous: false`, `emailPassword: true`, `googleSignIn` configured | Ready; **no custom claims or admin roles exist yet** |
| Cloud Functions | **None (`functions/` directory absent)** | Missing trusted server layer (see Section 6) |
| App Check API | `firebaseappcheck.googleapis.com` **not yet enabled** (`OWNER ACTION REQUIRED` from Phase 02) | Must be enabled before enforcing App Check; monitoring mode first |
| FCM (Cloud Messaging) | Sender ID `573531028027` active; **no client/server integration yet** | Free on both Spark & Blaze plans; requires APNs `.p8` key for iOS push |

---

## 4. Existing Web / Admin Portal Audit (`web/` & `NEXARYX Studio`)

Direct inspection of [ADMIN.md](file:///e:/personal-security-checklist-omair/ADMIN.md), [web/package.json](file:///e:/personal-security-checklist-omair/web/package.json), [web/admin/server.mjs](file:///e:/personal-security-checklist-omair/web/admin/server.mjs), and [.github/workflows/studio.yml](file:///e:/personal-security-checklist-omair/.github/workflows/studio.yml) establishes:

- **What `web/` actually is:** A Qwik City (`@builder.io/qwik ^1.20.4`) documentation website paired with a **standalone single-admin VPS Studio** (`node admin/server.mjs`, port `5180`).
- **Why `web/admin/` MUST NOT be mutated into the Phase 04 Admin Portal:**
  1. Uses **flat-file JSON** (`content.json`, `auth.json`, `views.json`) in a local Docker volume (`/data`) — incompatible with Cloud Firestore multi-role publishing.
  2. Uses **local filesystem WebP conversion** (`sharp`) with a 32 MB backup ceiling — incompatible with Cloudinary signed media management.
  3. Uses a **single shared password + TOTP** file secret (`docker/admin-password.txt`) with in-memory `Map` sessions — zero Firebase Authentication, zero RBAC (`editor`/`admin`/`super_admin`), zero Firestore Security Rules integration.
  4. Directly couples edits to static website HTML overrides & sitemap generation deployed to a VPS via GHCR/SSH.
- **Architectural Decision:** **Leave `web/`, `docker/`, and `studio.yml` completely untouched.** Create a clean, independent **React + TypeScript + Vite** Admin Portal under **`admin-portal/`**, deployed via **Firebase Hosting** (`cyberelle-security.web.app` or a dedicated Hosting site `cyberelle-admin` inside the same project).
- **Reusable Ideas from Studio:** Bilingual AR/EN TipTap/Markdown editing ergonomics, autosave UX, strict CSP/no-store headers, and explicit publish-confirmation dialogs.

---

## 5. Existing GitHub Actions CI/CD Audit

| Workflow | Purpose | Phase 04 Impact |
| --- | --- | --- |
| `.github/workflows/mobile.yml` | Flutter analyze, tests + coverage, Emulator Rules (`firebase/rules-tests`), Phase 01 & 03 screenshots, Direct APK + Play AAB + unsigned iOS | **Keep untouched** (add Phase 04 Flutter tests automatically picked up by `flutter test`) |
| `.github/workflows/studio.yml` | Qwik website + VPS Docker Studio CI/CD | **Keep untouched** |
| `.github/workflows/ci.yml` | Web lint/typecheck + `actionlint` + `zizmor` workflow review | **Keep untouched** (note: `web/` has pre-existing format/sitemap issues outside mobile scope) |
| `.github/workflows/threat-intel-drafts.yml` | Scheduled draft collection from official feeds (never auto-publishes) | **Keep untouched** (can later feed editorial drafts into Admin Portal) |
| *(New in M9)* `.github/workflows/admin-portal.yml` | Lint, TypeScript check, Vitest unit/component tests, Vite build, CSP check for `admin-portal/` | Isolated path trigger `admin-portal/**` |
| *(New in M2/M9)* `.github/workflows/firebase-backend.yml` | TypeScript build, unit tests, Emulator integration & RBAC Firestore Rules tests for `functions/` + `firebase/rules-tests/` | Isolated path trigger `functions/**`, `firestore.rules`, `firestore.indexes.json`, `firebase/rules-tests/**` |

---

## 6. Gap Analysis & Critical Backend Decision Gate

### Missing Components Required for Phase 04
1. **Trusted Server Layer** (required for Cloudinary API Secret signing, asset verification & destruction, RBAC custom-claim management, scheduled publishing, FCM dispatch, server-maintained counters, and immutable audit logs).
2. **Firebase Web App Registration** + Firebase Hosting config (`hosting` block + security headers/CSP in `firebase.json`).
3. **Extended Firestore Schema & Composite Indexes** (`posts`, `categories`, `tags`, `media`, `media_upload_tickets`, `notifications`, `admin_roles`, `admin_activity_logs`, `publishing_jobs`, `platform_settings`, and per-user `post_bookmarks`).
4. **RBAC-Extended `firestore.rules`** preserving all 4 Phase 02 `/users/{uid}` rules verbatim.
5. **Independent Admin Portal (`admin-portal/`)** — React + TypeScript + Vite SPA with all 9 navigation sections and live mobile preview.
6. **Flutter Dynamic Publishing Module (`mobile/lib/features/publishing/`)** — models, repository, `DynamicPostsController`, feed/detail/category/favorites UI, offline caching, video playback, share support, and FCM listener/deep-link router.

### Critical Architectural Decision — Trusted Backend (Requires Owner Choice)

Verified official **2026/2027 Firebase Spark Plan** constraint: **Cloud Functions cannot be deployed on Spark** — Google requires upgrading to the **Blaze (pay-as-you-go)** plan (which still includes a generous no-cost monthly quota of **2 million invocations, 400,000 GB-sec, and 3 Cloud Scheduler jobs**, with billing budget alerts configurable at \$1 / \$5).

| Criterion | **Option A: Firebase Cloud Functions v2 (Recommended)** | **Option B: Cloudflare Workers (Strict Spark / Zero Billing Card)** |
| --- | --- | --- |
| Firebase Plan | Requires **Blaze** (stays inside \$0 free quota at CYBERELLE's scale) | Keeps **Spark** (zero credit card linked to GCP/Firebase) |
| Location & Architecture | Native `functions/` inside this repo (Node.js 22/24 TypeScript, `me-central1` or nearest region) | Separate `worker/` deployment on Cloudflare Workers Free (`100k req/day`, Cron Triggers) |
| Auth & Secret Management | Native `firebase-admin` token verification + `defineSecret` (Firebase Secret Manager) | Manual Google JWKS RS256 ID-token verification + Service Account JWT minting for Firestore REST / FCM HTTP v1 + `wrangler secret` |
| Scheduled Publishing | Native Cloud Scheduler (`onSchedule`) + atomic Firestore Admin SDK batch writes | Cloudflare Cron Trigger calling Firestore REST API |
| Local & CI Testing | Single **Firebase Emulator Suite** (`auth`, `firestore`, `functions`) — **\$0, zero billing needed during M2–M10** | Dual emulation (Miniflare + Firebase Emulator) |
| Long-Term Maintenance | Lowest — single vendor, official Firebase SDK, native App Check verification | Medium-high — cross-vendor glue, manual REST pagination/transactions |
| Recommendation | **Strongly Recommended** (with \$1/\$5 GCP budget alert; develop/test 100% on Emulators until approved go-live) | Viable fallback if linking a billing card to Google Cloud is strictly prohibited |

---

## 7. Target System Architecture

```mermaid
flowchart LR
    Admin["Admin Portal\nReact + TypeScript + Vite\n(Firebase Hosting)"]
    Mobile["CYBERELLE Mobile\nFlutter Android & iOS\n(20 Themes Preserved)"]

    subgraph Firebase["Firebase Project: cyberelle-security (me-central1)"]
        Auth["Firebase Auth\n+ Custom Claims RBAC"]
        AppCheck["App Check\n(Monitoring → Enforced)"]
        FS["Cloud Firestore\n(me-central1 Standard)\nDefault-Deny Rules"]
        Backend["Trusted Backend\n(Option A: Cloud Functions v2\nOption B: CF Workers)"]
        FCM["Firebase Cloud\nMessaging (Free)"]
    end

    Cloudinary["Cloudinary Free Plan\nCloud: un4xuu8y\nPreset: cyberelle_media (Signed)"]

    Admin -->|"Sign In / ID Token"| Auth
    Admin -->|"App Check"| AppCheck
    Admin -->|"Read/Draft (RBAC)"| FS
    Admin -->|"HTTPS Calls + ID Token\n(Sign, Verify, Publish, Delete, Roles)"| Backend

    Mobile -->|"Guest / User Auth"| Auth
    Mobile -->|"Read Published Posts\n(Paginated, Cached)"| FS
    Mobile -->|"Bookmarks (Owner-Only)"| FS
    FCM -->|"Push Alerts + Deep Link"| Mobile

    Backend -->|"Verify ID Token + Role\nPrivileged Admin Writes"| FS
    Backend -->|"API Secret Signing\nVerify & Destroy Assets"| Cloudinary
    Backend -->|"Topic/Targeted Push"| FCM
    Admin -->|"Direct Signed Upload\n(No Secret in Browser)"| Cloudinary
    Cloudinary -->|"Optimized CDN Delivery\nf_auto,q_auto"| Mobile
    Cloudinary -->|"Thumbnails & Previews"| Admin
```

---

## 8. Confirmed Cloudinary & Hosting Constraints

- **Cloudinary Free Plan (`un4xuu8y`, preset `cyberelle_media`):** `25 credits/month` shared across managed storage (`1 GB` = 1 credit), image/asset bandwidth (`1 GB` = 1 credit), and transformations (`1,000` = 1 credit). Soft limits warn before throttling — no surprise charges.
- **Firebase Hosting (Spark & Blaze):** `10 GiB` storage, `360 MB/day` transfer (~`10.8 GB/month`) — more than ample for the Admin Portal SPA serving a small editorial team.
- **Cloud Firestore (Spark & Blaze Free Quota):** `50,000 reads/day`, `20,000 writes/day`, `20,000 deletes/day`, `1 GiB` stored, `10 GiB/month` egress.
- **FCM:** Unlimited free push delivery on both Spark and Blaze.

---

## 9. M1 Audit Sign-Off

No application code, `firestore.rules`, `firestore.indexes.json`, `firebase.json`, `pubspec.yaml`, or production resources were altered during M1. Ready for owner review of the 5 M1 design documents and decision on **Option A (Blaze Cloud Functions v2)** vs **Option B (Spark + Cloudflare Workers)** before starting M2.
