# CYBERELLE — Phase 04 / M9 Security Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Firebase Project:** `cyberelle-security` (Spark — Free; zero live deploys, zero live broadcasts)  
**Standards Reference:** STRIDE (M1), OWASP MASVS v2, OWASP ASVS v4  

---

## 1. Critical Review Findings — Resolution Proofs

### Finding A — Notification Rate Limiting (Reconciled & Atomically Enforced)
- **Root Cause (M8):** `dispatchNotificationService` previously queried recent `notifications` outside `db.runTransaction(...)`, creating a race window where concurrent admins could bypass `maxNotificationsPerHour`. Additionally, M1's `5/hr` default in `RATE_LIMIT_RULES.sendNotification` was unused while M8 documented a `20/hr` platform cap.
- **Reconciled Effective Policy (`functions/src/services/rateLimit.ts`):**
  - `NOTIFICATION_DEFAULT_PLATFORM_HOURLY_LIMIT = 5` (matches M1 default).
  - `NOTIFICATION_HARD_PLATFORM_HOURLY_CAP = 20` (super_admin configurable platform range `1–20`).
  - `NOTIFICATION_PER_ADMIN_HOURLY_CAP = 5` (per-admin rolling 60-minute cap, enforced independently even when platform limit is raised to `20`).
  - Effective per-admin cap = `Math.min(platformLimit, 5)`.
- **Atomic Enforcement (`functions/src/notifications/service.ts`):**
  - Inside the **same** `db.runTransaction(...)` that checks/claims `/notification_idempotency/{hash}` and sets `status: 'queued'`, the transaction reads and updates two durable rolling 60-minute buckets:
    - `/notification_rate_limits/platform`
    - `/notification_rate_limits/admin_<actor.uid>`
  - Idempotent duplicate replays return early **without** consuming quota.
  - `retryNotificationDispatchService` now atomically claims failed/partial records (`status -> 'queued'`) inside `db.runTransaction(...)`, preventing concurrent double-sends.
  - Both `/notification_idempotency` and `/notification_rate_limits` have explicit `allow read, write: if false;` rules (even `super_admin` cannot read or mutate them from a client).
- **Verified Evidence (`functions/test/m9_security_integration.emulator.test.ts`):**
  - 4 concurrent admins racing against `maxNotificationsPerHour: 2`: **strictly 2 fulfilled, 2 rejected (`resource-exhausted`)**, `fcm.sent.length === 2`.
  - Replay of winning admin's idempotency key: `duplicate: true`, `fcm.sent.length` unchanged.
  - Admin 1 hits per-admin `5/hr` cap at 11:01 (inside 60m rolling window from 10:59) even with platform cap at `20`; Admin 2 succeeds on 6th platform-wide dispatch; Admin 1 succeeds again after `+61 min`.
  - Concurrent dual-admin retry on a `partial_failure`: **strictly 1 fulfilled, 1 rejected**, failed topic sent exactly once.

