# CYBERELLE — Phase 04 / M9 Final Readiness Report

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Overall Readiness Verdict:** **READY WITH OWNER-ACTION CONDITIONS** *(for controlled M10 production activation)*  

---

## 1. Definition-of-Done Checklist

| Criterion | Status | Evidence |
| --- | :---: | --- |
| Full repository & architecture audit completed first | **PASS** | [PHASE_04_M9_AUDIT_REPORT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M9_AUDIT_REPORT.md) committed before code edits (`1e51764`) |
| **Finding A** (Notification Rate Limiting) resolved & tested | **PASS** | Atomic dual-scope rolling 60m buckets + retry claim + M1/M8 reconciliation proven in Emulator |
| **Finding B** (Scheduled Post Visibility) resolved & tested | **PASS** | Dedicated `/public_posts` projection + staff-only `/posts` + `publishedAt <= request.time` on `get` + 5 indexes + 7-vector proofs |
| Critical & high-severity findings resolved | **PASS** | Zero unresolved critical, high, or moderate findings |
| 20-point STRIDE/OWASP verification passed | **PASS** | [PHASE_04_M9_SECURITY_REPORT.md](file:///e:/personal-security-checklist-omair/docs/platform-evolution/PHASE_04_M9_SECURITY_REPORT.md) |
| Firestore Rules tests passed | **PASS** | `18/18` locally & in CI (`53336567477` + `53336897410`) |
| Backend Emulator integration tests passed | **PASS** | `20/20` locally & in CI (`53336567477`) |
| Admin Portal typecheck, Vitest, build & security scan passed | **PASS** | `0` TS errors, `26/26` Vitest, `index-*.js` `−33.7%`, `PORTAL_SECURITY_CHECK_OK` (`53336567440`) |
| Flutter analyze, tests, coverage, APK, AAB & unsigned iOS passed | **PASS** | `0` errors/warnings, `198` tests passed, `72.0%` LCOV, `AAB_PROTOBUF_MANIFEST_OK`, iOS zip verified (`53336897410`) |
| Visual inspection complete (Portal + Mobile, AR/EN, responsive) | **PASS** | 11 Portal PNGs (incl. CDP `390×844` `{ inner: 390, scroll: 390 }`) + 6 updated Mobile PNGs (zero truncation) |
| All 7 required M9 reports generated | **PASS** | Complete under `docs/platform-evolution/PHASE_04_M9_*.md` |
| No production deployment, billing change, or release mutation | **PASS** | `cyberelle-security` remains on **Spark (Free)**; `origin/master` (`936b7fb`) & `mobile-v1.0.53` untouched; Release job **SKIPPED** |

---

## 2. Production Blockers & Ordered Owner Actions for M10 (`BLOCKED BY OWNER ACTION`)

These items cannot be completed without explicit owner authorization, billing activation, or external credentials:

1. **Upgrade `cyberelle-security` to Blaze Billing** *(with budget alert configured)* — required for Cloud Functions v2, scheduled `scheduledPublishWorker`, and Secret Manager.
2. **Populate Firebase Secret Manager:** `CLOUDINARY_API_KEY` and `CLOUDINARY_API_SECRET` (for cloud `un4xuu8y`, signed preset `cyberelle_media`).
3. **Bootstrap First `super_admin`:** Run `functions/scripts/bootstrap-super-admin.mjs --project cyberelle-security --uid <OWNER_UID>` locally from trusted ADC terminal (never commit keys).
4. **Deploy Reviewed Backend & Hosting Targets in Order:**
   - `firebase deploy --only firestore:rules,firestore:indexes --project cyberelle-security` *(note: wait for all 27 composite indexes to show `Enabled`)*
   - `firebase deploy --only functions --project cyberelle-security`
   - Provision dedicated Hosting site `cyberelle-admin` and run `firebase deploy --only hosting:admin --project cyberelle-security`
5. **Configure Apple Push & Signing Credentials:** Apple Developer Team ID, `.p8` APNs auth key (uploaded to Firebase Cloud Messaging), iOS provisioning profile for `com.nexaryx.nexaryxSecurity`, and TestFlight build verification.
6. **Physical Device Smoke Testing (Android Direct APK, Play AAB, iOS TestFlight):** Verify live FCM pushes, deep links across locked/unlocked states, video playback codecs, cold-start timing, offline sync, and account deletion.
7. **Enable & Monitor App Check (`firebaseappcheck.googleapis.com`):** Collect **14 days** of monitoring telemetry across Android Play Integrity, iOS App Attest/DeviceCheck, and Admin Portal reCAPTCHA before flipping `enforceAppCheck: true`.
8. **Optional Backfill Check:** Because live Firestore previously used raw `/posts` only in Emulator/pre-M10 state, verify zero legacy pre-M9 public posts exist before switching mobile clients in production.

---

## 3. Residual Accepted Risks
- **Firestore `list` Query Analyzer:** `/public_posts` `allow list` validates `status == 'published' && visibility == 'public'` without `publishedAt <= request.time`; mitigated by atomic Admin SDK projection guaranteeing only past-published public documents ever exist in `/public_posts`.
- **Phase 02 Client-Writable Gamification:** `/users/{uid}/private/gamification` bounds `totalXp` (`0..1000000`) and container sizes; full server-authoritative XP verification is deferred beyond Phase 04.
- **GitHub Actions Node 20 Notice:** `actions/setup-java@v4` emits a deprecation notice (running on Node 24); migrate to `setup-java@v5` SHA in a future CI maintenance PR.

---

## 4. Recommended Next Milestone
**Phase 04 / Milestone M10 — Controlled Production Activation & Release Gate** (explicitly **NOT started**; awaiting project-owner review and authorization of the checklist above).

*(M9 stops cleanly here at the approved completion boundary.)*
