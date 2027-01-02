# CYBERELLE — Platform Evolution
## Phase 04 (M1): Security Design & Threat Model

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Standards Alignment:** OWASP MASVS v2 (Auth, Network, Storage, Platform, Code), OWASP ASVS v4 (Web Admin & API), Firebase Security Best Practices  
**Related Documents:** [PHASE_04_ARCHITECTURE_AUDIT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_ARCHITECTURE_AUDIT.md) · [PHASE_04_DATA_MODEL.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_DATA_MODEL.md) · [PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_CLOUDINARY_INTEGRATION_PLAN.md)

---

## 1. Security Invariants (Non-Negotiable)

1. **Zero Secret Exposure:** `CLOUDINARY_API_SECRET`, Firebase Admin credentials, and service-account keys MUST NEVER appear in Flutter code, React code, `VITE_*` env vars, Git history, CI artifacts, build logs, or chat.
2. **Never Trust Client Claims:** Client-supplied `role`, `uid`, `authorId`, `publishedAt`, `status`, `bytes`, `mimeType`, or `secureUrl` values are treated as **untrusted** until verified server-side.
3. **Strict RBAC + Immediate Revocation:** Every privileged backend operation checks **both** (a) verified Firebase ID Token + `email_verified == true` + custom claim `cyberelleRole` AND (b) live `/admin_roles/{uid}.active == true && role == claim`.
4. **Tier 1 Privacy Isolation Unchanged:** BASIRAH conversations, Gemini API keys, Cyber SOS incident notes, trusted contacts, and local encryption keys remain strictly device-only and are never referenced by publishing or admin services.
5. **Default-Deny Firestore Rules:** Existing Phase 02 `/users/{uid}` rules stay untouched; every new collection defaults to deny and permits only explicit minimal operations.
6. **Zero Raw HTML / Zero Stored XSS:** Structured typed JSON blocks + sanitized Markdown only — no `dangerouslySetInnerHTML`, no `eval`, no WebView rendering of editorial content.
7. **Zero Public Admin Signup:** No registration endpoint or UI exists for creating admin accounts.

---

## 2. STRIDE Threat Model

| ID | Threat | Category | Impact | Mitigation |
| --- | --- | :---: | :---: | --- |
| T-01 | Ordinary user attempts to write/publish posts or assign self `admin`/`super_admin` | Elevation of Privilege | Critical | `allow write: if false` for clients on `admin_roles`, `admin_activity_logs`, `media`, `notifications`, `publishing_jobs`; backend checks verified ID token + custom claim + live `/admin_roles/{uid}.active` |
| T-02 | Revoked admin uses cached ID token (up to 1h TTL) | Broken Access Control | High | Backend checks live `/admin_roles/{uid}.active == true` on every privileged call AND calls `auth.revokeRefreshTokens(uid)` on revocation |
| T-03 | Stored XSS payload injected via post editor into Admin Portal or mobile app | Tampering / Injection | Critical | Strict Zod block schema (no raw HTML), React auto-escaping (no `dangerouslySetInnerHTML`), pure-Flutter `NexaryxMarkdown`, strict Firebase Hosting CSP |
| T-04 | `CLOUDINARY_API_SECRET` leaked via browser bundle or repo | Information Disclosure | Critical | Secret lives solely in Firebase Secret Manager (`defineSecret`) or Worker Secrets; CI secret-scans `admin-portal/dist/` and APK/AAB |
| T-05 | Unsigned/forged upload or replay of upload signature to exhaust 25-credit free pool | DoS / Abuse | High | Preset `cyberelle_media` is **Signed** (`overwrite: false`); backend issues single-use 10-min `media_upload_tickets`, locks signed params, verifies real asset via `cloudinary.api.resource()` |
| T-06 | Malicious executable disguised as `.jpg` or oversized video upload | Tampering / DoS | High | Client magic-byte pre-check + Cloudinary server-side `resource_type`/`format`/`bytes`/`width`/`height`/`duration` verification; reject & destroy immediately if invalid |
| T-07 | Deleting a media asset still referenced by published posts | Integrity / Availability | Medium | Reference check (`referencedByPostIds`) blocks deletion with HTTP `409 Conflict` listing affected posts; two-phase delete with `publishing_jobs` retry cleanup |
| T-08 | Unauthorized mass FCM notification spam or duplicate push storms | Abuse / Repudiation | High | Admin/Super-Admin only backend endpoint; explicit confirmation modal; never auto-triggered on edit; Firestore `idempotencyKey` uniqueness check |
| T-09 | Malicious external link / phishing redirect inside a published post | Spoofing / Tampering | High | URL validation rejects non-`https://` (except `mailto:` where permitted), control chars, and `userInfo`; Flutter opens via `LinkLauncher.openExternal` only |
| T-10 | Unauthenticated enumeration of users, drafts, or audit logs | Information Disclosure | High | `list` denied on `/users`; unpublished/internal `posts` denied by Rules (`status == 'published' && visibility == 'public' && publishedAt <= request.time`); `admin_activity_logs` restricted to `admin`/`super_admin` |
| T-11 | Admin portal brute-force / session hijack | Spoofing | High | Firebase Auth throttling + App Check + `email_verified` gate + inactivity timeout (30 min idle auto-lock/sign-out) + `Cross-Origin-Opener-Policy` + HSTS + CSP |

