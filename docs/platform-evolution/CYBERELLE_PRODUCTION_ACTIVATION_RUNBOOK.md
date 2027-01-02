# CYBERELLE — Production Activation Runbook (Phase 04 / M10-B)

**Purpose:** Exact, executable 22-step checklist to transition `cyberelle-security` from **Spark (Free)** to full live production **only after explicit owner authorization**.  
**Current State:** **NOT EXECUTED** — Spark billing remains active, zero live deploys/writes performed.  
**Firebase Project:** `cyberelle-security` (`573531028027`, Firestore `me-central1` Doha)  
**Cloudinary Account:** `un4xuu8y` / signed preset `cyberelle_media`  
**Hosting Target:** `cyberelle-admin` (`firebase.json` target `admin`)  

> [!WARNING]
> Do **not** run any `--apply`, `deploy`, or billing command until you have personally approved upgrading `cyberelle-security` to Blaze and reviewed existing production users/data.

---

## Step-by-Step Activation Sequence

1. **Confirm Repo Baseline & Clean Working Tree**
   ```powershell
   git checkout feat/phase04-dynamic-publishing-admin
   git status
   ```
   Verify HEAD matches verified M10-A code (`2cdf03e` or its approved follow-up docs commit) and all 3 CI workflows are GREEN.

2. **Verify Local Tooling & Owner ADC Authentication**
   ```powershell
   npx -y firebase-tools@14.27.0 login:list
   gcloud auth application-default login
   ```
   Never commit or share service-account JSON keys.

3. **Upgrade `cyberelle-security` to Firebase Blaze Billing** *(Owner Action in Google Cloud Console)*
   - Attach billing account to project `573531028027`.
   - Set **monthly budget alert** (e.g., `$5`, `$15`, `$25`) with email notifications at `50%`, `90%`, `100%`.

4. **Enable Required Google Cloud / Firebase APIs**
   - `cloudfunctions.googleapis.com`
   - `cloudbuild.googleapis.com`
   - `artifactregistry.googleapis.com`
   - `cloudscheduler.googleapis.com`
   - `secretmanager.googleapis.com`
   - `firebaseappcheck.googleapis.com`
   - `fcm.googleapis.com`

5. **Populate Firebase Secret Manager (Cloudinary Credentials)** *(never paste secrets in chat/git)*
   ```powershell
   npx -y firebase-tools@14.27.0 functions:secrets:set CLOUDINARY_API_KEY --project cyberelle-security
   npx -y firebase-tools@14.27.0 functions:secrets:set CLOUDINARY_API_SECRET --project cyberelle-security
   ```

6. **Inspect & Preserve Existing Production Users / Data**
   - Verify existing Auth users (`firebase-tools auth:export --project cyberelle-security`) and confirm `projects/cyberelle-security/databases/(default)` contains no conflicting pre-M9 public posts.
   - Save a timestamped private backup outside the repository.

7. **Run Local Read-Only Preflight Check**
   ```powershell
   npm --prefix functions run build
   npm --prefix admin-portal run build
   node functions/scripts/preflight-production-check.mjs
   ```
   Require output: `PREFLIGHT_OK`.

8. **Verify All Emulator & Rules Tests Locally Before Live Deploy**
   ```powershell
   npx -y firebase-tools@14.27.0 emulators:exec --only firestore,auth --project cyberelle-security "npm --prefix firebase/rules-tests test && npm --prefix functions run test:emulator"
   ```
   Require `18/18` Rules and `22/22` Emulator integration tests passing.

9. **Deploy Firestore Security Rules & Composite Indexes First**
   ```powershell
   npx -y firebase-tools@14.27.0 deploy --only firestore:rules,firestore:indexes --project cyberelle-security
   ```

10. **Wait for All 27 Composite Indexes to Reach `Enabled`**
    - Check Firebase Console → Firestore → Indexes (or `firebase-tools firestore:indexes --project cyberelle-security`).
    - Confirm all 5 `/public_posts` indexes are `READY` before launching mobile dynamic feeds.

11. **Bootstrap First `super_admin` Account**
    - Ensure the owner's Firebase Auth account has **`emailVerified === true`**.
    ```powershell
    node functions/scripts/bootstrap-super-admin.mjs --project cyberelle-security --uid <OWNER_UID> --display-name "م. عمير العطاب"
    ```
    - Owner must sign out and sign back in for custom claim propagation.

12. **Deploy Cloud Functions v2 (Including `scheduledPublishWorker`)**
    ```powershell
    npx -y firebase-tools@14.27.0 deploy --only functions --project cyberelle-security
    ```

