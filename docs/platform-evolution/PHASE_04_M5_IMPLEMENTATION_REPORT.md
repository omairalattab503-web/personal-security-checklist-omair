# CYBERELLE — Phase 04 / Milestone M5 Implementation Report
## Dynamic Content Publishing System (Backend, Versions, Scheduler & Admin Portal CMS)

- **Project:** CYBERELLE (`cyberelle-security` / project number `573531028027`)
- **Active Branch:** `feat/phase04-dynamic-publishing-admin`
- **M5 Commits:**
  - Feature & Screenshots: `06e0d2874510b01e16bef2c9fae23683051752ef` (34 files, `+8,264` / `-42`)
  - Emulator Test Isolation: `1c84fc698e5de70f1ec8e724f9866d684a476770` (`--test-concurrency=1`)
  - Firestore Transaction Ordering Fix: `82039b9d076cfcc3bf3df5c55a6da623eaab3467`
- **Firebase Plan:** Spark — Free (**NO Blaze upgrade, NO production deploy**)
- **Scope Status:** **M5 ONLY** — Stopped for project-owner review before M6.

---

## 1. Architecture Summary

M5 delivers an end-to-end editorial CMS across **Firebase Cloud Functions v2**, **Firestore Security Rules & Indexes**, and the **M4 React/TypeScript Admin Portal**, strictly reusing existing M2 RBAC (`requireActiveRole`), lifecycle transition matrix (`transitions.ts`), audit logger (`audit/log.ts`), rate limiter (`rateLimit.ts`), and M3 Cloudinary `media` reference tracking (`referencedByPostIds`).

### Backend Services (`functions/src/publishing/`)
- **`markdown.ts`:** Deterministic XSS-safe Markdown renderer (`blocksToMarkdown`) for all 9 structured block types, bilingual reading-time estimator (`estimateReadingTimeMin`, min `1` min), and inline media ID extractor (`extractInlineMediaIds`).
- **`taxonomy.ts`:** `listCategoriesService`, `upsertCategoryService` (Admin+, slug uniqueness, preserves `postCount`), `toggleCategoryActiveService`, `listTagsService`, `upsertTagService` (Staff), and `deleteTagService` (Admin+, blocks deletion with `failed-precondition` / `TAG_IN_USE` when referenced by posts).
- **`posts.ts`:**
  - Authoritative Cloudinary media verification (`resolveAndValidateMedia` + `syncMediaReferences`): checks `/media/{id}` exists with `status === 'ready'`, blocks `private` media on `public` posts, overwrites client URL strings strictly from server-stored `deliveryUrls`, and atomically syncs M3 `referencedByPostIds` / `referenceCount`.
  - Complete CRUD, draft autosave (`autosave: true` skips version/audit noise), explicit versioned saves (`/posts/{postId}/versions/vNNNN`), role-gated lifecycle transitions (`draft ↔ in_review → scheduled → published ↔ archived`), review notes (`lastReviewNote`), version restore (`restorePostVersionService`), and safe deletion of archived posts (cleaning up media refs, version subcollection, pending jobs, and taxonomy counters).
  - Read-only `listVerifiedMediaService` powering the M5 Post Editor media picker (no M6 upload workflow).
- **`scheduler.ts`:** Idempotent `runScheduledPublishingService` promoting due `scheduled` posts inside a Firestore transaction (with reads strictly before writes), updating `/publishing_jobs/scheduled_publish_{postId}` to `completed`, creating a `system` version snapshot, and logging `post.scheduled_publish`.

### Exported Cloud Functions v2 (`functions/src/index.ts`, `region: 'me-central1'`)
16 new callable functions + 1 scheduled trigger (undeployed until Blaze):
- Posts & Lifecycle: `listPosts`, `getPostDetail`, `createPost`, `updatePost`, `transitionPostStatus`, `listPostVersions`, `restorePostVersion`, `deletePost`, `runScheduledPublishing`
- Scheduler Trigger: `scheduledPublishWorker` (`onSchedule('every 5 minutes', { maxInstances: 1 })`)
- Taxonomy & Verified Media: `listCategories`, `upsertCategory`, `toggleCategoryActive`, `listTags`, `upsertTag`, `deleteTag`, `listVerifiedMedia`
- Updated `healthCheck` `phase: '04-m5'`.

