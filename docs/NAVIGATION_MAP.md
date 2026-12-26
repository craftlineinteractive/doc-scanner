# Doc Scanner Navigation Map

Verified statically via `dart run tool/audit_navigation.dart` and `test/navigation_audit_test.dart` against all **71** `AppRoutes` constants.

## 1. First-Run Flow
```
App Start (Release /Splash) ──(1.8s Timer)──▶ /onboarding (Pages 1-3 or Skip)
                                                   │
                                                   ▼
/home (root stack cleared via context.go) ◀── /sign-in ◀── /permissions
```
- When `firstRunProvider.onboardingDone == true`, `/splash` replaces directly to `/home`.
- `/sign-in` always clears the stack via `context.go(AppRoutes.home)` so `Back` on `/home` never returns to onboarding/permissions/sign-in.

## 2. Entry Point Matrix (All Primary & Tool Screens)
| Route | Constant | Entry Points in Live App | Hops from Home |
|---|---|---|---|
| `/home` | `home` | First-run finish, all "Back to home" buttons | 0 |
| `/search` | `search` | Home top-bar Search icon, Folder search button, Favourites/AllDocs Search | 1 |
| `/folders/:id` | `folderDetail` | Home folder card, Search folder hit | 1 |
| `/favourites` | `favourites` | Drawer -> Favourites, Home Favourites -> See all | 1 |
| `/documents` | `allDocuments` | Home footer -> View all | 1 |
| `/tags` | `manageTags` | Drawer -> Tags, Home tag Manage chip, TagPickerSheet | 1 |
| `/camera` | `camera` | Home FAB/Camera button, Folder empty CTA, Viewer Retake, QR/Sign | 1 |
| `/scan/adjust` | `adjust` | Camera shutter capture (`context.push`) | 2 |
| `/scan/review` | `reviewScan` | Adjust Done (`context.go`) | 3 |
| `/scan/arrange` | `arrangePages` | ReviewScan Reorder, SavedViewer Edit All, More Sheet | 2–4 |
| `/viewer/post-scan` | `postScanViewer` | ReviewScan Done (`context.go`) | 4 |
| `/viewer/pages` | `pageManager` | Home/Folder/Favourites/Search document tap | 1 |
| `/viewer/saved` | `savedViewer` | PageManager page tap, Search page hit | 2 |
| `/pdf/viewer` | `pdfViewer` | Drawer/Overflow `PDF Tools` -> Open, SavedViewer `Open PDF`, Tool Dispatcher | 1–2 |
| `/ocr/result` | `ocrResult` | PageManager Drawer OCR, PdfViewer OCR, PdfToolkit `To Text` | 2–3 |
| `/ocr/languages` | `ocrLanguages` | Settings `OCR Settings`, Storage `Manage OCR languages`, Camera LanguagePicker | 2 |
| `/signatures` | `signatures` | Drawer `Signature`, Home Tools `Signature`, SignPlacement Manage | 1 |
| `/signatures/place` | `signPlacement` | Saved/PostScan Viewer `Sign`, PdfToolkit `Signature` | 2–3 |
| `/annotate` | `annotate` | Saved/PostScan Viewer `Annotate` / `Whiteout`, PdfViewer | 2–3 |
| `/watermark` | `watermark` | Saved/PostScan Viewer `Watermark`, PdfViewer, SavedViewer PDF bar | 2–3 |
| `/pdf-tools` | `pdfToolsHub` | Drawer `PDF Tools` / `Edit / Create PDF`, Home Overflow `PDF Tools` | 1–2 |
| `/pdf-tools/merge` | `mergePdf` | Home Tools `Merge PDF`, PdfToolsHub, PdfToolkit `Merge Files` | 1–2 |
| `/pdf-tools/split` | `splitPdf` | PdfToolsHub `Split PDF`, PdfToolkit `Split PDF` | 2 |
| `/pdf-tools/compress` | `compressPdf` | Home Tools `Compress`, PdfToolsHub `Compress`, SavedViewer sub-toolbar | 1–3 |
| `/pdf-tools/page-size` | `pdfPageSize` | PdfToolsHub `Page Size`, PdfToolkit, SavedViewer sub-toolbar | 2–3 |
| `/pdf-tools/pages` | `pdfPages` | PdfToolsHub `Rotate/Del`, PdfToolkit | 2 |
| `/pdf-tools/images-to-pdf` | `imagesToPdf` | Home Tools `Image to PDF`, PdfToolsHub `Image to PDF` | 1–2 |
| `/pdf-tools/text-to-pdf` | `textToPdf` | Home Tools `Text to PDF`, PdfToolsHub `Text to PDF` | 1–2 |
| `/qr/history` | `qrHistory` | Camera QR mode -> History button | 2 |
| `/qr/generator` | `qrGenerator` | Drawer Tools -> QR Generator | 1 |
| `/trash` | `trash` | Drawer -> Trash, Storage -> Empty trash | 1 |
| `/settings` | `settings` | Drawer -> Settings, Camera settings panel -> More settings | 1 |
| `/themes` | `themes` | Settings -> Accent Theme | 2 |
| `/premium` | `premium` | Home PRO pill, Drawer Upgrade card, Export/Theme/PDF Pass gates | 1 |
| `/export/success` | `exportSuccess` | ExportProgressDialog completion | 2+ |
| `/backup` | `backup` | Drawer Backup, Settings `Cloud Sync`, Account `Backup`, LocalBackup banner | 1–2 |
| `/backup/local` | `localBackup` | Settings `Auto Local Backup and Restore`, Storage `Local backups`, Import/Export | 2 |
| `/import-export` | `importExport` | Settings `Document Import and Export` | 2 |
| `/settings/pdf` | `pdfSettings` | Settings -> PDF Settings | 2 |
| `/settings/emails` | `savedEmails` | Settings -> Saved Emails, ToEmailSheet Manage/Add | 2 |
| `/settings/language` | `appLanguage` | Settings -> App Language | 2 |
| `/settings/app-lock` | `appLockSettings` | Settings -> Protect Document | 2 |
| `/app-lock/setup` | `pinSetup` | AppLockSettings, DocumentOptions/Selection `Lock` without PIN | 2–3 |
| `/app-lock/verify` | `pinVerify` | AppLockSettings Turn Off/Change PIN, Locked document gate | 2–3 |
| `/help` | `help` | Drawer Other -> Help & FAQ | 1 |
| `/feedback` | `feedback` | Drawer Contact Us, Settings Feedback, Help EmptyState, About, RateDialog | 1–2 |
| `/about` | `about` | Drawer About Us, Settings About | 1–2 |
| `/legal/privacy` | `privacy` | Settings, SignIn, Premium, About -> Privacy Policy | 2 |
| `/legal/terms` | `terms` | Settings, SignIn, Premium, About -> Terms of Use | 2 |
| `/storage` | `storage` | Settings -> Storage, LowStorageDialog `Manage storage` (wired in M20) | 2 |
| `/account` | `account` | Drawer Account header, Settings `Account`, BackupSync | 1–2 |
| `/account/delete` | `deleteAccount` | Account -> Danger zone -> Delete account | 2–3 |