---

## 3. RBAC Authorization Matrix

4 distinct privilege tiers (zero client-settable roles):

| Capability / Section | `user` (Mobile / Guest) | `editor` | `admin` | `super_admin` |
| --- | :---: | :---: | :---: | :---: |
| Read published & public `posts` (`publishedAt <= now`) | ✅ | ✅ | ✅ | ✅ |
| Read active `categories` & `tags` | ✅ | ✅ | ✅ | ✅ |
| Manage own `/users/{uid}/private/post_bookmarks` | ✅ *(owner only)* | ✅ *(owner only)* | ✅ *(owner only)* | ✅ *(owner only)* |
| View Dashboard KPIs | ❌ | ✅ *(content KPIs)* | ✅ | ✅ |
| Read draft / in_review / scheduled / archived `posts` | ❌ | ✅ | ✅ | ✅ |
| Create & edit `draft` / submit `in_review` posts | ❌ | ✅ | ✅ | ✅ |
| Publish immediately / Schedule / Unpublish / Archive | ❌ | ❌ *(submit for review)* | ✅ | ✅ |
| Delete posts permanently (archived only) | ❌ | ❌ | ✅ *(archived)* | ✅ |
| Manage `categories` & `tags` | ❌ | ❌ *(read only)* | ✅ | ✅ |
| Upload media (signed) & view `media` library | ❌ | ✅ | ✅ | ✅ |
| Delete unreferenced `media` assets | ❌ | ❌ | ✅ | ✅ |
| Compose & dispatch FCM `notifications` | ❌ | ❌ | ✅ | ✅ |
| View `admin_activity_logs` | ❌ | ❌ *(own actions only)* | ✅ | ✅ |
| View aggregate user counts (no PII/list) | ❌ | ❌ | ✅ *(count only)* | ✅ *(count only)* |
| Manage `users-roles` (grant/revoke `editor`/`admin`/`super_admin`) | ❌ | ❌ | ❌ | ✅ |
| Modify `platform_settings` (upload caps, feature flags) | ❌ | ❌ | ❌ | ✅ |

> **Safety Rule on `super_admin` Role Management:** A `super_admin` cannot demote/revoke themselves if they are the last active `super_admin` (enforced atomically inside a Firestore transaction in the backend).

---

## 4. Controlled First Super-Admin Provisioning (Zero Hardcoded Credentials)

1. The project owner creates or signs in once with their personal account inside Firebase Authentication (Email/Password verified, or Google Sign-In) — **never hardcoded in source code or committed**.
2. From a trusted local terminal authenticated via Google Application Default Credentials (`gcloud auth application-default login` — never committing any JSON key), the owner runs:
   ```bash
   node functions/scripts/bootstrap-super-admin.mjs --project cyberelle-security --uid <OWNER_FIREBASE_UID>
   ```
3. The script refuses to run if an active `super_admin` already exists (unless `--force-add` is explicitly passed with confirmation), checks `email_verified === true`, sets custom claim `{ cyberelleRole: 'super_admin' }`, writes `/admin_roles/{uid}`, appends an immutable `admin_activity_logs` entry, and forces token refresh on next sign-in.
4. No password, email, or UID is stored in the repository.

---

## 5. Firestore Security Rules Strategy (M2 Implementation Blueprint)

### Preserved Phase 02 Rules (Untouched)
- `/users/{uid}`, `/users/{uid}/private/preferences`, `/users/{uid}/private/learning`, `/users/{uid}/private/gamification` remain **verbatim** from Phase 02 (zero regression on `11/11` existing tests).

