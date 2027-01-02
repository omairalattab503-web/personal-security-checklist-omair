# CYBERELLE — Platform Evolution
## Phase 04 (M1): Cloudinary Secure Integration Plan

**Date:** 2027-01-02  
**Branch:** `feat/phase04-dynamic-publishing-admin`  
**Verified Account Configuration (Owner-Provided):**
- `CLOUDINARY_CLOUD_NAME=un4xuu8y`
- Upload Preset: **`cyberelle_media`**
- Signing Mode: **`Signed`**
- Asset Folder: **`cyberelle`**
- Overwrite: **`false`**
- Public IDs: **Auto-generated unguessable**
- Resource Type: **`upload`**
- Plan: **Free Plan (`25 credits / month`)**

> **Zero Secret Policy:** The Cloudinary API Key and API Secret already exist in the owner's Cloudinary dashboard. Never send them in chat, commit them to Git, put them in `VITE_*` variables, or bundle them into Flutter.

---

## 1. End-to-End Signed Upload Sequence

```mermaid
sequenceDiagram
    participant Admin as Admin Portal (Browser)
    participant Auth as Firebase Auth
    participant API as Trusted Backend (Secret Manager)
    participant FS as Firestore (me-central1)
    participant CLD as Cloudinary (un4xuu8y)

    Admin->>Admin: Magic-byte MIME + size + resolution check
    Admin->>API: POST /createMediaUploadTicket (ID Token + metadata)
    API->>Auth: Verify ID Token + email_verified
    API->>FS: Verify /admin_roles/{uid}.active == true (editor+)
    API->>FS: Read /platform_settings/admin caps + rate limit check
    API->>FS: Create single-use /media_upload_tickets/{ticketId} (10-min TTL)
    API-->>Admin: { ticketId, cloudName: "un4xuu8y", apiKey, timestamp, signature, uploadPreset: "cyberelle_media", folder: "cyberelle/..." }

    Note over Admin,CLD: Browser uploads directly — API Secret NEVER leaves backend!
    Admin->>CLD: Multipart POST https://api.cloudinary.com/v1_1/un4xuu8y/{image|video}/upload (XHR progress)
    CLD-->>Admin: { public_id, version, signature, resource_type, format, bytes, width, height, duration, secure_url }

    Admin->>API: POST /finalizeMediaUpload (ID Token + ticketId + public_id)
    API->>FS: Atomically validate ticket (pending, unexpired, same actorUid)
    API->>CLD: Server-to-server cloudinary.api.resource(public_id)
    alt Invalid format / oversized / wrong folder / duration exceeded
        API->>CLD: uploader.destroy(public_id, { invalidate: true })
        API->>FS: Mark ticket rejected + audit log
        API-->>Admin: 422 Validation Rejected
    else Verified valid asset
        API->>FS: Write /media/{mediaId} + consume ticket + admin_activity_logs
        API-->>Admin: 201 { mediaId, deliveryUrls }
    end
```

---

## 2. Cryptographic Signature Contract

Signed parameters locked server-side (matching `cyberelle_media` preset configuration):
- `folder`: `cyberelle/images` or `cyberelle/videos` (subfolders inside `cyberelle`)
- `overwrite`: `'false'`
- `resource_type`: `'image'` or `'video'`
- `timestamp`: Unix epoch seconds (`Math.floor(Date.now() / 1000)`)
- `upload_preset`: `'cyberelle_media'`
- `context`: `ticket=<ticketId>|uid=<actorUid>` (binds asset back to ticket for orphan cleanup)

`signature = SHA-1(sortedParamsString + CLOUDINARY_API_SECRET)` (using official `cloudinary.utils.api_sign_request()` in Node.js SDK).

- **Replay Prevention:** Each ticket expires in **10 minutes** and is marked `consumed` inside a Firestore transaction on first finalization.
- **Impersonation Prevention:** `finalizeMediaUpload` asserts `ticket.actorUid === callerUid` AND verifies the asset via `cloudinary.api.resource()` directly from Cloudinary — never trusting client-reported `bytes`, `format`, `width`, `height`, `duration`, or `secure_url`.

---

## 3. Secret Storage Strategy

| Environment | Storage Mechanism | Notes |
| --- | --- | --- |
| Production — Option A (Cloud Functions v2) | Firebase Secret Manager (`defineSecret('CLOUDINARY_API_KEY')`, `defineSecret('CLOUDINARY_API_SECRET')`) | Encrypted at rest; injected only into specific functions that sign/verify/destroy |
| Production — Option B (Cloudflare Workers) | `wrangler secret put CLOUDINARY_API_KEY` / `CLOUDINARY_API_SECRET` | Never stored in `wrangler.toml` or Git |
| Local Dev (Emulator) | `functions/.env.local` (strictly `.gitignore`d) | Uses separate local credentials or mock adapter |
| GitHub Actions CI | **Mocked Cloudinary Adapter** (`CLOUDINARY_MOCK=true`) | Zero real secrets required for PRs, backend unit tests, or Admin Portal tests |

---

## 4. Validation Rules & Configurable Upload Limits

Default caps stored in `/platform_settings/admin` (editable by `super_admin` within Cloudinary Free Plan hard ceilings):

