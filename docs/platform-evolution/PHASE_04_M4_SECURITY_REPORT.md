# CYBERELLE — Phase 04 / Milestone M4 Security Report
## Admin Portal Security Controls, Authorization & Hardening

- **Commit Verified:** `7848e852610ec5616b82bc5e0e97ff76806420d6`
- **CI Security Gate:** `PORTAL_SECURITY_CHECK_OK` ([Run 53231485241](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231485241))
- **Backend Regression Gate:** `37/37` tests passed ([Run 53231484578](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53231484578))

---

## 1. Authentication & Session Security Controls

| Control | Implementation | Verification |
| :--- | :--- | :--- |
| **Sign-in method** | Firebase Email/Password only (`signInWithEmailAndPassword`) via `FirebasePortalBackend` | `auth_and_routes.test.tsx` |
| **No public registration** | Zero signup links, forms, or client calls to `createUserWithEmailAndPassword`; accounts provisioned strictly by Super Admin | Automated DOM assertion + code audit |
| **Mandatory email verification** | `AuthContext.tsx` blocks `emailVerified === false` before calling backend staff APIs and displays `AccessStatePage` (`email_unverified`) | Unit test passing |
| **Server-side RBAC check** | Forces `getIdToken(true)` then calls Cloud Function v2 `getAdminProfile()`. Client never trusts localStorage or UI role state | Unit test confirms `statsSpy` is **never** called when `getAdminProfile()` throws |
| **Password reset** | Uses `sendPasswordResetEmail()` with neutral error handling (`invalidCredentials` / `networkAuthError`) to avoid user enumeration | Implemented in `LoginPage.tsx` |
| **Inactivity session expiration** | **30 min** idle timeout (`DEFAULT_IDLE_TIMEOUT_MS = 1_800_000`) with **2 min** warning banner (`DEFAULT_WARNING_BEFORE_MS = 120_000`). Activity listeners (`pointerdown`, `keydown`, `focus`, `scroll`) reset timers; expiry calls `backend.signOut()` and locks UI even if sign-out fails | Fake-timer Vitest test passing |
| **Sign-out confirmation** | Native `<dialog>` (`ConfirmDialog.tsx`) with `autoFocus` on safe Cancel button | Vitest test passing |

---

## 2. Authorization & Data-Access Boundaries

- **9-Section RBAC Navigation (`navigation.ts`):** Aligned 1:1 with `PHASE_04_SECURITY_DESIGN.md`:
  - `editor`, `admin`, `super_admin`: Dashboard, Posts, Categories, Tags, Media Library.
  - `admin`, `super_admin`: Notifications, Activity Logs.
  - `super_admin`: Users & Permissions, Settings.
- **Direct URL Escalation Guard (`RoleGate` in `App.tsx`):** Navigating directly to `/users-roles`, `/settings`, `/notifications`, or `/activity-logs` without the required backend-verified role renders an explicit `403` blocked state instead of the route. Verified by Vitest (`editor` navigating to `/users-roles`).
- **Sensitive Dashboard Widgets:** `DashboardPage.tsx` only invokes `getCloudinaryUsage()` and renders `/admin_activity_logs` and total `usersCount` for `admin` / `super_admin`.
- **Zero Direct Protected Writes:** The browser portal performs **only** one direct Firestore read query (`/posts` where `status == 'published'` && `visibility == 'public'`, matching `firestore.rules`). All privileged data and actions go through authenticated Cloud Functions v2.

---

## 3. XSS, DOM Sink & HTTP Header Hardening

### Client-Side XSS Protection
- Zero unsafe DOM sinks exist in `admin-portal/src/` (excluding `src/test/`). Automated CI scans for:
  - `dangerouslySetInnerHTML` — **0 occurrences**
  - `innerHTML` — **0 occurrences**
  - `outerHTML` — **0 occurrences**
  - `document.write` — **0 occurrences**
  - `new Function` — **0 occurrences**