### Helper Functions Added in M2
```javascript
function isVerifiedAuth() {
  return request.auth != null && request.auth.token.email_verified == true;
}
function hasRole(roles) {
  return isVerifiedAuth() &&
         request.auth.token.cyberelleRole is string &&
         request.auth.token.cyberelleRole in roles &&
         exists(/databases/$(database)/documents/admin_roles/$(request.auth.uid)) &&
         get(/databases/$(database)/documents/admin_roles/$(request.auth.uid)).data.active == true &&
         get(/databases/$(database)/documents/admin_roles/$(request.auth.uid)).data.role == request.auth.token.cyberelleRole;
}
function isEditorialStaff() { return hasRole(['editor', 'admin', 'super_admin']); }
function isAdmin()          { return hasRole(['admin', 'super_admin']); }
function isSuperAdmin()     { return hasRole(['super_admin']); }
```

### Collection Access Summary (Client-Side Rules)
| Collection | `get` / `list` | `create` / `update` / `delete` |
| --- | --- | --- |
| `/users/{uid}/private/post_bookmarks` | Owner only (`list: false`) | Owner only (strict schema: `schemaVersion == 1`, `postIds` list `<= 300`, `updatedAt == request.time`) |
| `/posts/{postId}` | Public if `status == 'published' && visibility == 'public' && publishedAt <= request.time`; else `isEditorialStaff()` | **`false` for all clients** (all mutations go through validated backend endpoints enforcing state transitions, slug uniqueness, media refs & audit logs) |
| `/categories/{id}` | Public if `active == true`; else `isEditorialStaff()` | **`false` for all clients** (backend-only) |
| `/tags/{id}` | Public if `active == true`; else `isEditorialStaff()` | **`false` for all clients** (backend-only) |
| `/media/{mediaId}` | `isEditorialStaff()` only (mobile reads public `deliveryUrls` embedded on published `posts`) | **`false` for all clients** (backend-only after Cloudinary verification) |
| `/media_upload_tickets/{id}` | **`false`** | **`false`** (backend-only) |
| `/notifications/{id}` | `isAdmin()` | **`false`** (backend-only) |
| `/admin_roles/{uid}` | Own doc (`isOwner(uid)`) or `isSuperAdmin()` | **`false`** (backend-only) |
| `/admin_activity_logs/{id}` | `isAdmin()` (or own `actorUid` for `editor`) | **`false`** (append-only via backend) |
| `/publishing_jobs/{id}` | `isAdmin()` | **`false`** (backend-only) |
| `/platform_settings/public` | Public read (read-only flags) | **`false`** (backend-only) |
| `/platform_settings/admin` | `isAdmin()` | **`false`** (backend-only) |

> **Why Backend-Only Writes on Editorial Collections?** Routing all editorial writes through the trusted backend guarantees server-enforced state transitions (`draft → in_review → scheduled → published`), strict Zod sanitization, accurate `referencedByPostIds` media tracking, atomic `postCount` updates, guaranteed `admin_activity_logs` audit entries, and zero client race conditions — while keeping client reads ultra-fast and Spark-friendly directly via Firestore.

---

## 6. Content Sanitization & Stored XSS Defense

- **Structured Content Blocks:** Only allowlisted block types (`heading`, `paragraph`, `bullet_list`, `ordered_list`, `quote`, `callout_warning`, `link_card`, `image`, `video`). Unknown block types are rejected by Zod (`strict()`).
- **Links:** Only `https://` (or `mailto:` for approved contact links); reject `javascript:`, `data:`, `vbscript:`, `file:`, `http://` (unless explicitly opted in), control chars, and embedded credentials (`user:pass@`).
- **Media URLs:** Server verifies every `coverUrl` / `imageUrl` / `videoUrl` starts with `https://res.cloudinary.com/un4xuu8y/`.
- **Markdown:** Rendered strictly with React safe components (zero `rehype-raw`, zero `dangerouslySetInnerHTML`) in `admin-portal/` and pure-Flutter `NexaryxMarkdown` in `mobile/` (no WebView).

---

## 7. Firebase Hosting Security Headers (`firebase.json`)

```json
{
  "headers": [
    {
      "source": "**",
      "headers": [
        { "key": "Strict-Transport-Security", "value": "max-age=63072000; includeSubDomains; preload" },
        { "key": "X-Content-Type-Options", "value": "nosniff" },
        { "key": "X-Frame-Options", "value": "DENY" },
        { "key": "Referrer-Policy", "value": "strict-origin-when-cross-origin" },
        { "key": "Permissions-Policy", "value": "camera=(), microphone=(), geolocation=(), payment=()" },
        { "key": "Cross-Origin-Opener-Policy", "value": "same-origin-allow-popups" },
        { "key": "Content-Security-Policy", "value": "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://res.cloudinary.com https://lh3.googleusercontent.com; media-src 'self' blob: https://res.cloudinary.com; connect-src 'self' https://*.googleapis.com https://*.firebaseio.com https://*.cloudfunctions.net https://api.cloudinary.com https://identitytoolkit.googleapis.com https://securetoken.googleapis.com https://firebaseappcheck.googleapis.com; frame-src https://*.firebaseapp.com https://accounts.google.com; frame-ancestors 'none'; base-uri 'self'; form-action 'self';" }
      ]
    }
  ]
}
```
*(Exact `connect-src` / `frame-src` refined during M4 & verified with automated header checks in M9.)*

