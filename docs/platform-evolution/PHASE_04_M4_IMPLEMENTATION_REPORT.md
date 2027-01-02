# CYBERELLE — Phase 04 / Milestone M4 Implementation Report
## Professional Admin Portal Foundation & Authentication

- **Project:** CYBERELLE (`cyberelle-security` / project number `573531028027`)
- **Active Branch:** `feat/phase04-dynamic-publishing-admin`
- **M4 Code & Screenshots Commit:** `7848e852610ec5616b82bc5e0e97ff76806420d6`
- **Base Commit (M3 Tip):** `af253c72ecd32ed6387da2f88890ec9b4ae2c2b5`
- **Firebase Plan:** Spark — Free (`BLOCKED BY BILLING` for Cloud Functions v2 deploy, Secret Manager, and Cloud Scheduler)
- **Dedicated Hosting Target (Configured Only — NOT Deployed):** `cyberelle-admin.web.app` (target `admin`)
- **Scope Status:** **M4 ONLY** — Stopped for project-owner review before M5.

---

## 1. Architecture Overview

The Admin Portal is an independent, decoupled React 19 + TypeScript 5.9 + Vite 7.3 single-page application in `admin-portal/`. It shares **zero** business-logic duplication with the backend and does **not** touch `mobile/`, `web/` (`NEXARYX Studio`), or `master`.

```
admin-portal/ (React 19 + TypeScript strict + Vite 7)
  ├── src/services/portalBackend.ts     ← Decoupled contract (PortalBackend)
  ├── src/services/firebase.ts          ← FirebasePortalBackend (Auth + Firestore read + Callable Functions)
  ├── src/app/AuthContext.tsx           ← Server-verified staff auth + 30 min idle timeout (2 min warning)
  ├── src/app/ThemeContext.tsx          ← instaLight / instaDark persistence + system color-scheme sync
  ├── src/app/navigation.ts             ← 9 approved sections aligned 1:1 with M2 RBAC matrix
  ├── src/app/AdminLayout.tsx           ← Responsive RTL/LTR shell, drawer, idle warning, sign-out dialog
  ├── src/design-system/                ← Exact CYBERELLE tokens, 16 offline TTFs, Logo SVG, Dialog, Table, Toast
  ├── src/i18n/                         ← Full Arabic (RTL) & English (LTR) dictionaries
  └── src/features/
      ├── auth/LoginPage.tsx            ← Email/password sign-in, password reset, zero public signup
      ├── auth/UnauthorizedPage.tsx     ← Email unverified, 403 unauthorized, session expired states
      ├── dashboard/DashboardPage.tsx   ← Live Firestore KPIs, pipeline breakdown, Cloudinary usage, logs
      └── placeholders/MilestonePlaceholderPage.tsx  ← Honest M5–M8 foundation views
```

### Reused M2 / M3 Cloud Functions v2 & Read-Only Queries
No backend code was duplicated or modified in M4. `FirebasePortalBackend` consumes existing M2/M3 contracts directly:
- `getAdminProfile()` (`onCall`, `me-central1`): Authoritative server-side RBAC verification after forced `getIdToken(true)`.
- `getDashboardStats()` (`onCall`, `me-central1`): Aggregated user/post/media/taxonomy counts and recent `/admin_activity_logs` (Admin+ only).
- `getCloudinaryUsage()` (`onCall`, `me-central1`): Cached Cloudinary Free Plan credits, storage, bandwidth, transformations, and alert level (`ok` / `warning` / `critical`).
- Read-only Firestore query on `/posts`: `where('status', '==', 'published')`, `where('visibility', '==', 'public')`, `orderBy('publishedAt', 'desc')`, `limit(5)` — strictly aligned with `firestore.rules`.
- Zero direct browser writes to protected Firestore collections.
- Local Emulator Suite support via `VITE_USE_FIREBASE_EMULATOR=true` (`auth: 9099`, `firestore: 8080`, `functions: 5001`).

---

## 2. Production Build Output (`vite build`)

Verified locally and in CI (`53231485241`):

| Artifact | Raw Size | Gzip Size |
| :--- | :---: | :---: |
| `dist/index.html` | `0.65 kB` | `0.36 kB` |
| `dist/assets/index-BywfxNvT.css` | `21.72 kB` | `4.61 kB` |
| `dist/assets/react-vendor-D5nMFuYB.js` | `50.04 kB` | `17.67 kB` |
| `dist/assets/index-BLoZRTXK.js` | `278.20 kB` | `86.04 kB` |
| `dist/assets/firebase-DT59JIeD.js` | `559.21 kB` | `168.42 kB` |

Note: `sourcemap: false` is enforced in `admin-portal/vite.config.ts`. Rollup emits an informational chunk-size notice for the `firebase` vendor chunk (`559.21 kB` raw / `168.42 kB` gzipped), which is cleanly isolated for long-term browser caching.

---

## 3. Complete Navigation & Milestone Scope Boundaries

All 9 approved sections are wired in `navigation.ts` and guarded by `RoleGate`:

| # | Route | Section | Allowed Roles | M4 Status |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `/` | Dashboard | `editor`, `admin`, `super_admin` | **Live** (real backend/Firestore stats, empty/error states) |
| 2 | `/posts` | Posts | `editor`, `admin`, `super_admin` | Honest placeholder (**M5**) |
| 3 | `/categories` | Categories | `editor`, `admin`, `super_admin` | Honest placeholder (**M5**) |
| 4 | `/tags` | Tags | `editor`, `admin`, `super_admin` | Honest placeholder (**M5**) |
| 5 | `/media` | Media Library | `editor`, `admin`, `super_admin` | Honest placeholder (**M6**) |
| 6 | `/notifications` | Notifications | `admin`, `super_admin` | Honest placeholder (**M8**) |
| 7 | `/users-roles` | Users & Permissions | `super_admin` | Honest placeholder (**M8**) |
| 8 | `/activity-logs` | Activity Logs | `admin`, `super_admin` | Honest placeholder (**M8**) |
| 9 | `/settings` | Settings | `super_admin` | Honest placeholder (**M8**) |

