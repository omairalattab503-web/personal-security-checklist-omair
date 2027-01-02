# CYBERELLE — Phase 04 / M8 Notification Architecture

**Project:** CYBERELLE (`nexaryx_security`)  
**Firebase Project:** `cyberelle-security` (Project Number `573531028027`, Region `me-central1` Doha)  
**Billing Plan:** **Spark (Free)** — live Cloud Functions v2, Secret Manager, and live FCM dispatches remain **BLOCKED BY BILLING** until owner-approved Blaze activation.  
**Branch:** `feat/phase04-dynamic-publishing-admin`

---

## 1. End-to-End Architecture

```mermaid
flowchart LR
  Admin["Admin Portal\n(React + TS + Vite)"] -->|"HTTPS Callable\ndispatchNotification"| Fn["Cloud Functions v2\n(me-central1)"]
  Fn -->|"1. Dual-Layer RBAC\n2. Kill-Switch & Rate Limit\n3. Atomic Idempotency"| FS[("Cloud Firestore\nnotifications/\nnotification_idempotency/\npublic_notifications/")]
  Fn -->|"FcmTransport\n(Mock in Emulator;\nAdmin SDK in Prod)"| FCM["Firebase Cloud Messaging\n(HTTP v1 Topics)"]
  FCM -->|"Public Non-PII\nTopic Push"| Mobile["CYBERELLE Mobile\n(Android & iOS)"]
  Mobile -->|"Read-only\npublished == true"| FS
  Mobile -->|"Strict Allowlist +\nCyber Guardian Gate"| Dest["PostDetailScreen /\nNotificationInboxScreen"]
```

---

## 2. Approved Public Topic Matrix

FCM topics are **public distribution channels**, never authorization boundaries. No personal data, emails, UIDs, gender fields, API keys, BASIRAH history, Cyber SOS notes, trusted contacts, or private Cloudinary URLs are ever placed in topic messages.

| Notification Category (`type`) | Arabic Topic | English Topic | Default Opt-in |
| --- | --- | --- | --- |
| `new_post` | `posts_ar` | `posts_en` | User-enabled after contextual permission |
| `featured_content` | `posts_ar` | `posts_en` | User-enabled after contextual permission |
| `educational_update` | `posts_ar` | `posts_en` | User-enabled after contextual permission |
| `security_alert` | `security_alerts_ar` | `security_alerts_en` | User-enabled after contextual permission |
| `announcement` | `announcements_ar` | `announcements_en` | User-enabled after contextual permission |

Language switching (`ar` ↔ `en`) unsubscribes all stale topics from the previous language and subscribes strictly to the active category topics in the new language. Account switching and logout unsubscribe active topics and reload isolated `SharedPreferences` scopes (`<scopePrefix>m8_notif_*`).

---

## 3. Notification State Machine & Honest Accounting

```mermaid
stateDiagram-v2
  [*] --> draft
  draft --> queued: dispatchNotification (admin+)
  queued --> accepted: All topics accepted by FCM
  queued --> partial_failure: Some topics accepted, some failed
  queued --> failed: Zero topics accepted
  partial_failure --> accepted: retryNotificationDispatch (failedTopics only)
  partial_failure --> partial_failure: Some topics still failing
  failed --> accepted: retryNotificationDispatch
  failed --> partial_failure: Partial retry success
```

- **Honest Metrics:** The Admin Portal displays exact Firestore `.count()` totals for `draft`, `queued`, `accepted`, `partial_failure`, and `failed`. It **never** fabricates per-device delivery or open-rate receipts.
- **Retry Safety:** `retryNotificationDispatch` retries **only** `failedTopics`, never double-sending topics that already returned `accepted`.
- **Idempotency:** Every dispatch hashes `idempotencyKey` (SHA-256) into `/notification_idempotency/{hash}` inside a Firestore transaction before calling FCM.
- **Rate Limiting:** Durable Firestore count check over `notifications.dispatchedAt >= now - 1h` enforced against `platform_settings/admin.maxNotificationsPerHour` (hard cap **20/hour**, default **5/hour**).
- **Kill-Switch:** Setting `platform_settings/admin.notificationsEnabled = false` or removing a category from `enabledNotificationCategories` blocks dispatch immediately server-side.