---

## 8. Rate Limiting, Audit Logging & Redaction

- **Rate Limiting:** Per-UID & per-endpoint sliding-window limiter stored server-side (e.g., max `20` upload tickets / hour per editor, max `5` FCM broadcasts / hour per admin, max `60` write ops / min per staff UID) to protect free-tier quotas.
- **Audit Logging (`admin_activity_logs`):** Records `actorUid`, `actorRole`, `action`, `targetType`, `targetId`, `summary`, `diffKeys` (field names only — **never** full text secrets or tokens), and server `createdAt`.
- **Log Redaction:** Backend error logger strips `authorization`, `cookie`, `api_key`, `api_secret`, `signature`, `password`, and `token` keys before writing any diagnostic output.
- **App Check Roadmap:** Continue in **monitoring mode** through M2–M8; see **Section 9** for exact monitoring-mode limitations and the 4-stage enforcement strategy.

---

## 9. Firebase App Check Monitoring-Mode Limitations & Enforcement Strategy

### Current State (M2 / M3)
- **Mobile SDK wired (monitoring mode):** `mobile/lib/core/firebase/firebase_bootstrap.dart` activates `AndroidPlayIntegrityProvider` (release Android), `AppleAppAttestWithDeviceCheckFallbackProvider` (release iOS), and debug providers strictly behind `!kReleaseMode || kUseAppCheckDebug`.
- **Cloud Functions v2:** All callable endpoints specify `enforceAppCheck: false` while monitoring is active.
- **Pending Owner Enablement:** `firebaseappcheck.googleapis.com` is not yet enabled on `cyberelle-security` (`OWNER ACTION REQUIRED` carried forward from Phase 02).

### Honest Monitoring-Mode Limitations
1. **Unverified requests are NOT blocked.** App Check currently records token presence/validity metrics without rejecting missing, forged, or replayed app tokens.
2. **Primary defenses remain active independently:** Even while App Check is in monitoring mode, every request is protected by Firebase Authentication ID tokens, `email_verified == true`, dual-layer RBAC (`cyberelleRole` claim + live `/admin_roles/{uid}.active`), strict Firestore Security Rules, Zod runtime validation, and per-UID rate limiting.
3. **Direct APK sideloading consideration:** Play Integrity's `MEETS_STRONG_INTEGRITY` verdict rejects non-Play-Store sideloaded Direct APKs. Before enforcement, Play Integrity registration must be calibrated for both Google Play AAB and Direct APK distribution (`--allow-unrecognized-version --no-require-licensed`) or verified on real devices.
4. **Admin Portal web attestation:** Web App Check requires registering a reCAPTCHA Enterprise / v3 site key during M4 before enforcing App Check on browser-callable Admin endpoints.

### 4-Stage Phased Enforcement Rollout
| Stage | Gate / Action | Exit Criterion |
| --- | --- | --- |
| **Stage 1 — Enable & Register** | Enable `firebaseappcheck.googleapis.com`; register Android Play Integrity, iOS App Attest/DeviceCheck (requires Apple Team ID / `.p8` key), and Admin Portal reCAPTCHA site key in **monitoring mode** | All 3 platforms emit valid App Check tokens |
| **Stage 2 — Telemetry Observation** | Collect **14 days** of real-device monitoring metrics across Direct APK, Play AAB, iOS, and Admin Portal | `>= 99%` verified requests; zero unexplained failures on legitimate devices |
| **Stage 3 — Privileged Backend Enforcement** | Flip `enforceAppCheck: true` on high-risk Cloud Functions v2 first (`createMediaUploadTicket`, `finalizeMediaUpload`, `deleteMediaAsset`, `setAdminRole`, `revokeAdminRole`, `updatePlatformSettings`) | Zero false rejections across Admin Portal staff workflow |
| **Stage 4 — Full Platform Enforcement** | Enable App Check enforcement on Cloud Firestore and remaining mobile callables | Verified on real Direct APK, Play AAB, and iOS TestFlight devices |
