# CYBERELLE — Phase 04 / Milestone M6 Security Report
## Upload Validation, Private Media Isolation, Authorization & Secret Hygiene

- **Verified Commit:** `40aee09d767b7d5d280442efda0c0f4ab3694575`
- **Portal Security Gate:** `PORTAL_SECURITY_CHECK_OK` ([Run 53235545782](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53235545782))
- **Backend & Rules Gate:** `16/16` Rules + `11/11` Emulator + `24/24` Unit passed ([Run 53235545851](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53235545851))

---

## 1. Signed Upload Security Architecture (Zero Secret Exposure)

1. **Client Pre-Validation (`mediaUpload.ts`):** Inspects raw magic bytes (`FF D8 FF` JPEG, `89 50 4E 47...` PNG, `RIFF...WEBP`, `ftypavif`/`ftypavis`, `ftyp` MP4, `1A 45 DF A3` WebM). Disguised SVGs (e.g., `evil.png` containing `<svg>`), HTML, executables, and empty/oversized files are blocked before requesting a ticket.
2. **Short-Lived Signed Ticket (M3 `createMediaUploadTicket`):** Requires verified staff role (`editor`+). Locks `upload_preset=cyberelle_media`, `asset_folder=cyberelle/{public|private}/{images|videos}`, `overwrite=false`, `context=ticket=...|uid=...`, and 10-minute expiration. Enforces sliding-window rate limit (`20`/hr per UID).
3. **Direct Browser Upload:** Posts binary directly to Cloudinary using only the public `api_key`, ticket `timestamp`, and SHA-1 `signature`. `CLOUDINARY_API_SECRET` never enters frontend code, env vars, logs, or responses.
4. **Authoritative Server Verification (M3 `finalizeMediaUpload`):** Verifies ticket ownership (`actorUid`), non-expiration, non-replay (transactional `consumed` flag), upload response HMAC/SHA-1 signature in constant time (`timingSafeEqual`), and authoritative Cloudinary Admin API metadata (format, MIME match, bytes, megapixels, video height/duration). Rejections automatically call `destroyResource`.

---

## 2. Private Media Protection

- **Zero Public URL Leakage:** `serializeMediaAsset()` in `functions/src/cloudinary/library.ts` unconditionally sets `deliveryUrls: null` and omits `secureUrl` whenever `visibility === 'private'` — enforced on both `listMediaLibrary` and `getMediaAssetDetail`.
- **On-Demand Authenticated Signing:** Staff preview private images (`hero1200`) and videos (`videoStream` + `videoPoster`) exclusively via the authenticated `getPrivateMediaUrl` callable (`s--<8-char>--` signed `authenticated` delivery URL).
- **No Accidental Public Exposure:**
  - `updateMediaMetadata` uses strict Zod `.strict()` validation allowing **only** `fileName`, `altAr`, and `altEn` — rejecting attempts to mutate `visibility`, `status`, `cloudinaryPublicId`, or `deliveryUrls`.
  - The Admin Portal **Copy Public URL** button is strictly omitted for private assets.
  - M5's `resolveAndValidateMedia` continues blocking private media attachment to public posts.

---

## 3. Deletion Safety & Role Matrix

| Operation | `editor` | `admin` / `super_admin` |
| :--- | :---: | :---: |
| `listMediaLibrary`, `getMediaAssetDetail`, `updateMediaMetadata` | ✅ | ✅ |
| `createMediaUploadTicket`, `finalizeMediaUpload`, `getPrivateMediaUrl` | ✅ | ✅ |
| `deleteMediaAsset` (two-phase M3 delete) | ❌ (`permission-denied`) | ✅ (unreferenced only) |
| `bulkDeleteMediaAssets` (delegates to M3 delete) | ❌ (`permission-denied`) | ✅ (1–20 IDs, skips in-use) |
| `retryPendingMediaCleanup` | ❌ (`permission-denied`) | ✅ |
| `getCloudinaryUsage` (60-min cached proxy) | ❌ (`permission-denied`) | ✅ |

- **Zero Browser Deletes:** The browser never calls Cloudinary's destroy API directly.
- **Reference Guard:** Assets referenced by any post (`coverMediaId`, `videoMediaId`, `galleryMediaIds`, or `referencedByPostIds`) are blocked from deletion in both single and bulk delete flows, and the UI explains which posts block deletion with direct navigation links.
- **Deferred Cleanup:** Transient Cloudinary delete failures mark assets `cleanup_pending` and enqueue retryable `/publishing_jobs/media_cleanup_{mediaId}` records.

---

## 4. Static Security Scan & Remaining Limitations

- **Frontend Bundle Secret Scan (`admin-portal/dist/`):** `0` hits for `CLOUDINARY_API_SECRET`, `BEGIN PRIVATE KEY`, `ADMIN_PASSWORD`, `service_account`.
- **XSS Sink Scan (`admin-portal/src/`):** `0` hits for `dangerouslySetInnerHTML`, `innerHTML`, `outerHTML`, `document.write`, `new Function`.
- **Live Cloudinary Testing (Deferred):** Live upload/destroy/usage API calls against real `un4xuu8y` credentials require Blaze Secret Manager provisioning and are explicitly **deferred** rather than falsely claimed tested.
- **CI Deprecation Note (Non-Blocking):** GitHub Actions flagged `actions/setup-java@v4` (Node 20 deprecation) in `firebase-backend.yml` as an informational annotation; upgrading to SHA-pinned `setup-java@v5` can be performed in M9 CI hardening.