### Firestore Rules & Composite Indexes
- **`firestore.rules`:** Added ONLY `/posts/{postId}/versions/{versionId}` (`allow get, list: if isEditorialStaff(); allow create, update, delete: if false;`) via mandatory `firestore-rules-author` specialist subagent. All Phase 02 & M2 rules preserved verbatim.
- **`firestore.indexes.json`:** Added 2 composite indexes on `posts`:
  - `contentType ASC, updatedAt DESC`
  - `status ASC, contentType ASC, updatedAt DESC`

### Admin Portal CMS (`admin-portal/src/`)
Removed `milestoneBadge: 'M5'` from `posts`, `categories`, and `tags` in `navigation.ts` (kept `M6` on Media Library and `M8` on governance sections). Wired 5 routes in `App.tsx`:
- `/posts` → `PostsPage.tsx` (search, status/type/category/tag filters, responsive table, honest empty states)
- `/posts/new` & `/posts/:postId` → `PostEditorPage.tsx` (bilingual AR/EN tabs, `BlockEditor.tsx` with all 9 block types + formatting toolbar + verified media picker dialog, debounced 2.5s draft autosave with snapshot dirty detection, role-gated lifecycle actions, schedule datetime modal, review-note modal, `MobilePostPreview.tsx` toggling AR/EN & `instaDark`/`instaLight`, Version History & Post Audit Trail tab)
- `/categories` → `CategoriesPage.tsx` (10 approved default categories seeding, Admin+ CRUD & active toggle, read-only notice for Editors)
- `/tags` → `TagsPage.tsx` (searchable bilingual tags, CRUD, Admin+ safe delete surfacing `TAG_IN_USE`)

---

## 2. Admin Portal Production Build (`vite build`)

Verified in CI run [53233191149](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233191149):

| Artifact | Raw Size | Gzip Size |
| :--- | :---: | :---: |
| `dist/index.html` | `0.65 kB` | `0.36 kB` |
| `dist/assets/index-CppJ4aO8.css` | `28.64 kB` | `5.67 kB` |
| `dist/assets/react-vendor-BmtZw-d_.js` | `50.13 kB` | `17.70 kB` |
| `dist/assets/index-D9YwKfvy.js` | `359.37 kB` | `105.01 kB` |
| `dist/assets/firebase-DT59JIeD.js` | `559.21 kB` | `168.42 kB` |

---

## 3. Defects Caught & Fixed During M5 Verification

1. **Parallel Emulator Wipe Race (`1c84fc6`):** Node's `node --test` ran `m2_emulator`, `m3_cloudinary`, and `m5_publishing` concurrently against the same Firestore Emulator database. Fixed by adding `--test-concurrency=1` to `functions/package.json` `test:emulator`.
2. **Firestore Transaction Read-Before-Write Ordering (`82039b9`):** M5 Emulator testing caught `tx.update(postRef, ...)` executing before `tx.get(jobRef)` in `transitionPostStatusService` (`posts.ts`) and `runScheduledPublishingService` (`scheduler.ts`). Both transactions now perform all reads strictly before writes.
3. **Comment False Positive in XSS Sink Scan:** Reworded a comment mentioning `dangerouslySetInnerHTML` inside `MobilePostPreview.tsx` so the strict literal scan stays untouched and green.

---

## 4. Verified CI Runs & Remaining Limitations

- **CYBERELLE Admin Portal CI:** [Run 53233191149](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233191149) — **PASS** (`15/15` Vitest, `PORTAL_SECURITY_CHECK_OK`)
- **CYBERELLE Firebase Backend CI:** [Run 53233714626](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233714626) — **PASS** (`19/19` Unit, `16/16` Rules, `9/9` Emulator)
- **`BLOCKED BY BILLING` (Spark Plan):** Cloud Functions v2 deploy (including `scheduledPublishWorker` Cloud Scheduler), live `firestore.rules`/`indexes` deploy, and `cyberelle-admin.web.app` Hosting remain undeployed awaiting Blaze / owner approval.
- **Untouched:** `mobile/`, `web/`, `master`, `mobile-v1.0.53`, and live Spark project `cyberelle-security`.