## 3. Aliases, Flow-Only, and Dev Routes
- **Links from other apps:** every route has a decision in `kExternalLinkPolicies` (`lib/app/links/external_link_policy.dart`). See `design_specs/L_W1_08_deep_links.md`.
- **Deep-link Redirect Aliases (`AppRouteKind.alias`):**
  - `/adjust` -> `/scan/adjust`, `/review-scan` -> `/scan/review`, `/arrange-pages` -> `/scan/arrange`, `/page-manager` -> `/viewer/pages`.
- **Flow-Only (`AppRouteKind.flowOnly`):**
  - `/export` (`ExportHostScreen` for deep links & gallery; live UI uses `ExportSheet` modal bottom sheet).
  - `/app-lock/lock` (`LockScreen` for gallery preview & release-guarded deep link; live UI locks via `AppLockGate` overlay).
- **Developer Previews (`AppRouteKind.devPreview`):**
  - `/dev/gallery`, `/dev/components`, `/home/empty`, `/drawer/signed-in`, `/drawer/signed-out`, `/drawer/tools-other`, `/dev/system-preview`, `/dev/rate-preview`.

## 4. Query Parameters (`DATA` vs `STATE`)
Every query parameter is classified as either **`DATA`** (live navigation/filter arguments sanitized via `sanitizeIdParam`, `sanitizeQueryText`, `sanitizeIntParam`) or **`STATE`** (gallery/debug preview overrides gated by `debugStatesEnabledProvider` / `readDebugStateParam`, ignored whenever `debugStatesEnabled == false`, e.g. release builds).

