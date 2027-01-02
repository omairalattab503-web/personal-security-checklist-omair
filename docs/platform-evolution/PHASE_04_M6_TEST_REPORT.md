# CYBERELLE — Phase 04 / Milestone M6 Test Report
## Backend, Rules, Emulator, Portal Vitest & Visual Verification (`71/71` Passing)

- **Branch:** `feat/phase04-dynamic-publishing-admin`
- **Verified Commit:** `40aee09d767b7d5d280442efda0c0f4ab3694575`
- **Admin Portal CI:** [Run 53235545782](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53235545782) (**PASS**, `28s`)
- **Firebase Backend CI:** [Run 53235545851](https://github.com/omairalattab503-web/personal-security-checklist-omair/actions/runs/53235545851) (**PASS**, Unit `23s` + Rules/Emulator `44s`)

---

## 1. Automated Test Summary (`71/71` Passed, `0` Failed)

| Suite | Tests | Passed | Failed | Environment |
| :--- | :---: | :---: | :---: | :--- |
| Cloud Functions v2 Unit Tests (`m2` + `m3` + `m5` + `m6`) | `24` (`11` suites) | **`24`** | `0` | Local & CI `53235545851` |
| Firestore Security Rules (Emulator) | `16` (`8` suites) | **`16`** | `0` | CI `53235545851` |
| Backend Integration Emulator (`m2` + `m3` + `m5` + `m6`) | `11` (`4` suites) | **`11`** | `0` | CI `53235545851` (`--test-concurrency=1`) |
| Admin Portal Vitest (`auth`, `dashboard`, `m5`, `m6`) | `20` (`4` files) | **`20`** | `0` | Local (`8.60s`) & CI `53235545782` |
| Admin Portal Secret, XSS & CSP Gate | Static scan | **PASS** | `0` | Local & CI `53235545782` |
| **Total Automated Tests** | **`71`** | **`71`** | **`0`** | — |

---

## 2. M6 Backend Coverage (`53235545851`)

- **M6 Unit (`functions/test/m6_media_library_unit.test.ts`):**
  - `listMediaLibraryInputSchema` filter/sort/limit/XSS strictness.
  - `updateMediaMetadataInputSchema` rejects `visibility`, `deliveryUrls`, and XSS payloads.
  - `privateMediaUrlInputSchema` accepts `videoPoster`; `bulkDeleteMediaInputSchema` enforces `1..20` IDs.
  - `serializeMediaAsset` strips `deliveryUrls` & omits `secureUrl` unconditionally for private assets.
- **M6 Emulator (`functions/test/m6_media_library.emulator.test.ts`):**
  - Server-side cursor pagination (`limit: 2` across page 1 → page 2), `summaryCounts` accuracy, sorting (`largest`, `most_used`), search + visibility filter.
  - Zero private URL exposure in `listMediaLibrary`; signed `videoPoster` authenticated URL generation without secret leakage.
  - `getMediaAssetDetail` cross-checked referencing post resolution (`enable-2fa-today`).
  - `updateMediaMetadata` updates only safe descriptive fields.
  - `finalizeMediaUpload` persists `fileName` & `uploadedByDisplayName`; expired upload ticket rejected.
  - Editor denied `bulkDeleteMediaAssets`; Admin mixed bulk delete returns `{ blockedInUse: ['med-img-a'], cleanupPending: ['med-priv-vid'], deleted: ['med-vid-b'] }`.
- **M2 / M3 / M5 Regressions:** All prior RBAC, Firestore Rules, Cloudinary signing/verification/private-URL/delete/usage, and publishing/version/scheduler tests passed with `0` failures.

---

## 3. Admin Portal Vitest Coverage (`53235545782`)

- `auth_and_routes.test.tsx`: **`7/7` pass**
- `dashboard_i18n_a11y.test.tsx`: **`3/3` pass**
- `m5_publishing.test.tsx`: **`5/5` pass**
- `m6_media_library.test.tsx`: **`5/5` pass**:
  1. Magic-byte validation: genuine JPEG/PNG/WebP/AVIF/MP4/WebM accepted; disguised SVG (`.png` extension) and oversized files rejected.
  2. Grid/List switching, private asset locked veil, `Copy Public URL` omitted on private assets, and `getPrivateMediaUrl` invoked only on Preview.
  3. Full signed upload workflow (validate → ticket → upload → finalize) with transient error handling and retry recovery.
  4. Detail drawer shows referencing post link & disabled Delete button; Admin bulk delete skips referenced asset and shows partial summary; Retry Cleanup executes; Editor restrictions hide usage card & bulk checkboxes.
  5. M5 `PostEditorPage` integrates verified gallery image picker cleanly (`med-img-1` chip attached).

---

## 4. Real Headless Chrome Visual Testing (7 Screenshots)

- `01_media_grid_dark_ar.png` (`1440×1120`) — **PASS**
- `02_media_list_light_en.png` (`1440×980`) — **PASS**
- `03_media_detail_drawer_dark_ar.png` (`1440×1120`) — **PASS**
- `04_media_upload_modal_light_en.png` (`1440×940`) — **PASS**
- `05_media_video_preview_dark_ar.png` (`1440×940`) — **PASS**
- `06_media_private_locked_en.png` (`1440×940`) — **PASS**
- `07_media_tablet_ar.png` (`820×1280`) — **PASS**

---

## 5. Honest Limitations

- Live Cloudinary upload/playback against `un4xuu8y` real credentials was **not** performed (mocked in Emulator/CI; requires Blaze Secret Manager setup).
- Live video codec playback inside headless Chrome uses synthetic data URIs and explicitly verified the graceful codec error fallback UI (`05_media_video_preview_dark_ar.png`).
- Real mobile phone (`<600px`) touch testing and manual screen-reader QA remain deferred to Phase 05.
