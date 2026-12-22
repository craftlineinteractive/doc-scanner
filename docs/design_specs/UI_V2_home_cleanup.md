# Design Spec — UI v2: Home, Search & Top-Bar Cleanup

> **Milestone:** UI v2 (first intentional change after `ui-complete`).  
> **Scope:** Remove the Home launcher search bar, remove top-bar chrome avatars (`AppTopBar` & `PremiumScreen`), always show normal Home sections including Folders & Documents headers when empty, and convert page-level body search fields (Help & FAQ, PDF Tools Hub, App Language) into a shared `ExpandableSearchTitleBar` extracted from OCR Language Manager.

---

## 1. Code-Grep Inventory (`lib/`)

Inventory compiled directly from grepping `AppSearchField`, `TextField`/`TextFormField`, `avatar`, and `CircleAvatar` across `lib/`.

### Search Elements
| Screen / Widget | Source File | What It Does | Classification | Action |
|---|---|---|---|---|
| Home search bar | `lib/features/home/presentation/screens/home_screen.dart` | Read-only pill + filter icon opening `/search` | `LAUNCHER` | **Remove (`R1`, `R7`)**; top-bar Search icon remains |
| Help & FAQ | `lib/features/help/presentation/screens/help_screen.dart` | Full-width body `AppSearchField` filtering FAQs | `PAGE FILTER` | **Move (`R2`)** into `ExpandableSearchTitleBar` |
| PDF Tools Hub | `lib/features/pdf_tools/presentation/screens/pdf_tools_hub_screen.dart` | Full-width body `AppSearchField` filtering tool sections | `PAGE FILTER` | **Move (`R2`)** into `ExpandableSearchTitleBar` |
| App Language | `lib/features/settings/presentation/screens/app_language_screen.dart` | Full-width body `AppSearchField` filtering languages | `PAGE FILTER` | **Move (`R2`)** into `ExpandableSearchTitleBar` |
| OCR Language Manager | `lib/features/ocr_languages/presentation/screens/ocr_language_manager_screen.dart` | Top-bar icon toggles collapsible `AppSearchField` row under `BackTitleBar` | `ICON ALREADY` | Extract pattern into `ExpandableSearchTitleBar`; **0 pixel/behavior change** |
| Folder Detail | `lib/features/folders/presentation/screens/folder_detail_screen.dart` | Top-bar Search icon pushes `/search?folder=...` | `ICON ALREADY` | Unchanged |
| PDF Viewer | `lib/features/pdf_tools/presentation/widgets/pdf_search_bar.dart` | Top-bar icon swaps into `PdfSearchBar` | `ICON ALREADY` | Unchanged |
| Page Manager | `lib/features/document_viewer/presentation/widgets/page_manager_search_view.dart` | Top-bar Search icon opens `PageManagerSearchView` | `ICON ALREADY` | Unchanged |
| Search Screen | `lib/features/search/presentation/screens/search_screen.dart` | Full library search bar + filter chip triggers | `REAL SEARCH PAGE` | Unchanged (`R4`) |
| Move to Folder sheet | `lib/features/home/presentation/sheets/move_to_folder_sheet.dart` | Modal sheet folder filter field | `SHEET FILTER` | Unchanged (`R3`) |
| OCR Language Picker sheet | `lib/features/ocr_languages/presentation/sheets/language_picker_sheet.dart` | Modal sheet language filter field | `SHEET FILTER` | Unchanged (`R3`) |
| PDF Source Picker sheet | `lib/features/pdf_tools/presentation/sheets/pdf_source_picker_sheet.dart` | Modal sheet PDF source filter field | `SHEET FILTER` | Unchanged (`R3`) |
| Tag Picker sheet | `lib/features/tags/presentation/sheets/tag_picker_sheet.dart` | Modal sheet tag filter field | `SHEET FILTER` | Unchanged (`R3`) |

*(All `AppTextField` / `TextField` form inputs in dialogs, forms, rename/merge/export/signature/annotation/feedback/QR generator screens are data entry inputs, not search bars.)*

### Avatars & Profile Circles
| Widget / Screen | Source File | Usage | Classification | Action |
|---|---|---|---|---|
| `AppTopBar` & Home caller | `lib/core/widgets/navigation/app_top_bar.dart`, `home_screen.dart`, `components_page.dart` | `showAvatar`, `onAvatarTap`, `avatarUrl` trailing circle | `CHROME` | **Remove parameters & circle (`R5`)** |
| Premium Paywall header | `lib/features/premium/presentation/screens/premium_screen.dart` | Trailing `person_rounded` circle in header | `CHROME` | **Remove circle; add `SizedBox(width: 48)` balancer (`R5`, Amendment `a`)** |
| App Drawer header | `lib/core/widgets/navigation/drawer_header_signed_in.dart`, `app_drawer.dart` | Signed-in user profile photo / fallback | `CONTENT` | Keep untouched (`R5`) |
| Account screen | `lib/features/account/presentation/screens/account_screen.dart` | Account profile circle (signed-in/out) | `CONTENT` | Keep untouched (`R5`) |
| Backup Sync account card | `lib/features/backup/presentation/widgets/backup_account_and_settings.dart` | Google Drive account initials `CircleAvatar` | `CONTENT` | Keep untouched (`R5`) |
| QR vCard contact card | `lib/features/qr/presentation/sheets/qr_result_sheet_bodies.dart` | Scanned contact initials `CircleAvatar` | `CONTENT` | Keep untouched (`R5`) |
| Status/icon badges | `local_backup_card.dart`, `trash_info_banner.dart`, `ChoiceChip.avatar` | Icon badge containers (not user avatars) | `NON-AVATAR` | Keep untouched |