No M5–M8 editing, upload, notification-broadcast, or role-mutation workflows were prematurely implemented.

---

## 4. Dedicated Firebase Hosting Configuration (`cyberelle-admin.web.app`)

Configured cleanly in version control without provisioning or deploying live infrastructure:
- `.firebaserc` maps hosting target `admin` → `["cyberelle-admin"]` under project `cyberelle-security`.
- `firebase.json` configures `"target": "admin"`, `"public": "admin-portal/dist"`, SPA rewrite (`** → /index.html`), and hardened security headers (see `PHASE_04_M4_SECURITY_REPORT.md`).

### Future Provisioning, Deployment & Rollback Procedure (Owner Approval Required)
Do **not** execute until Blaze billing / Hosting approval is granted:
1. Create the dedicated Hosting site (one-time):
   ```powershell
   npx -y firebase-tools@16.0.1 hosting:sites:create cyberelle-admin --project cyberelle-security
   ```
2. Verify target mapping matches `.firebaserc`:
   ```powershell
   npx -y firebase-tools@16.0.1 target:apply hosting admin cyberelle-admin --project cyberelle-security
   ```
3. Build with public Firebase Web SDK environment variables (copied from `.env.example`; never commit `.env`):
   ```powershell
   npm --prefix admin-portal ci
   npm --prefix admin-portal run build
   ```
4. Deploy **only** the `admin` Hosting target:
   ```powershell
   npx -y firebase-tools@16.0.1 deploy --only hosting:admin --project cyberelle-security
   ```
5. Add `cyberelle-admin.web.app` to Firebase Authentication → Authorized Domains (and verify `CORS` / App Check domain registration).
6. **Rollback:** In Firebase Console → Hosting → `cyberelle-admin` → Release History, select the previous release and click **Rollback** (or run `firebase hosting:clone` from a verified channel/version).

---

## 5. Changed-Files Inventory (`7848e85`)

62 files changed (`9,152` insertions, `0` deletions in existing code):
- **Modified:** `.firebaserc`, `firebase.json`
- **CI Workflow:** `.github/workflows/admin-portal.yml`
- **Portal Config:** `admin-portal/{.env.example,.gitignore,index.html,package.json,package-lock.json,tsconfig.json,vite.config.ts,vitest.config.ts}`
- **Bundled Offline Assets:** `admin-portal/public/favicon.webp`, `admin-portal/public/fonts/` (16 TTFs: `Alexandria` ×4, `IBMPlexSansArabic` ×4, `Inter` ×5, `Tajawal` ×2, `JetBrainsMono-Variable` ×1)
- **App Core & Services:** `admin-portal/src/{main.tsx,App.tsx,vite-env.d.ts}`, `src/app/{AdminLayout.tsx,AuthContext.tsx,ThemeContext.tsx,navigation.ts}`, `src/services/{firebase.ts,portalBackend.ts}`
- **Design System:** `admin-portal/src/design-system/{tokens.css,global.css,CyberelleLogo.tsx,ConfirmDialog.tsx,DataTable.tsx,States.tsx,ToastRegion.tsx}`
- **Localization:** `admin-portal/src/i18n/{ar.ts,en.ts,I18nContext.tsx}`
- **Features:** `admin-portal/src/features/{auth/LoginPage.tsx,auth/UnauthorizedPage.tsx,dashboard/DashboardPage.tsx,placeholders/MilestonePlaceholderPage.tsx}`
- **Tests:** `admin-portal/src/test/{setup.ts,mockBackend.ts,auth_and_routes.test.tsx,dashboard_i18n_a11y.test.tsx}`
- **Visual Verification:** `docs/platform-evolution/screenshots/phase04-m4/` (7 PNG screenshots)

---

## 6. CI/CD & Safety Verification

- **CYBERELLE Admin Portal CI:** [Run 53231485241](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231485241) — **PASS** (`22s`)
- **CYBERELLE Firebase Backend CI:** [Run 53231484578](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231484578) — **PASS** (Unit `19s`, Rules + Emulator `49s`)
- **Untouched:** `mobile/`, `web/`, `master`, `mobile-v1.0.53`, and live Spark project `cyberelle-security` (zero deploys, zero billing changes).

---

## 7. Remaining Limitations & `BLOCKED BY BILLING`

| Item | Status | Notes |
| :--- | :--- | :--- |
| Cloud Functions v2 deploy (`getAdminProfile`, `getDashboardStats`, `getCloudinaryUsage`, etc.) | **BLOCKED BY BILLING** | Requires Blaze plan; tested via Emulator Suite in CI |
| Secret Manager (`CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`) | **BLOCKED BY BILLING** | Never placed in frontend or repo |
| Live `cyberelle-admin.web.app` Hosting site creation & deploy | **Awaiting Owner Approval** | Config & rollback runbook ready in repo |
| Live Firebase Web App registration (`VITE_FIREBASE_API_KEY` / `VITE_FIREBASE_APP_ID`) | **Owner Action Required** | Needed before production build/deploy |
| App Check enforcement on Web | **Monitoring Only / Deferred** | Pending live Hosting & Blaze verification |
