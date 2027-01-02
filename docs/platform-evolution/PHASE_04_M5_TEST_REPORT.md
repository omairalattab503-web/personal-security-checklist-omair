# CYBERELLE — Phase 04 / Milestone M5 Test Report
## Unit, Rules, Emulator Integration, Portal Vitest & Visual Verification

- **Branch:** `feat/phase04-dynamic-publishing-admin`
- **Admin Portal CI:** [Run 53233191149](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233191149) (**PASS**, commit `06e0d28`)
- **Firebase Backend CI:** [Run 53233714626](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53233714626) (**PASS**, commit `82039b9`)

---

## 1. Summary Matrix (100% Green)

| Test Suite | Tests Run | Passed | Failed | Verification Environment |
| :--- | :---: | :---: | :---: | :--- |
| Cloud Functions v2 Unit Tests (`m2` + `m3` + `m5`) | `19` (`9` suites) | **`19`** | `0` | Local & CI `53233714626` (`20s`) |
| Firestore Security Rules (Emulator) | `16` (`8` suites) | **`16`** | `0` | CI `53233714626` |
| Backend Integration Emulator (`m2` + `m3` + `m5`) | `9` (`3` suites) | **`9`** | `0` | CI `53233714626` (`--test-concurrency=1`, `53s` job) |
| Admin Portal Vitest (`auth`, `dashboard`, `m5`) | `15` (`3` files) | **`15`** | `0` | Local (`9.38s`) & CI `53233191149` |
| Admin Portal Security & CSP Gate | Static scan | **PASS** | `0` | Local & CI `53233191149` (`PORTAL_SECURITY_CHECK_OK`) |
| **Total Automated Tests** | **`59`** | **`59`** | **`0`** | — |

---

## 2. Backend & Firestore Rules Coverage (`53233714626`)

- **M5 Unit (`functions/test/m5_publishing_unit.test.ts`):**
  - Deterministic XSS-safe Markdown conversion across all 9 block types + angle-bracket escaping + inline media ID extraction.
  - Reading-time calculation (`>= 1` min across bilingual content).
  - Extended schemas for `article`, `story`, `security_alert`, `alertSeverity`, `reviewNote` XSS rejection, `updatePostInputSchema`, `listPostsInputSchema` bounds, `postVersionRestoreSchema`, and taxonomy schemas.
- **M5 Firestore Rules (`firebase/rules-tests/firestore.rules.test.mjs`):**
  - Public visibility verified for `security_alert` (published/public allowed, draft `story` denied).
  - `/posts/{postId}/versions/{versionId}`: anon, regular user, and unverified staff denied `get`/`list`; verified active `editor`/`admin`/`super_admin` allowed `get`/`list`; ALL roles including `super_admin` denied `create`/`update`/`delete`.
- **M5 Emulator Integration (`functions/test/m5_publishing.emulator.test.ts`):**
  - Bilingual category seeding (`10` defaults), Editor denial on category upsert, duplicate slug rejection, active toggle, tag create & unused delete.
  - Authoritative Cloudinary media binding, private-media rejection on public posts, M3 `deleteMediaAsset` blocked while referenced by a post.
  - Tag `TAG_IN_USE` delete protection while referenced.
  - Autosave skips version snapshot; explicit save increments version (`v2`).
  - Editor `draft → in_review` allowed, `in_review → published` denied, editing `published` post denied.
  - Admin return to draft with `reviewNote`, past schedule rejected, future schedule persisted, early scheduler run publishes `0`, due run promotes idempotently (`[postId]`), repeat run publishes `0`.
  - Version history listing, `restorePostVersion` from `v1`, audit log verification, filtered `listPosts` search.
  - Deleting published post rejected; archiving + deleting cleans up media refs (`referenceCount === 0`) and category/tag `postCount === 0`.
- **M2 & M3 Regressions:** All existing M2 RBAC/platform and M3 Cloudinary signing/verification/private-URL/delete/usage tests passed `0` failures.

---

## 3. Admin Portal Vitest Coverage (`53233191149`)

- **`auth_and_routes.test.tsx` (7/7):** Login autofill, invalid credentials, unverified email gate, server-side RBAC denial, role-aware sidebar + 403 route guard, super_admin 9-link navigation + sign-out dialog, idle warning & auto-logout.
- **`dashboard_i18n_a11y.test.tsx` (3/3):** Live KPIs, Cloudinary alerts, AR RTL ↔ EN LTR + Dark ↔ Light toggles, empty states, escaped XSS payload rendering & retryable error banner.
- **`m5_publishing.test.tsx` (5/5):**
  1. Posts list search filtering and honest empty state.
  2. Role-gated PostEditor actions (`editor` sees Submit for Review, not Publish/Archive).
  3. Creating a `security_alert` with XSS-safe rendering in `MobilePostPreview` across AR/EN & `instaDark`/`instaLight` toggles.
  4. Admin publishing confirmation dialog, Versions & Audit tab, and Restore confirmation dialog.
  5. Categories read-only mode for `editor` and Tags `TAG_IN_USE` delete protection surfacing backend error honestly.

---

## 4. Real Headless Chrome Visual Verification (7 Screenshots)

Captured against live Vite server (`127.0.0.1:5180`) using Chrome `--headless=new`:
- `01_posts_list_dark_ar.png` (`1440×960`) — **PASS**
- `02_posts_list_light_en.png` (`1440×960`) — **PASS** (zero table clipping, single-row filters)
- `03_post_editor_blocks_dark_ar.png` (`1440×1240`) — **PASS** (`جميع التغييرات محفوظة` accurate)
- `04_post_editor_preview_light_en.png` (`1440×1040`) — **PASS**
- `05_post_versions_audit_dark_ar.png` (`1440×960`) — **PASS**
- `06_categories_dark_ar.png` (`1440×960`) — **PASS** (`تعديل` label)
- `07_tags_light_en.png` (`1440×900`) — **PASS** (`Edit` label)

---

## 5. Honest Testing Limitations

- **Live Deployed E2E:** Not run against live `cyberelle-security` because Cloud Functions v2 deploy and Cloud Scheduler remain `BLOCKED BY BILLING` (Spark plan), and Hosting deploy awaits owner approval.
- **M6 Media Uploads:** Upload UI is intentionally out of scope for M5; the verified media picker is tested with mocked/read-only `listVerifiedMedia`.
- **Manual Screen-Reader QA (NVDA/VoiceOver):** Scheduled during Phase 05 final audit.