- **False-positive CI refinement:** Initial local scan flagged ReactDOM's internal `case "dangerouslySetInnerHTML":` inside compiled `dist/assets/index-*.js`. The workflow was refined to scan `admin-portal/src/` for XSS sinks and `admin-portal/dist/` for backend secret literals, accurately protecting both layers without masking real findings.
- Untrusted payload rendering tested in Vitest with `<script>window.__xss=1</script><img src=x onerror="window.__xss=2">`: rendered purely as escaped text, `window.__xss === undefined`.

### Firebase Hosting Security Headers (`firebase.json`)
Verified present and enforced by CI (`PORTAL_SECURITY_CHECK_OK`):

| Header | Configured Value |
| :--- | :--- |
| `Strict-Transport-Security` | `max-age=63072000; includeSubDomains; preload` |
| `X-Content-Type-Options` | `nosniff` |
| `X-Frame-Options` | `DENY` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` |
| `Permissions-Policy` | `camera=(), microphone=(), geolocation=(), payment=()` |
| `Cross-Origin-Opener-Policy` | `same-origin-allow-popups` |
| `Content-Security-Policy` | `default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://res.cloudinary.com https://lh3.googleusercontent.com; media-src 'self' blob: https://res.cloudinary.com; connect-src 'self' https://*.googleapis.com https://*.firebaseio.com https://*.cloudfunctions.net https://api.cloudinary.com https://identitytoolkit.googleapis.com https://securetoken.googleapis.com https://firebaseappcheck.googleapis.com; frame-src https://*.firebaseapp.com https://accounts.google.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self';` |

Note: `script-src 'self'` disallows inline scripts and `eval`. All fonts are bundled locally in `admin-portal/public/fonts/`, so zero third-party font CDNs (`fonts.googleapis.com`) are required.

---

## 4. Secrets Hygiene & CI Supply-Chain Security

- **Frontend Bundle Secret Scan (`admin-portal/dist/`):** Verified zero literals for `CLOUDINARY_API_SECRET`, `BEGIN PRIVATE KEY`, `ADMIN_PASSWORD`, `service_account`.
- **Public Config Only:** `admin-portal/src/services/firebase.ts` reads only public Firebase Web SDK `VITE_FIREBASE_*` values and Emulator toggles; `.env` is excluded by `admin-portal/.gitignore`.
- **Source Maps Disabled:** `build.sourcemap: false` in `vite.config.ts`.
- **GitHub Actions Supply Chain (`.github/workflows/admin-portal.yml`):**
  - `permissions: contents: read` (least privilege)
  - `persist-credentials: false` on checkout
  - Third-party actions pinned to full immutable 40-char commit SHAs:
    - `actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1` (`v7.0.1`)
    - `actions/setup-node@949feb2413d6458794dcd2491c4babbbce0c15c1` (`v7.1.0`)
  - Deterministic lockfile install via `npm ci --no-audit --no-fund`.

---

## 5. Remaining Limitations & Deferred Hardening

1. **Firebase App Check Enforcement:** Monitoring-only strategy remains documented in `PHASE_04_SECURITY_DESIGN.md` Section 9. Web reCAPTCHA Enterprise / App Check token integration should be configured after `cyberelle-admin.web.app` is provisioned and tested in monitoring mode before switching to enforce.
2. **Backend Deployment (`BLOCKED BY BILLING`):** Live Cloud Functions v2, Secret Manager keys, and updated `firestore.rules` / `firestore.indexes.json` have **not** been deployed to `cyberelle-security` while on the Spark plan.
3. **Live Hosting Penetration / Header Smoke Check:** Must be executed against `https://cyberelle-admin.web.app` after owner-approved Hosting deployment.
4. **MFA / TOTP Enrollment:** Recommended enhancement before granting live `super_admin` production access to non-owner staff accounts.
5. **Minor Note on `style-src 'unsafe-inline'`:** Currently required for dynamic React inline styles (e.g., proportional progress bar widths, Lucide SVG spacing). Scripts remain strictly locked to `script-src 'self'`.
