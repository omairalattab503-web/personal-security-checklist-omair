# CYBERELLE — Phase 04 / M9 Performance Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Mode:** Actual measured build/test outputs (zero premature or fabricated benchmarks)  

---

## 1. Admin Portal Bundle Optimization (`admin-portal/dist`)

### Bottleneck Identified
In the M8 baseline, `admin-portal/src/App.tsx` imported all 10 authenticated route pages eagerly and `vite.config.ts` bundled all Firebase SDK modules into a single chunk exceeding Vite's `500 kB` threshold.

### Changes Applied
1. Converted all 10 authenticated route pages (`DashboardPage`, `PostsPage`, `PostEditorPage`, `CategoriesPage`, `TagsPage`, `MediaLibraryPage`, `NotificationsPage`, `UsersRolesPage`, `ActivityLogsPage`, `SettingsPage`) to `React.lazy` + `<Suspense>` (keeping `LoginPage` and `AccessStatePage` eager for instant unauthenticated paint).
2. Split `manualChunks` in `admin-portal/vite.config.ts` into `'react-vendor'`, `'firebase-core'` (`app`, `auth`, `functions`), and `'firebase-firestore'`.
3. Removed unused `admin-portal/src/features/placeholders/MilestonePlaceholderPage.tsx`.

### Measured Before / After (`vite build`)

| Asset / Chunk | M8 Baseline (Before) | M9 Optimized (After) | Delta |
| --- | :---: | :---: | :---: |
| `dist/index.html` | `0.65 kB` (`0.36 kB` gzip) | `0.75 kB` (`0.38 kB` gzip) | `+0.10 kB` |
| `dist/assets/index-*.css` | `37.19 kB` (`7.04 kB` gzip) | `37.43 kB` (`7.09 kB` gzip) | `+0.24 kB` (mobile CSS fix) |
| `dist/assets/react-vendor-*.js` | `50.99 kB` (`18.04 kB` gzip) | `50.99 kB` (`18.04 kB` gzip) | `0` |
| `dist/assets/index-*.js` *(eager entry)* | **`474.64 kB`** (`130.81 kB` gzip) | **`314.80 kB`** (`98.64 kB` gzip) | **`−159.84 kB` (−33.7%)** |
| `dist/assets/firebase-*.js` | **`559.21 kB`** (`168.42 kB` gzip) | Split below | Warning eliminated |
| `dist/assets/firebase-core-*.js` | — | `115.04 kB` (`34.90 kB` gzip) | New split |
| `dist/assets/firebase-firestore-*.js` | — | `444.09 kB` (`133.56 kB` gzip) | New split (`<500 kB`) |
| Lazy route chunks (10 pages) | Bundled into `index` | `5.25 kB` – `44.52 kB` each | On-demand load |
| Vite `>500 kB` chunk warnings | **1 warning** | **0 warnings** | **Eliminated** |
| CI Vite build time (`53336567440`) | — | **`2.50 s`** | Clean |

---

## 2. Firestore Read, Pagination & Quota Efficiency
- **Bounded Aggregations:** `getDashboardStats`, `listMediaLibrary`, and `listNotifications` use Firestore `.count()` aggregations instead of full collection scans.
- **Cursor Pagination:** All lists (`public_posts`, `media`, `notifications`, `admin_activity_logs`) use bounded `limit` + `startAfter` cursor pagination.
- **Index Parity:** All 5 public mobile query shapes on `/public_posts` are backed by explicit composite indexes in `firestore.indexes.json` (`27` total composite indexes across the project).
- **Rate-Limit Buckets:** M9 replaced the O(N) hourly query scan (`notifications.where('dispatchedAt', '>=', oneHourAgo).get()`) with 2 constant-size O(1) document reads inside the atomic transaction (`/notification_rate_limits/platform` and `/notification_rate_limits/admin_<uid>`).
- **Cloudinary Free-Plan Protection (25 credits/month):**
  - Public image delivery locked to exactly 3 breakpoints (`w_400`, `w_800`, `w_1200` with `f_auto,q_auto,c_limit`).
  - Video delivery locked to single poster + stream transform (`w_800` poster, `w_1280` stream).
  - Usage monitor caches Cloudinary Admin API responses in Firestore for **60 minutes**.
  - Note: Real production credit consumption requires live Cloudinary traffic (`BLOCKED BY OWNER ACTION`).

---

## 3. Flutter Mobile Performance & Artifact Sizes
- **Rebuild Isolation:** `NexaryxApp` (`mobile/lib/app.dart`) listens strictly to `ThemeController`; widget tests confirm **0 `MaterialApp` rebuilds** on `DynamicPostsController` and `NotificationController` mutations.
- **Startup Non-Blocking:** `dynamicPostsController.init()` and `notificationController.init()` load local caches immediately and fetch remotely without blocking `runApp`.
- **Lazy Video Loading:** `CyberelleVideoPlayer` creates zero platform video sessions until user tap and guarantees disposal on unmount.
- **Async Cancellation:** `_fetchEpoch` / `_scopeEpoch` prevent wasted state updates and race overwrites from superseded network calls.
- **Release Artifact Sizes (`NEXARYX Mobile` Run `53336897410`, v`1.0.89` / build `189`):**
  - Direct APK (`armeabi-v7a`): **`27.3 MB`**
  - Direct APK (`arm64-v8a`): **`29.5 MB`**
  - Direct APK (`x86_64`): **`30.9 MB`**
  - Direct APK (universal): **`68.1 MB`**
  - Google Play AAB: **`69.4 MB`**
  - Unsigned iOS zip (`CYBERELLE-iOS-unsigned.zip`): **`23,086,494 B` (`23M`)** (uploaded artifact zip: `22,920,195 B`)
- **Test Coverage (LCOV):** **`16,736 / 23,235` lines (`72.0%`)**
- **Unmeasured Live Metrics:** Cold-start milliseconds, frame-drop rates, and live memory profiling on physical Android/iOS hardware remain **`BLOCKED BY OWNER ACTION`** (no physical devices connected in CI).