13. **Verify Cloud Scheduler Job & IAM**
    - Confirm `scheduledPublishWorker` appears under Cloud Scheduler, runs cleanly on schedule, and logs zero permission errors.

14. **Provision & Deploy Dedicated Admin Portal Hosting (`cyberelle-admin`)**
    ```powershell
    npx -y firebase-tools@14.27.0 hosting:sites:create cyberelle-admin --project cyberelle-security
    npx -y firebase-tools@14.27.0 deploy --only hosting:admin --project cyberelle-security
    ```
    Verify `https://cyberelle-admin.web.app` loads with HSTS, CSP, `X-Frame-Options: DENY`, and `nosniff` headers.

15. **Dry-Run 12 Bilingual Awareness Posts Against Live Firestore**
    ```powershell
    node functions/scripts/publish-text-posts.mjs --project cyberelle-security --fixture functions/fixtures/awareness-posts-12.json --dry-run --check-remote
    ```
    Verify zero errors, 14 tags, 12 text-only posts, and inspect planned skips/creates.

16. **Apply 12 Bilingual Text-Only Awareness Posts (Controlled Owner Write)**
    ```powershell
    node functions/scripts/publish-text-posts.mjs --project cyberelle-security --fixture functions/fixtures/awareness-posts-12.json --apply --confirm CYBERELLE-LIVE-WRITE
    ```
    Confirm all 12 documents exist in `/public_posts` with zero confidential metadata (`authorUid`, `lastReviewNote`, `scheduledAt`, etc. absent).

17. **Verify Live Admin Portal & RBAC Flows**
    - Log into `https://cyberelle-admin.web.app` as `super_admin`.
    - Confirm dashboard stats reflect real Firestore counts (zero `backend_unavailable`).
    - Confirm an unverified or non-admin account is denied access.
    - Check `Activity Logs` records `role.bootstrap_super_admin`.

18. **Verify Live Cloudinary Image & Video Pipeline**
    - Upload 1 test public image + 1 short test video + 1 test private image via the Media Library.
    - Confirm signed ticket, server verification, `deliveryUrls: null` on private asset, signed URL expiration, and reference-blocked deletion.
    - Confirm usage monitor reads real `un4xuu8y` credits.

19. **Configure Apple Developer & APNs Credentials** *(Store Account Required)*
    - Verify Apple Team ID, upload `.p8` APNs Auth Key to Firebase Cloud Messaging, configure iOS provisioning profile for `com.nexaryx.nexaryxSecurity`, and build a signed TestFlight archive.

20. **Execute Live Push & Physical-Device Smoke Tests**
    - Send 1 controlled test notification to an opted-in test device on Android (`arm64-v8a` APK + Play AAB) and iOS (TestFlight).
    - Verify foreground/background/terminated handling, language topic switch (`posts_ar` ↔ `posts_en`), deep-link queueing behind Cyber Guardian lock, video playback, offline sync, and account deletion.

21. **4-Stage App Check Rollout**
    - Stage A: Enable `firebaseappcheck.googleapis.com` in **monitoring mode** (`enforceAppCheck: false`).
    - Stage B: Register Android Play Integrity, iOS App Attest (DeviceCheck fallback), and Portal reCAPTCHA.
    - Stage C: Collect **14 days** of telemetry; confirm `>95%` verified share.
    - Stage D: Enable enforcement progressively on media/notification callables → other callables → Firestore.

22. **Final Release Gate (Phase 05–06)**
    - Only after Steps 1–21 pass: review merge PR from `feat/phase04-dynamic-publishing-admin` into `master`, create signed production release tag, upload Play Store AAB & iOS App Store build, and submit for store review.

---

## Rollback Commands (Emergency Recovery)

- **Rollback Rules:** Redeploy prior approved `firestore.rules` commit via `git show <prev-sha>:firestore.rules > /tmp/firestore.rules` and `firebase deploy --only firestore:rules`.
- **Pause Publishing / Notifications Immediately:** Toggle `publishingEnabled: false` / `notificationsEnabled: false` in Admin Portal **Settings** (takes effect immediately via `/platform_settings/public`).
- **Disable App Check Enforcement:** Flip `enforceAppCheck: false` and redeploy affected callable if unexpected legitimate client drops occur.
- **Pause Scheduled Worker:** Pause `scheduledPublishWorker` in Cloud Scheduler without losing queued posts.
- **Rollback Hosting:** In Firebase Console → Hosting (`cyberelle-admin`) → **Rollback** to previous release.
- **Delete Seeded Posts if Needed:** Archive via Admin Portal (atomically removes from `/public_posts` while preserving audit trail).