### Finding B — Scheduled Post Visibility Boundary (`/public_posts` Projection)
- **Root Cause (M8):** Raw `/posts/{postId}` was publicly readable with `publishedAt is timestamp` enforced on `get` (not `<= request.time`) and omitted on `list` due to Firestore's static query analyzer constraint.
- **Architectural Remediation:**
  - **Raw `/posts/{postId}`:** Strictly restricted to `isEditorialStaff()` for both `get` and `list`; all client writes denied.
  - **Dedicated `/public_posts/{postId}`:** Sanitized projection maintained exclusively by trusted Admin SDK transactions (`syncPublicPostProjectionInTx` / `syncPublicPostProjectionInBatch`) across `updatePostService`, `transitionPostStatusService`, `restorePostVersionService`, `deletePostService`, and `runScheduledPublishingService`.
  - **Projection Invariant:** Written **only** when `status === 'published' && visibility === 'public' && publishedAt instanceof Timestamp && publishedAt.toMillis() <= nowMs`. Otherwise (draft, in_review, scheduled, archived, internal, missing/future timestamp), `/public_posts/{postId}` is atomically **deleted**.
  - **Rules Defense-in-Depth (`firestore.rules`):** `allow get` on `/public_posts/{postId}` strictly checks `status == 'published' && visibility == 'public' && ('publishedAt' in resource.data) && resource.data.publishedAt is timestamp && resource.data.publishedAt <= request.time` (plus `isEditorialStaff()`). `allow list` checks `status == 'published' && visibility == 'public'` (static analyzer constraint documented; mitigated by Admin SDK projection invariant).
  - **Zero Confidential Metadata:** `/public_posts/{postId}` excludes `authorUid`, `updatedByUid`, `lastReviewNote`, `notificationSentAt`, `scheduledAt`, and `currentVersion`.
  - **Mobile Boundary:** `FirestorePublishingRepository` strictly queries `.collection('public_posts')` (never `.collection('posts')`), verified by a static source test in `phase04_m7_publishing_test.dart`, while keeping `PublishedPost.tryFromMap` secondary client validation active.
  - **Notification Guard:** `assertValidTargetPost` rejects linking notifications to any post where `publishedAt > nowMs`.
- **7-Vector Proof Matrix:**
  1. Direct `get` of future-dated `/public_posts/{id}` → **DENIED** (`firestore.rules.test.mjs`).
  2. Filtered `list` of `/public_posts` → **ALLOWED**; unfiltered `list` → **DENIED**.
  3. Boundary `scheduledAt - 1ms` → **NOT published** / absent from `/public_posts`.
  4. Timezone offset ISO (`2027-06-01T15:00:00+03:00`) → normalized to `12:00:00Z` UTC (fixed Zod `{ offset: true }`).
  5. Delayed scheduler (`scheduledAt + 4 min`) → absent before run, published atomically with `publishedAt <= nowMs` after run; second run idempotent.
  6. Malformed `/public_posts/{id}` (`publishedAt: null`, string timestamp, `status: 'scheduled'`, `visibility: 'internal'`) → **DENIED** on direct `get`.
  7. Known future post ID in `/posts` or `/public_posts` → **DENIED** to anonymous & normal users.

---

## 2. 20-Point STRIDE / OWASP Security Verification Matrix

