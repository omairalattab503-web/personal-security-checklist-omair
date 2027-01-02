# CYBERELLE — Phase 04 / Milestone M5 Security Report
## Authorization, Media Verification, XSS Defenses & Audit Integrity

- **Verified Feature Commit:** `06e0d2874510b01e16bef2c9fae23683051752ef`
- **Verified Backend Fix Commit:** `82039b9d076cfcc3bf3df5c55a6da623eaab3467`
- **Portal Security Gate:** `PORTAL_SECURITY_CHECK_OK` ([Run 53233191149](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233191149))
- **Rules & Emulator Gate:** `16/16` Rules + `9/9` Emulator passed ([Run 53233714626](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233714626))

---

## 1. Firestore Security Rules Hardening (`/posts/{postId}/versions/{versionId}`)

Authored via mandatory specialist subagent (`firestore-rules-author`) and audited against the `firebase-security-rules-auditor` checklist:

```javascript
match /versions/{versionId} {
  allow get, list: if isEditorialStaff();
  allow create, update, delete: if false;
}
```

- **Default-Deny Preserved:** Root `match /{document=**} { allow read, write: if false; }` unchanged.
- **Zero Public Leakage:** Unauthenticated users, regular authenticated users, and unverified/revoked staff cannot `get` or `list` version snapshots — even for publicly published posts (`security_alert`, `story`, or `article`).
- **Zero Client Writes:** All roles including `super_admin` are denied `create`, `update`, and `delete`. Snapshots are written exclusively by Admin SDK inside Cloud Functions.
- **Existing Rules Untouched:** All Phase 02 `/users/{uid}` rules and M2 collection rules remain verbatim.

---

## 2. Server-Side RBAC & Editorial Lifecycle Boundaries

Every M5 callable function enforces `requireActiveRole(request.auth, getDb(), allowedRoles)` (verified email + `cyberelleRole` custom claim + live active `/admin_roles/{uid}` document):

| Capability | `editor` | `admin` / `super_admin` |
| :--- | :---: | :---: |
| List posts, categories, tags, verified public media | ✅ | ✅ |
| Create draft & edit `draft` / `in_review` posts | ✅ | ✅ |
| Edit `scheduled` / `published` posts | ❌ (`permission-denied`) | ✅ |
| Transition `draft → in_review` | ✅ | ✅ |
| Return to draft, schedule, publish, unpublish, archive, restore | ❌ (`permission-denied`) | ✅ |
| Restore version snapshot (draft/in_review) | ✅ | ✅ |
| Restore version snapshot (scheduled/published) | ❌ (`permission-denied`) | ✅ |
| Delete archived post permanently | ❌ (`permission-denied`) | ✅ (archived only) |
| Upsert / toggle categories & delete unused tags | ❌ (`permission-denied`) | ✅ |
| Upsert tags | ✅ | ✅ |
| Trigger `runScheduledPublishing` | ❌ (`permission-denied`) | ✅ |

- **Zero Direct Browser Writes:** All Admin Portal M5 mutations invoke authenticated `httpsCallable` Cloud Functions (`firebase.ts`).
- **Platform Kill-Switch Respected:** Both manual publish (`transitionPostStatusService`) and automated scheduling (`runScheduledPublishingService`) check `platform_settings/public.publishingEnabled !== false`.
- **Rate Limiting:** `createPost` and `updatePost` enforce `RATE_LIMIT_RULES.adminWrite` (`60` writes/min per UID) via `SlidingWindowRateLimiter`.

---

## 3. Authoritative Cloudinary Media Verification & Anti-Leak Controls

`resolveAndValidateMedia` in `functions/src/publishing/posts.ts` guarantees:
1. Every `coverMediaId`, `galleryMediaIds`, `videoMediaId`, and inline block `mediaId` must exist in `/media/{id}` with `status === 'ready'`.
2. **Private Asset Protection:** Attaching `visibility: 'private'` media to a `visibility: 'public'` post fails with `failed-precondition` (verified in M5 Emulator test).
3. **Server-Owned URLs:** Client-supplied media URLs in content blocks are overwritten strictly from `/media/{id}.deliveryUrls` so forged external URLs cannot enter Firestore.
4. **Synchronized M3 Reference Guard:** `syncMediaReferences` updates `media/{id}.referencedByPostIds` and `referenceCount` atomically on create/edit/restore/delete, blocking M3 `deleteMediaAsset` while referenced.

---

## 4. Stored-XSS Prevention & Static Security Verification

- **Backend Zod Schemas:** Every post/category/tag/review-note string passes `plainTextSchema` (blocks ASCII control chars and `<script>`, `<iframe>`, `<svg>`, `on*=`, `javascript:`, `vbscript:`, `data:text/html`). `link_card` URLs require `https://` without embedded credentials. Inline media URLs must match `https://res.cloudinary.com/un4xuu8y/`.
- **Markdown Renderer (`blocksToMarkdown`):** Escapes `<` and `>` before emitting Markdown and never outputs raw HTML tags.
- **Admin Portal DOM Safety:** Zero occurrences of `dangerouslySetInnerHTML`, `innerHTML`, `outerHTML`, `document.write`, or `new Function` in `admin-portal/src/` (verified by CI `PORTAL_SECURITY_CHECK_OK`). `MobilePostPreview.tsx` renders all blocks strictly via React text nodes; tested in Vitest with `<script>window.__m5xss=1</script>`.
- **Bundle Secret Scan:** Zero literals matching `CLOUDINARY_API_SECRET`, `BEGIN PRIVATE KEY`, `ADMIN_PASSWORD`, or `service_account` in `admin-portal/dist/`.

---

## 5. Immutable Audit Trail & Remaining Limitations

- All M5 mutations (`post.create`, `post.update`, `post.transition`, `post.scheduled_publish`, `post.version_restore`, `post.delete`, `category.create/update/toggle`, `tag.create/update/delete`) append immutable records to `/admin_activity_logs` via `writeActivityLog` (diff keys only, zero secrets/control chars).
- Draft `autosave: true` intentionally skips audit/version creation to prevent log flooding.
- **Remaining Limitations (`BLOCKED BY BILLING`):** Live Functions deploy, Cloud Scheduler (`scheduledPublishWorker`), Secret Manager keys, live Rules/Indexes deploy, and App Check enforcement remain pending Blaze activation / explicit owner approval.
