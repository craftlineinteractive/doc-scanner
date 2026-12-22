# Doc Scanner — UI Changes V2 (`ui-v2`)

> **Tag:** `ui-v2` (following `ui-complete` and `logic-w1-04` on `main`)  
> **Design Spec:** [UI_V2_home_cleanup.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/design_specs/UI_V2_home_cleanup.md)

---

## 1. Summary of Owner-Requested Changes

Three deliberate UI updates were made after Phase 1 (`ui-complete`) to streamline Home, standardize page-level search, and remove redundant chrome avatars:

| # | Change | Previous (`ui-complete`) | New (`ui-v2`) | Files |
|---|---|---|---|---|
| 1 | **Remove Home Launcher Search Bar & Standardize Page Filter Search** | `HomeScreen` rendered a read-only `AppSearchField` + filter icon pill below the banner. `HelpScreen`, `PdfToolsHubScreen`, and `AppLanguageScreen` rendered static body `AppSearchField` inputs. | Removed `AppSearchField` from `HomeScreen` (top-bar `Search` `48 dp` icon -> `/search` remains; filters live in `/search`). Extracted `ExpandableSearchTitleBar` from `OcrLanguageManagerScreen` and adopted it in `HelpScreen`, `PdfToolsHubScreen`, and `AppLanguageScreen`. | `expandable_search_title_bar.dart`, `ocr_language_manager_screen.dart`, `home_screen.dart`, `help_screen.dart`, `pdf_tools_hub_screen.dart`, `app_language_screen.dart` |
| 2 | **Remove Chrome User Avatars** | `AppTopBar` exposed `showAvatar`, `onAvatarTap`, and `avatarUrl`; `PremiumScreen` header showed a trailing `person_rounded` circle. | Deleted avatar parameters from `AppTopBar`; replaced `PremiumScreen` trailing avatar circle with `const SizedBox(width: 48)` to keep `"Premium Paywall"` centered at 360 dp / 1.3x scale. Content avatars in Drawer, Account, Backup, and QR vCard are untouched. | `app_top_bar.dart`, `home_screen.dart`, `premium_screen.dart`, `components_page.dart` |
| 3 | **Empty Home Shows Normal Layout + Folder Create** | Empty Home replaced the entire body with a centered `EmptyState` illustration + `"ON-DEVICE EDGE PROCESSING"` footer, hiding the banner, tools shortcut, `Folders` header, and `New folder` button. | Removed full-screen `EmptyState` & footer from `HomeScreen`. Home always shows normal sections (`InfoBanner`, `HomeToolsRow`, `HomeTagsRow`, `HomeFavouritesRow`, `HomeFoldersSection` w/ `Folders (0)` + double-tap-guarded `New folder` `48 dp` button, and `HomeDocumentsSection` w/ `Documents (0)` + compact `HomeEmptyHint`). `"Recent documents are hidden"` retains precedence when recent docs are off. Scoped `/home/empty` to an empty `LibraryStore`. | `home_screen.dart`, `home_folders_section.dart`, `home_documents_section.dart`, `home_empty_hint.dart`, `new_folder_sheet.dart`, `home_providers.dart`, `app_router.dart` |

*(Intentional exceptions preserved unchanged: `SearchScreen`, the 4 modal sheet filters `MoveToFolderSheet`, `LanguagePickerSheet`, `PdfSourcePickerSheet`, `TagPickerSheet`, `PdfViewerScreen` search bar, and `PageManagerScreen` search view.)*

---

## 2. Regenerated Goldens (`7 / 48` Changed)

All 48 layout goldens (`test/goldens/layout_goldens_test.dart`, 360x800, 1.0 DPR, Ahem font) were executed after UI v2 code changes. **41 passed unchanged** (including `28_ocr_languages.png` and `25_home_selecting.png`). Only the **7** expected goldens affected by the three changes were regenerated one by one:

1. `01_home_list.png` — Home search bar & top-bar avatar removed.
2. `02_home_grid.png` — Home search bar & top-bar avatar removed.
3. `03_home_empty.png` — Normal Home sections + `Folders (0)`/`New folder` + `HomeEmptyHint`, scoped to empty `LibraryStore`.
4. `17_premium.png` — Top-right chrome avatar removed (`SizedBox(width: 48)` spacer added).
5. `34_pdf_tools_hub.png` — Body `AppSearchField` moved into `ExpandableSearchTitleBar` top-bar icon.
6. `41_dark_home.png` — Dark Home search bar & top-bar avatar removed.
7. `44_dark_premium.png` — Dark Premium chrome avatar removed.

Total size across all 48 golden PNGs: **`845,945` bytes** (`~0.81 MB`, under the 3 MB cap).

---

## 3. Emulator Verification Summary (`emulator-5554`, Debug APK)

| Check | Result | Notes |
|---|---|---|
| Demo Home (Light, Dark, 1.3x scale) | `PASS-TOUCH` | No inline search field, no top-bar avatar; `Search` icon -> `/search` -> Back returns to Home; zero overflow at 1.3x scale. |
| Empty Home (`Open app with empty data`) | `PASS-TOUCH` | Shows normal sections, `Folders (0)` + `New folder`, `Documents (0)` + `HomeEmptyHint`; `"Tap + to import files"` opens `AddDocumentSheet`; rapid double-tap opens 1 `New Folder` sheet; created `ReceiptsUIv2` persisted across `am force-stop`. |
| Deep links w/ & w/o `?q=` (`Help`, `PDF Hub`, `App Language`) | `PASS-TOUCH` | All 6 routes verified: collapsed without `?q=`, expanded + filtered with `?q=`; `KEYCODE_BACK` closes expanded search & restores list before popping route. |
| `OcrLanguageManagerScreen` | `PASS-TOUCH` | Visually & interactively unchanged after `ExpandableSearchTitleBar` extraction. |
| `PremiumScreen` (`1.0x` & `1.3x`) | `PASS-TOUCH` | Chrome avatar absent, title centered, zero overflow at `1.3x` scale. |
| Content avatars (`Drawer`, `Account`, `Backup`) | `PASS-TOUCH` | User avatars & initials remain intact in content surfaces. |