| # | Check | Result | Verification Evidence |
| :---: | --- | :---: | --- |
| 1 | Authentication bypass attempts | **PASS** | `requireActiveRole` rejects missing auth (`unauthenticated`); Rules deny anon on all private/staff collections |
| 2 | Privilege escalation | **PASS** | Rules block `role`/`isAdmin`/`permissions` on `/users`; zero client writes on `/admin_roles` even for `super_admin` |
| 3 | Unauthorized admin access | **PASS** | Unverified email, normal users, and editors blocked from admin+ callables & routes (`m2`, `m8`, `auth_and_routes.test.tsx`) |
| 4 | Revoked admin access | **PASS** | Dual-layer RBAC checks live `/admin_roles/{uid}.active === true` + `revokeRefreshTokens(uid)`; concurrent last-2 `super_admin` race preserves 1 active |
| 5 | Cross-user data access | **PASS** | Owner isolation verified on `/users`, `preferences`, `learning`, `gamification`, `post_bookmarks` + local storage scopes |
| 6 | Unauthorized Firestore reads/writes | **PASS** | `18/18` Rules tests PASS; root default-deny; `/posts` staff-only; `/public_posts` read-only |
| 7 | Stored XSS & unsafe content | **PASS** | Zod rejects `<script>`, `onclick=`, `javascript:`, raw HTML; zero `dangerouslySetInnerHTML`/`innerHTML`/`eval` in `admin-portal/src`; pure-Flutter rendering |
| 8 | Malicious URL injection | **PASS** | `safeHttpsUrlSchema` rejects `http:`, `javascript:`, `data:`, `vbscript:`, credentials, control chars |
| 9 | Cloudinary upload signature manipulation | **PASS** | Constant-time `timingSafeEqual` SHA-1 verification (`m3_cloudinary_unit.test.ts` + Emulator) |
| 10 | Upload ticket replay | **PASS** | Single-use 10-min ticket, server-locked `expectedPublicId` + `overwrite: 'false'`, transactional consume (`m3` + `m6` Emulator) |
| 11 | MIME spoofing | **PASS** | Server verifies authoritative Cloudinary `format` vs declared MIME; rejects & destroys mismatch (`m3` Emulator) |
| 12 | Oversized media | **PASS** | Hard caps enforced server-side (10 MB / 25 MP image; 100 MB / 1080p / 300s video); destroys violating uploads |
| 13 | Unauthorized private media access | **PASS** | `deliveryUrls: null` on private serialization; Free-Plan `private_download_url` with `+15m` `expires_at`; staff-only callable |
| 14 | Deletion of referenced media | **PASS** | Cross-checked reference guard blocks delete (`failed-precondition`) until referencing posts are removed (`m3`, `m6`, `m9` Emulator) |
| 15 | Notification replay / duplicate dispatch | **PASS** | SHA-256 `/notification_idempotency/{hash}` + atomic retry claim prevent duplicate sends (`m8`, `m9` Emulator) |
| 16 | Notification spam / rate-limit bypass | **PASS** | Atomic dual-scope rolling 60m Firestore transaction buckets (`m9` Emulator concurrent 4-admin race) |
| 17 | Sensitive data exposure in logs | **PASS** | `redactSensitiveData` strips `password`, `secret`, `token`, `api_key`, `authorization`, `signature`, `private_key` |
| 18 | Secret leakage in source & build artifacts | **PASS** | Zero matches in `functions/src`, `admin-portal/src`, `admin-portal/dist`, `mobile/lib` (`PORTAL_SECURITY_CHECK_OK`) |
| 19 | Direct access to protected Portal routes | **PASS** | `RoleGate` + server-side `getAdminProfile()` + 30-min idle lock (`auth_and_routes.test.tsx`) |
| 20 | Deep-link manipulation | **PASS** | `parseCyberelleNotificationRoute` strict allowlist (`cyberelle://inbox\|posts\|alerts\|announcements/<safeId>`); fails closed to `inbox`; queued while Cyber Guardian locked |

---

## 3. Firestore Rules Auditor Summary
- **Tool/Role:** `firestore-rules-author` subagent + `firebase-security-rules-auditor` checklist.
- **Score:** **4 / 5** (Zero critical, zero major, zero moderate findings).
- **2 Documented Minor Notes:**
  1. `/public_posts` `allow list` cannot include `publishedAt is timestamp` due to Firestore's static query analyzer; mitigated by atomic Admin SDK projection invariant + emulator proofs.
  2. Pre-existing Phase 02 list/map fields in `/users/{uid}/private/*` enforce container size limits (plus Firestore's 1 MiB ceiling) but lack per-element CEL iteration; documented as a future server-authoritative hardening option.

---

## 4. Tier 1 Privacy & Remaining Live Risks
- **Tier 1 Isolation Confirmed:** Zero `firebase_messaging` or `features/publishing/` imports in `lib/features/basirah`, `lib/features/protection`, or `lib/core/security`.
- **App Check Status:** Monitoring mode (`enforceAppCheck: false`); enforcement rollout awaits **14 days** of real-device telemetry after enabling `firebaseappcheck.googleapis.com` (`BLOCKED BY OWNER ACTION`).
- **Live Services Not Exercised:** Production FCM push delivery, live Cloudinary Admin API calls, and live deployed rules/functions are **`BLOCKED BY OWNER ACTION`** (Spark plan & no production secrets).
