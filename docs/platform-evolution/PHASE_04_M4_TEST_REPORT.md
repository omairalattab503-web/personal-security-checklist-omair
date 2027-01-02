# CYBERELLE — Phase 04 / Milestone M4 Test Report
## Automated Unit, Integration, Security, Regression & Visual Verification

- **Branch:** `feat/phase04-dynamic-publishing-admin`
- **Verified Commit:** `7848e852610ec5616b82bc5e0e97ff76806420d6`
- **CI Run — Admin Portal:** [53231485241](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231485241) (**PASS**, `22s`)
- **CI Run — Firebase Backend:** [53231484578](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231484578) (**PASS**, Unit `19s` + Rules/Emulator `49s`)

---

## 1. Admin Portal Automated Test Summary (`vitest run`)

- **Test Files:** `2 passed (2)`
- **Total Tests:** `10 passed (10)` (`0` failed, `0` skipped)
- **Typecheck (`tsc --noEmit`):** `0` errors (`strict: true`)
- **Local Duration:** `4.30s` (`2.42s` test execution)
- **CI Duration:** `1.85s` (`1.28s` test execution)

### Itemized Test Coverage

#### `admin-portal/src/test/auth_and_routes.test.tsx` (7 tests)
1. **Unauthenticated Login & Autofill Semantics:** Verifies `type="email"` + `autocomplete="username"`, `type="password"` + `autocomplete="current-password"`, and **zero** public signup/register links.
2. **Invalid Credentials & Password Toggle:** Verifies Show/Hide password button flips input `type` between `password` and `text`, and `auth/invalid-credential` displays localized error `role="alert"`.
3. **Unverified Email Gate:** Blocks `emailVerified: false` users with dedicated notice and hides dashboard navigation.
4. **Server-Side RBAC Denial:** Rejects authenticated users when `getAdminProfile()` throws `permission-denied`, renders unauthorized screen, and verifies `getDashboardStats()` is never called.
5. **Role-Aware Sidebar & Direct URL 403 Guard:** Verifies `editor` sees editorial sections (Posts, Media) while Governance items (Users & Permissions, Settings, Notifications) are hidden, and direct navigation to `/users-roles` renders a 403 forbidden gate.
6. **Super Admin 9-Section Navigation & Sign-Out Confirmation:** Confirms skip link + all 9 navigation links (`10` anchors total) render for `super_admin`, sign-out opens native `<dialog>` confirmation, and confirming triggers `signOut` once.
7. **Inactivity Warning & Automatic Session Expiration:** Uses fake timers to verify warning banner fires before timeout, auto-signout triggers on expiry, and UI locks to `session_expired`.

#### `admin-portal/src/test/dashboard_i18n_a11y.test.tsx` (3 tests)
8. **Live KPIs, Cloudinary Alerts, AR RTL ↔ EN LTR & Dark ↔ Light:** Confirms initial `lang="ar"` + `dir="rtl"`, displays live user count `42` and Cloudinary `warning` alert (`19.5 / 25`), switches dynamically to `lang="en"` + `dir="ltr"`, and toggles theme (`data-theme`).
9. **Honest Empty States:** Verifies zero counts display explicit empty-state messages for pipeline, recent published posts, and activity logs (no fabricated figures).
10. **XSS Escaping & Error-Retry Banner:** Renders `<script>window.__xss=1</script><img src=x onerror="window.__xss=2">` as inert text (`window.__xss === undefined`, zero injected script nodes), and verifies network/backend failure renders retryable `role="alert"` banner.

---

## 2. Security & Configuration Static Verification

Executed both locally and in GitHub Actions run `53231485241`:
- Result: **`PORTAL_SECURITY_CHECK_OK: zero secrets, zero src XSS sinks, cyberelle-admin target & CSP headers verified.`**
- Verified `admin-portal/dist/` contains zero literals matching `CLOUDINARY_API_SECRET`, `BEGIN PRIVATE KEY`, `ADMIN_PASSWORD`, `service_account`.
- Verified `admin-portal/src/` (excluding `src/test/`) contains zero occurrences of `dangerouslySetInnerHTML`, `innerHTML`, `outerHTML`, `document.write`, `new Function`.
- Verified `firebase.json` (`hosting.target === "admin"`) and `.firebaserc` (`cyberelle-admin` target mapping).
- Verified required security headers (`Content-Security-Policy`, `Strict-Transport-Security`, `X-Frame-Options`, `X-Content-Type-Options`).

---

## 3. M2 / M3 Backend Regression Tests

Because M4 updated `firebase.json` and `.firebaserc`, GitHub Actions automatically ran the full backend regression suite (`CYBERELLE Firebase Backend`, run `53231484578`):

| Suite | Local Result | CI Result (`53231484578`) |
| :--- | :---: | :---: |
| Cloud Functions v2 `tsc` + Unit Tests (`m2` + `m3`) | `15/15` pass (`0` fail) | **`15/15` pass (`0` fail)** |
| Firestore Security Rules Tests (Emulator) | Skipped (no emulator env locally) | **`15/15` pass (`0` fail)** |
| Backend Integration Emulator Tests (`m2` + `m3`) | Skipped (no emulator env locally) | **`7/7` pass (`0` fail)** |
| **Total Backend Tests** | `15` unit verified | **`37/37` pass (`0` fail)** |

Zero regressions were introduced to M2 RBAC, Firestore Security Rules, or M3 Cloudinary signing/verification/deletion logic.

---

## 4. Real Headless Chrome Visual Testing

Rendered 7 actual views via Chrome (`--headless=new`) against a live local Vite server (`127.0.0.1:5179`) using bundled offline fonts and `instaLight` / `instaDark` tokens:

| File | Viewport | Locale / Dir | Theme | Result |
| :--- | :---: | :---: | :---: | :---: |
| `01_login_dark_ar.png` | `1440×900` | AR / RTL | Dark | Verified clean |
| `02_login_light_en.png` | `1440×900` | EN / LTR | Light | Verified clean |
| `03_dashboard_dark_ar.png` | `1440×1360` | AR / RTL | Dark | Verified clean |
| `04_dashboard_light_en.png` | `1440×1360` | EN / LTR | Light | Verified clean |
| `05_dashboard_tablet_ar.png` | `820×1280` | AR / RTL | Dark | Verified clean |
| `06_placeholder_media_en.png` | `1440×900` | EN / LTR | Light | Verified clean |
| `07_unauthorized_ar.png` | `1440×900` | AR / RTL | Dark | Verified clean |

---

## 5. Testing Limitations (Not Performed in M4)

- **Live Production E2E Against Deployed Functions/Hosting:** Not performed because Cloud Functions v2 deploy is `BLOCKED BY BILLING` (Spark plan) and `cyberelle-admin.web.app` awaits explicit owner approval.
- **Mobile Phone (<600px) Physical Device Check:** Tablet (`820×1280`) and desktop (`1440px`) verified in headless Chrome; responsive stacked `@container` table rules are implemented in CSS (`DataTable.tsx`) and ready for physical device QA once deployed.
- **Screen Reader Manual QA (NVDA / VoiceOver):** ARIA semantics, skip links, native `<dialog>`, live regions, and keyboard navigation are implemented and unit-tested; manual assistive-tech walkthrough remains recommended during Phase 05 final audit.