| Asset Type | Allowed Formats (MIME + Magic Bytes) | Default Max Size | Max Dimensions / Duration |
| --- | --- | :---: | :---: |
| Images | `image/jpeg`, `image/png`, `image/webp`, `image/avif` | **`8 MB`** *(Cloudinary free max: `10 MB`)* | **`25 MP`** (client offers optional resize for `> 16 MP` phone photos) |
| Videos | `video/mp4`, `video/webm` | **`50 MB`** *(Cloudinary free max: `100 MB`)* | **`180 sec`**, max **`1080p`** |
| Rejected Always | SVG (XSS vector), GIF executables, HTML, JS, PHP, ZIP, PDF, unknown magic bytes | — | — |

**Client-Side Magic-Byte Check (before requesting ticket):**
- JPEG: `FF D8 FF`
- PNG: `89 50 4E 47 0D 0A 1A 0A`
- WebP: `RIFF....WEBP`
- AVIF: `....ftypavif` / `ftypavis`
- MP4: `....ftyp`
- WebM: `1A 45 DF A3`

**Server-Side Verification (authoritative):** `cloudinary.api.resource(public_id, { resource_type })` confirms actual decoded format, bytes, pixel dimensions, and video duration. Mismatches trigger immediate `uploader.destroy()`.

---

## 5. Optimized Delivery URLs (Protecting the 25-Credit Monthly Pool)

**Key Free-Plan Insight:** Generating arbitrary `w_<random>` URLs burns **1 transformation per unique size**. CYBERELLE locks delivery to **3 fixed responsive breakpoints**:

| Variant | Transformation String | Purpose |
| --- | --- | --- |
| `thumb400` | `f_auto,q_auto,c_limit,w_400` | Admin Media Library grid, Home compact thumbnails |
| `card800` | `f_auto,q_auto,c_limit,w_800` | Mobile feed cards, Tablet previews |
| `hero1200` | `f_auto,q_auto,c_limit,w_1200` | Mobile `PostDetailScreen` cover & gallery lightbox |
| `videoPoster` | `so_0,f_auto,q_auto,c_limit,w_800.jpg` | Video poster frame (`so_0`) — instant preview before tapping Play |
| `videoStream` | `f_auto,q_auto:good,vc_auto,w_1280` | Adaptive compressed MP4/WebM streaming on demand |

**Result:** At most **3 cached image derivatives** per uploaded photo, served globally via Cloudinary CDN (`https://res.cloudinary.com/un4xuu8y/...`) with automatic WebP/AVIF negotiation.

> **Private vs Public Delivery:** Only approved editorial publishing media uses public CDN delivery (`resourceType: 'upload'`). Any future private user-submitted imagery MUST use `type: 'authenticated'` with short-lived signed delivery URLs — never predictable public URLs.

---

## 6. Safe Deletion, Reference Integrity & Orphan Reconciliation

1. **Active-Reference Guard:** Before deleting `/media/{mediaId}`, the backend inspects `referencedByPostIds`. If `length > 0`, it returns **`HTTP 409 Conflict`** with the list of referencing post titles & IDs — admins must detach or archive/delete the posts first.
2. **Two-Phase Deletion (Zero Silent Inconsistency):**
   - Step 1 (Firestore Transaction): Re-verify `referenceCount == 0`, set `status = 'deleting'`.
   - Step 2: Call `cloudinary.uploader.destroy(cloudinaryPublicId, { resource_type, invalidate: true })`.
   - Step 3a (Success): Set `status = 'deleted'`, `deletedAt = serverTimestamp()`, write `admin_activity_logs`.
   - Step 3b (Cloudinary Error / Timeout): Set `status = 'cleanup_pending'` and enqueue a `media_cleanup` job inside `/publishing_jobs` with exponential backoff (up to `5` retries).
3. **Orphan Upload Ticket Reconciliation:** Scheduled job checks `media_upload_tickets` where `status == 'pending'` and `expiresAt < now - 1h`: searches Cloudinary by tag/context `ticket=<ticketId>` (if present) and destroys abandoned uploads so failed browser sessions never waste free-tier storage.

---

## 7. Free Plan Usage Monitoring (`25 credits / month`)

- **1 Credit =** `1,000` transformations **OR** `1 GB` managed storage **OR** `1 GB` bandwidth.
- **Usage Proxy Endpoint (`getMediaUsage`, Admin+):** Calls Cloudinary Admin API `GET /usage`, caches the summary in `/platform_settings/admin_usage_cache` for **60 minutes** (so dashboard refreshes never consume API rate limits), and returns `{ creditsUsed, creditsLimit: 25, percentUsed, storageBytes, bandwidthBytes, transformations }`.
- **Soft-Limit Alerting:**
  - `>= 70%` (`17.5` credits): Yellow warning banner in Admin Dashboard & Media Library.
  - `>= 85%` (`21.25` credits): Red warning banner advising temporary pause on large video uploads until next billing cycle or approved upgrade.
- **Zero Surprise Charges:** Cloudinary Free Plan has **soft limits** — no automatic credit-card billing.

---

## 8. Flutter & Android/iOS Compatibility Check

- Android `network_security_config.xml` already permits HTTPS with system root CAs (`cleartextTrafficPermitted="false"`). **`https://res.cloudinary.com` works with zero security-config weakening.**
- iOS App Transport Security (ATS) permits TLS 1.2+ to `res.cloudinary.com` natively.
- Both platforms validate that every media URL rendered from Firestore starts with `https://res.cloudinary.com/un4xuu8y/` before passing it to image/video widgets.
