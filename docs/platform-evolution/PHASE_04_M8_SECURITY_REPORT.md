# CYBERELLE — Phase 04 / M8 Security Report

**Scope:** Phase 04 / M8 — Notifications, Governance, Audit Logging & Remediated Security Regressions  
**Firebase Plan:** Spark (Free) — no live rules, functions, or secrets deployed.

---

## 1. Security Findings Remediated in M8

| ID | Issue | Remediation | Verification |
| --- | --- | --- | --- |
| **M8-SEC-01** | Confidential editorial metadata (`lastReviewNote`, `authorUid`, `updatedByUid`, `notificationSentAt`) stored directly on publicly readable `/posts/{postId}` | Moved all 4 fields into staff-only `/posts/{postId}/editorial/meta`. Public `get` requires `'publishedAt' in resource.data && resource.data.publishedAt is timestamp`. | `m8_governance.emulator.test.ts` + `firestore.rules.test.mjs` (`18/18` PASS) |
| **M8-SEC-02** | Cloudinary signed upload ticket could be replayed to upload arbitrary orphaned `public_id`s | Server generates unique `expectedPublicId` (`cyberelle_<24 hex>`) locked inside `signedParams` with `overwrite: 'false'`; `finalizeMediaUpload` rejects mismatched `publicId`. | `m3_cloudinary.emulator.test.ts` + `m6_media_library.emulator.test.ts` (`15/15` Emulator PASS) |
| **M8-SEC-03** | Static `res.cloudinary.com/.../authenticated/s--...--/` URLs do not auto-expire on Cloudinary Free Plan | `getPrivateMediaUrl` now defaults to `mode: 'expiring_download'` returning Free-Plan `private_download_url` with cryptographic `expires_at` (`+15 min`) and `timestamp <= expires_at`. Zero `apiSecret` leakage. | `m8_governance_unit.test.ts` + `m3` / `m6` Emulator tests |
| **M8-SEC-04** | Self-revocation of active `super_admin` & race condition with last 2 `super_admin`s | Added pre-transaction self-revocation block (`targetUid === actor.uid`) + verified concurrent mutual revocation via `Promise.allSettled` leaves exactly 1 active `super_admin`. | `m8_governance.emulator.test.ts` (PASS) |

---

## 2. Authorization & Data-Isolation Verification

1. **Dual-Layer RBAC (Backend + Rules):**
   - Verified email (`email_verified == true`) + custom claim `cyberelleRole` + live active `/admin_roles/{uid}`.
   - Direct client writes denied (`allow create, update, delete: if false;`) on `/posts`, `/posts/{id}/editorial`, `/posts/{id}/versions`, `/categories`, `/tags`, `/media`, `/media_upload_tickets`, `/notifications`, `/public_notifications`, `/admin_roles`, `/admin_activity_logs`, `/publishing_jobs`, and `/platform_settings`.
2. **Notification Privacy Boundary:**
   - Public FCM topics carry **zero** PII, emails, UIDs, gender flags, API keys, BASIRAH data, Cyber SOS notes, trusted contacts, or private media URLs.
   - `/public_notifications/{id}` projects strictly sanitized bilingual display fields and `published == true`.
   - Unpublished/draft/internal posts cannot be linked to notifications (`failed-precondition`).
   - Hourly rate limit (`maxNotificationsPerHour`, hard cap 20) + atomic SHA-256 idempotency deduplication (`/notification_idempotency/{hash}`) prevent abuse and repeat broadcasts.
3. **Mobile Deep-Link & Lock Safety:**
   - `parseCyberelleNotificationRoute` enforces a strict allowlist: `cyberelle://inbox` and `cyberelle://posts|alerts|announcements/<safeId>` (`^[A-Za-z0-9_-]{1,128}$`). Rejects `http://`, `https://`, `javascript:`, `../`, unknown hosts, and malformed IDs (fails closed to `inbox`).
   - Referenced posts are re-validated as `published` + `public` before pushing `PostDetailScreen`.
   - Incoming notification taps stay queued (`pendingRoute`) and foreground banners stay hidden whenever `AppSecurityGateScope.isLocked == true`.
4. **Tier 1 Static Import Boundary:**
   - Automated test confirms **zero** `firebase_messaging` imports exist in `lib/features/basirah`, `lib/features/protection`, or `lib/core/security`.
5. **Audit Log Confidentiality & Redaction:**
   - `listActivityLogs` enforces editor-own-only (`actorUid === actor.uid`; requesting another actor throws `permission-denied`).
   - Sensitive key patterns (`password`, `secret`, `token`, `api_key`, `signature`, etc.) are stripped/redacted before persistence and on read.
6. **App Check Monitoring-Mode Limitations:**
   - Firebase App Check remains in **monitoring mode** (`enforceAppCheck: false` on callables) while live physical-device Play Integrity (Android) and App Attest / DeviceCheck (iOS) attestation checks are pending. Enforcement rollout is documented in [PHASE_04_M8_NOTIFICATION_ARCHITECTURE.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M8_NOTIFICATION_ARCHITECTURE.md).
7. **Known Limitation — `posts` `list` Query Analyzer:**
   - Firestore's static query analyzer rejects `resource.data.publishedAt is timestamp` on `list` queries (even when `orderBy('publishedAt')` is present). `allow get` enforces `publishedAt is timestamp`, while `allow list` enforces `status == 'published' && visibility == 'public'` with all writes strictly restricted to Admin SDK backend functions that always stamp `publishedAt`.

---

## 3. Supply-Chain & Artifact Policy Verification
- `NEXARYX Mobile` Run `53330976962`:
  - **`AAB_PROTOBUF_MANIFEST_OK: REQUEST_INSTALL_PACKAGES absent, package ID verified.`**
  - Release signing certificate SHA-256 preserved: `7C:9F:93:B0:7B:B4:B1:95:9A:C1:D2:CF:E1:9E:CF:23:E8:43:C0:20:9A:4A:A9:EA:71:0E:92:53:69:76:EF:DA`.
  - Release workflow job (`Publish Signed GitHub Release`) stayed **skipped**.
- Mocked FCM/Cloudinary tests are explicitly **not** represented as proof of live push delivery or live Cloudinary production traffic.