| Route(s) | Parameter(s) | Classification | Enforcement / Sanitization |
|---|---|---|---|
| `/folders/:id` | `:id` (path), `state`, `view` | `id`=`DATA`, `state/view`=`STATE` | `:id` sanitized (`<=64`, safe chars); `state/view` debug-gated |
| `/home` | `mode`, `overflow`, `importExpanded`, `addSheet`, `state`, `tags`, `favs`, `tools`, `recent`, `limit`, `filterTag`, `offline`, `loading`, `lockPreview` | `STATE` (all) | All debug-gated (`readDebugStateParam` / `readDebugBoolParam`), preventing forced PIN seed (`lockPreview`), offline mode, or altered settings |
| `/camera` | `mode` (`DATA`), `panel`, `dialog`, `flash`, `qr`, `perm` (`STATE`) | Mixed | `mode` (`idCard`, `qrScanner`, `signature`, `photo`) sanitized; debug overlays & `perm` debug-gated |
| `/scan/adjust`, `/scan/review` | `sheet`, `dialog`, `drag`, `mode` | `STATE` | Ignored when `debugStatesEnabled == false` |
| `/viewer/post-scan`, `/viewer/saved` | `id`, `page` (`DATA`); `tier`, `panel`, `frame`, `overlay`, `state` (`STATE`) | Mixed | `id` sanitized, `page` clamped `0..500`; `frame/overlay/state` debug-gated |
| `/viewer/pages` | `id` (`DATA`); `state`, `q` (`STATE`) | Mixed | `id` sanitized (`DocumentNotFoundView` for missing docs); `state/q` debug-gated |
| `/pdf/viewer` | `title`, `page` (`DATA`); `state`, `q` (`STATE`) | Mixed | `title` clamped `<=80` chars, `page` clamped `0..500`; `state/q` debug-gated |
| `/pdf-tools` | `q` (`DATA`), `gallery` (`STATE`) | Mixed | `q` clamped `<=80` chars; `gallery` debug-gated |
| `/pdf-tools/*`, `/images-to-pdf`, `/text-to-pdf` | `source` (`DATA`); `state`, `level` (`STATE`) | Mixed | `source` sanitized (`<=64`); `state/level` debug-gated |
| `/ocr/result`, `/trash`, `/settings`, `/permissions`, `/sign-in`, `/backup`, `/backup/local`, `/import-export`, `/storage`, `/account`, `/account/delete`, `/qr/history`, `/qr/generator`, `/signatures`, `/tags`, `/favourites`, `/settings/pdf`, `/settings/emails` | `state`, `dialog`, `scroll`, `hint`, `type`, `prefill` | `STATE` | All debug-gated (Note: `/feedback?type=` is `DATA`) |
| `/feedback` | `type` (`DATA`), `state` (`STATE`) | Mixed | `type` sanitized; `state` debug-gated |
| `/help` | `q`, `category`, `open` | `DATA` | `q` clamped `<=80`, IDs sanitized |
| `/search` | `q`, `ocr`, `folder` (`DATA`); `state` (`STATE`) | Mixed | `q` clamped `<=80`, `folder` sanitized; `state` debug-gated |
| `/export`, `/themes` | `pro`, `format`, `state`, `mode`, `preset`, `draft`, `amoled` | `STATE` | All debug-gated; `?pro=true` cannot unlock Pro in release builds |
| `/onboarding`, `/splash` | `page`, `auto` | `STATE` | Release cold start always uses `auto=true` & `page=1` |
| `/ocr/languages`, `/settings/language` | `q` (`DATA`), `state` (`STATE`) | Mixed | `q` clamped `<=80`; `state` debug-gated |
| `/annotate`, `/signatures/place`, `/watermark` | `docId`, `page`, `pageCount`, `tool` (`DATA`); `state` (`STATE`) | Mixed | `docId`/`tool` sanitized, `page`/`pageCount` clamped; `state` debug-gated |
| `/settings/app-lock`, `/app-lock/setup`, `/app-lock/lock`, `/app-lock/verify` | `purpose`, `change` (`DATA`); `gallery`, `state` (`STATE`) | Mixed | Release mode redirects `/app-lock/lock`, `/home/empty`, `/drawer/*`, `/dev/*` to `/home`; PIN vault never exposed via URI |