---

## 2. Rules & Decisions

- **`R1` & `R6` (Home Top Bar & Launcher Removal):** `HomeScreen` removes `AppSearchField` (along with its trailing `tune_rounded` filter icon; **`R7`:** filters remain reachable inside `/search`). Home top bar contains only: hamburger (`Menu`), `"Doc Scanner"` title, `PRO` pill, `Search` icon (`48 dp`, `tooltip: 'Search'` -> `/search`), and three-dot `More options` menu. Fits `360 dp` at `1.3x` text scale with 0 overflows.
- **`R2` (`ExpandableSearchTitleBar`):** Extract `OcrLanguageManagerScreen`'s exact collapsible pattern (Answer 1): `BackTitleBar` + trailing `Search` / `Close` `IconCircleButton` (`tooltip: 'Search'` when closed, `'Close search'` when open, min `48x48` dp target) that reveals `AppSearchField` in a strip directly below `BackTitleBar` while keeping the title visible. Closing via button or system Back (`PopScope`) clears query text, closes search, and restores the full unfiltered list; a second Back press pops the route. Deep links / gallery entries with non-empty `?q=` open with the field already revealed.
- **`R5` & Amendment `a` (Chrome Avatar Removal):** Delete `showAvatar`, `onAvatarTap`, and `avatarUrl` from `AppTopBar`. Remove trailing `person_rounded` circle from `PremiumScreen` header and pair the close `IconButton` with a trailing `const SizedBox(width: 48)` so `"Premium Paywall"` remains centered at `360 dp` / `1.3x`.
- **`R8` & Answer 2 (Home Always Renders Normal Sections):**
  - Remove the full-screen `EmptyState` branch (illustration + `"ON-DEVICE EDGE PROCESSING"` footer) from `HomeScreen`.
  - Keep `buildHomeSections` order unchanged: `ConnectivityBanner` -> `InfoBanner` ("Edge OCR Active") -> `HomeToolsRow` (if `toolsShortcut`) -> `HomeTagsRow` (if `tags`) -> `HomeFavouritesRow` (if applicable) -> `HomeFoldersSection` -> `HomeDocumentsSection`.
  - **`HomeFoldersSection`:** Always shows the header (`Folders`, `CountBadge`, and `48 dp` `New folder` `IconButton`, `tooltip: 'New folder'`). With `0` folders, omits grid tiles cleanly.
  - **`HomeDocumentsSection`:** Always shows the header (`Documents`, `CountBadge`, Sort chip) unless `recentHidden` (`"Recent documents are hidden"` keeps precedence per Answer 2) or `activeTag != null` (`"No documents with this tag"` stays unchanged). When `documents.isEmpty && activeTag == null`, renders `HomeEmptyHint` (`lib/features/home/presentation/widgets/home_empty_hint.dart`): compact card with existing copy (`"Scan your first document"`, `"Digitize receipts, ID cards, notes, or import existing files effortlessly."`, and tappable hint rows `"Tap camera to scan"` -> `/camera` & `"Tap + to import files"` -> `AddDocumentSheet.show`), zero illustration, zero footer.

---

## 3. Home Layout Comparison

| Slot | Before (UI v1) | After (UI v2) |
|---|---|---|
| Top Bar | Hamburger, `"Doc Scanner"`, `PRO`, Search, More, Avatar circle | Hamburger, `"Doc Scanner"`, `PRO`, Search (`48 dp`), More (NO avatar) |
| Below Top Bar | Populated: `AppSearchField` + Filter icon (`LAUNCHER`) -> Banner -> Sections | Always: `InfoBanner` -> Tools -> Tags -> Favourites -> `HomeFoldersSection` -> `HomeDocumentsSection` |
| Empty Library (`0` folders, `0` docs) | Replaced body with centered `EmptyState` illustration + `"ON-DEVICE EDGE PROCESSING"` footer (no Tools, no Banner, no Folder create button) | Full normal Home sections + `Folders (0)` header w/ `New folder` (`48 dp`) + `Documents (0)` header w/ compact `HomeEmptyHint` + DualPillFab |

---

## 4. Affected Files, Gallery & Tests

- **New:** `lib/core/widgets/navigation/expandable_search_title_bar.dart`, `lib/features/home/presentation/widgets/home_empty_hint.dart`, `test/ui_v2_cleanup_test.dart`, `docs/UI_CHANGES_V2.md`.
- **Modified:** `app_top_bar.dart`, `components_page.dart`, `ocr_language_manager_screen.dart`, `home_screen.dart`, `home_folders_section.dart`, `home_documents_section.dart`, `premium_screen.dart`, `help_screen.dart`, `pdf_tools_hub_screen.dart`, `app_language_screen.dart`, `gallery_entries.dart`, affected test files, and only the goldens that actually fail under `layout_goldens_test.dart` (expected: `01_home_list`, `02_home_grid`, `03_home_empty`, `17_premium`, `34_pdf_tools_hub`, `41_dark_home`, `44_dark_premium`; `28_ocr_languages` must remain pixel-identical).