---

## 4. Safe Deep-Link Allowlist

Both backend (`buildNotificationRoute`) and mobile (`parseCyberelleNotificationRoute`) enforce an identical strict allowlist:

| Allowed Pattern | Mobile Destination | Verification |
| --- | --- | --- |
| `cyberelle://inbox` | `NotificationInboxScreen` | Direct public inbox open |
| `cyberelle://posts/<id>` | `PostDetailScreen` | `<id>` matches `^[A-Za-z0-9_-]{1,128}$` + fetched post must pass `status == 'published'`, `visibility == 'public'`, `publishedAt <= now + 2m` |
| `cyberelle://alerts/<id>` | `PostDetailScreen` | Same strict verification |
| `cyberelle://announcements/<id>` | `PostDetailScreen` | Same strict verification |
| Any other URI (`http://`, `https://`, `javascript:`, `../`, unknown host/scheme) | **Fail-closed to `inbox`** | Never launches arbitrary URLs or routes |

### Cyber Guardian Lock Guarantee
When `AppSecurityGateScope.maybeOf(context)?.isLocked == true` (or local `_locked == true`), incoming notification taps remain **queued in `NotificationController.pendingRoute`** and foreground banners remain **hidden**. Navigation executes strictly after biometric unlock.

---

## 5. Public Inbox Collection (`/public_notifications/{id}`)

When at least one FCM topic accepts a dispatch, the backend writes a strictly non-PII mirror to `/public_notifications/{id}`:
- Allowed fields: `schemaVersion`, `published` (`true`), `type`, `audience`, `titleAr`, `titleEn`, `bodyAr`, `bodyEn`, `targetPostId`, `route`, `topics`, `publishedAt`, `createdAt`.
- Excluded fields: `createdByUid`, `createdByRole`, `idempotencyHash`, `deliveryResults`, `errorCode`, `errorMessage`, emails, or tokens.
- Firestore Security Rules: public `get, list` only where `resource.data.published == true`; `create, update, delete: if false;`.

---

## 6. Owner Live Activation Guide (Post-Blaze Upgrade)

All M8 code is production-ready and verified against Firebase Emulator and mocked transports. When the project owner approves live activation:

1. **Upgrade Billing (`OWNER ACTION REQUIRED`):**
   - Link a billing account in Google Cloud / Firebase Console to move `cyberelle-security` from **Spark** to **Blaze** (set a budget alert first, e.g., $5/month).
2. **Deploy Rules, Indexes & Cloud Functions v2:**
   - `firebase deploy --only firestore:rules,firestore:indexes --project cyberelle-security`
   - Populate Secret Manager (`CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`)
   - `firebase deploy --only functions --project cyberelle-security`
3. **Android FCM Readiness:**
   - Confirm `mobile/android/app/google-services.json` matches `com.nexaryx.nexaryx_security` (`573531028027`).
   - Add notification channels `cyberelle_alerts` (high importance) and `cyberelle_updates` (default importance) and default monochrome notification icon metadata inside `AndroidManifest.xml` when publishing live pushes.
   - Verify `POST_NOTIFICATIONS` runtime prompt fires **only** after tapping "Enable Notifications" on Android 13+.
4. **iOS APNs Readiness (`OWNER ACTION REQUIRED`):**
   - In Apple Developer Portal, create an **APNs Auth Key (`.p8`)** for Team ID + Bundle ID `com.nexaryx.nexaryxSecurity`.
   - Upload the `.p8` key, Key ID, and Team ID in **Firebase Console → Project Settings → Cloud Messaging → Apple app configuration**.
   - Enable **Push Notifications** and **Background Modes → Remote notifications** capabilities in Xcode (`Runner.xcworkspace`) using the production signing profile.
   - Test cold-start, background-tap, foreground-banner, and Cyber Guardian lock-queued deep links on a physical iPhone (iOS Simulator does not deliver live APNs without local `.apns` payloads).
5. **App Check Enforcement Rollout:**
   - Keep App Check in **monitoring mode** until Play Integrity (Android) and App Attest / DeviceCheck (iOS) show verified token ratios on real devices.
   - Documented prerequisite: enforce on Cloud Functions first, then Firestore after confirming zero legitimate client drops.
