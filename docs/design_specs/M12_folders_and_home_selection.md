# Milestone M12 Design Specification: Folders, Home Selection, Sort, Merge & Document Options

**Status:** Approved baseline for M12 implementation  
**Scope:** UI-only over an in-memory `LibraryStore` (`Notifier`/`NotifierProvider`), paired with `NameValidator`, `SortOption`, and best-effort `TrashNotifier` sync. No persistence, real file I/O, or new packages.  
**Style Anchors:** Home (`01_home`), Trash selection mode (`08_trash`), Settings dialogs (`09_settings`), Search Filters sheet (`12_search`).  

---

## 1. Core Design Tokens & Shared Behavior
- **Surfaces & Palette:** `AppColors.canvas` (`#F4F6FA`) background, `AppColors.surface` (`#FFFFFF`) cards/sheets/bottom bars, `AppColors.primary` (`#4F46E5`) actions, `DocColors` category accents (extended with `amber`, `sky`, `violet`, `slate` for light and dark themes), `DocColors.hairline` borders, `AppShadows.level1` / `AppShadows.level2`.
- **Typography & Spacing:** `AppTypography` (`headlineMd`, `titleMd`, `bodyMd`, `bodySm`, `labelMd`, `labelSm`), `AppSpacing` (`xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 24), `AppRadii` (`input` 12, `card` 16, `sheet` 28, `pill` 9999).
- **Accessibility & Layout Rules:** Minimum 48x48 dp touch targets; semantic labels/tooltips on all icon-only controls; `Semantics(selected/checked)` on selectable cards, radio rows, swatches, and icons; keyboard-safe scrollable sheets/dialogs tested at 360x640, 360x800, 430x932, `textScale 1.3`, and Dark mode; `MediaQuery.disableAnimations` respected.

---

## 2. State, Validation & Sort Architecture
- **`NameValidator` (`lib/core/utils/name_validator.dart`):** Pure Dart helper trimming input, rejecting empty/whitespace (`"Enter a name"`), >40 chars (`"Name is too long (max 40 characters)"`), forbidden chars `/ \ : * ? " < > |` (`"Name can't contain / \ : * ? \" < > |"`), and case-insensitive duplicates in scope (`"A folder with this name already exists"` / `"A document with this name already exists in this folder"`).
- **`SortOption` (`lib/features/home/domain/sort_option.dart`):** `dateNewest` (`"Date"`), `dateOldest` (`"Date"`), `nameAsc` (`"Name"`), `nameDesc` (`"Name"`), `sizeLargest` (`"Size"`), `pagesMost` (`"Pages"`), with pure comparators.
- **`LibraryStore` (`lib/features/home/application/library_store.dart`):** Holds `{ folders, documents, lastUndo }` seeded from `homeRepositoryProvider` (7 root docs + 15 folder-seeded docs: Client Files 4, Property Docs 8, Personal IDs 3; respects `EmptyHomeRepositoryNotifier`). Supports create/rename/restyle/delete folder, move/rename/toggleFavorite/duplicate/delete/merge documents, and single-step undo of the latest destructive/move/merge action. Delete operations push corresponding `TrashItem`s into `trashProvider`.

---

## 3. Screens, Sheets & Dialogs (Widget Outlines)

### 3.1 `NewFolderSheet` (`AppBottomSheet`, create & edit modes)
- **Header:** `"New Folder"` (or `"Edit Folder"` in edit mode) + close `IconButton`.
- **Body (SingleChildScrollView + keyboard padding):**
  - `TextFormField`: label `"Folder name"`, hint `"e.g. Invoices"`, live `0/40` counter, `maxLength: 40` (`LengthLimitingTextInputFormatter`), auto-focus, `NameValidator` error in `docColors.destructive`.
  - `"Color"` label + `Wrap` of 8 circular swatches (48x48 tap area, 36px circle, check icon when selected): indigo (default), orange, emerald, rose, amber, sky, violet, slate.
  - `"Icon"` label + `Wrap` of 8 rounded-square icon tiles (48x48): folder (default), briefcase (`work_outline`), home, id card (`badge`), receipt, school, medical services, travel (`flight`).
  - Live preview card wrapping `FolderTile` showing live title (or `"Folder name"`), color, icon, and `"0 items"`.
- **Footer:** `SecondaryButton("Cancel")` + `PrimaryButton("Create"` / `"Save"`, disabled if invalid or empty). On create/save: updates `libraryStoreProvider`, closes sheet, optionally selects newly created folder when opened from Move picker, and calls `showAppSnackbar("Folder created")` / `"Folder updated"`.

### 3.2 `FolderDetailScreen` (`/folders/:id`)
- **Top Bar:** Normal mode uses `BackTitleBar` with back button, folder dot + folder name, subtitle `"<N> items"`, search `IconButton` (navigates to `/search?folder=<id>`), three-dot `IconButton` (opens `FolderOptionsSheet`). Selection mode swaps to Selection Top Bar (close `x`, `"<N> selected"`, select-all `IconButton`).
- **Controls Row (normal mode):** Sort chip showing current `folderSortProvider` short label (opens `SortSheet`) + `ViewModeToggleButton` (shares `homeViewModeProvider`).
- **Body:** `CustomScrollView` (sliver lazy list/grid of `DocumentListCard` / `DocumentGridCard` with optional selection checkbox overlay). Empty folder shows `EmptyState(showScanHints: false)` with `"This folder is empty"`, `"Scan or import documents into <Folder name>"`, `PrimaryButton("Scan")` -> `/camera`, `SecondaryButton("Import")` -> `AddDocumentSheet`.
- **Bottom Chrome:** `PopScope` intercepts back while selecting; normal mode shows Home's floating dual pill (`Camera` + `+`); selection mode shows `SelectionBottomBar`.

### 3.3 Folder & Document Dialogs / Sheets
- **`FolderOptionsSheet` (`AppBottomSheet`):** Header with `FolderTile`-style icon box + folder name & item count; list rows: `Rename` -> `RenameFolderDialog`, `Change color and icon` -> `NewFolderSheet(edit)`, `Select items` -> pushes/activates selection mode, `Delete folder` (destructive + subtitle `"Documents inside move to Trash"`) -> `DeleteFolderDialog`.
- **`RenameFolderDialog` (`AppDialog`):** `"Rename folder"` + prefilled validated text field + `"Cancel"` / `"Save"` (disabled while invalid).
- **`DeleteFolderDialog` (`ConfirmDialog.destructive`):** `"Delete '<name>'?"`, body `"<N> documents will be moved to Trash. This can be undone for 30 days."` (singular `"1 document..."`, or `"This folder is empty."` when 0), `"Cancel"` / `"Delete"`.
- **`SortSheet` (`AppBottomSheet`):** `"Sort by"`, 6 `RadioTile` rows (`SortOption.values`), `"Cancel"` / `"Apply"`. Updates `homeSortProvider` / `folderSortProvider`.
- **`MoveToFolderSheet` (`AppBottomSheet`, tall):** `"Move to folder"`, `AppSearchField` (`"Search folders"`), `"New folder"` action row (opens `NewFolderSheet`, returns & selects new folder ID), scrollable `RadioListTile`/custom radio rows (`"Uncategorized"` root + matching folders with colored icon, name, count, `"Current"` tag when applicable), `"Cancel"` / `"Move"` (disabled if target equals current location of all selected docs). Calls `moveDocuments`, shows `"Moved <N> document(s) to <Folder>"` with `Undo`.
- **`DocumentOptionsSheet` (`AppBottomSheet`):** Header with `MockDocumentPage` thumbnail, title, `"<pages> pages • <size> MB"`; rows: `Open` (`/page-manager`), `Rename` (`DocNameDialog` with `NameValidator`), `Move to folder` (`MoveToFolderSheet`), `Add to favourites` / `Remove from favourites`, `Duplicate` (`"<name> (copy)"` + `"Document duplicated"`), `Delete` (destructive -> `BulkDeleteDialog` for single doc).

### 3.4 Selection Mode, `MergeDialog`, `BulkDeleteDialog` & More Sheet
- **Shared Selection Widgets (`lib/core/widgets/selection/`):** Extract reusable `SelectionActionBar` / `SelectionCheckbox` pattern consistent with Trash (`24px` circular indicator, `AppColors.primary` fill + check icon, `primaryTint` card highlight) and 5-action bottom bar (`AppColors.surface`, `AppShadows.level2`, gesture-bar safe padding) with icon + compact label: `Share` (coming later), `Merge` (enabled >= 2), `Move` (enabled >= 1), `Delete` (destructive, enabled >= 1), `More`.
- **`SelectionMoreSheet` (`AppBottomSheet`):** Small 3-row sheet: `Add to favourites` / `Remove from favourites` (smart label based on selection), `Duplicate`, `Export` (snackbar `"Export is coming later"`).
- **`MergeDialog` (`AppDialog`, scrollable):** Title `"Merge <N> documents"`, validated field `"New document name"` (prefilled `"Merged Document"`), bounded-height `ReorderableListView.builder` showing drag handle, `MockDocumentPage` thumb, lock icon if `isLocked`, title, page count; summary `"Total: <sum> pages"`; `AppSwitch` row `"Keep original documents"` (default `true`); `"Cancel"` / `"Merge"` (disabled while invalid).
- **`BulkDeleteDialog` (`ConfirmDialog.destructive`):** `"Move <N> document(s) to Trash?"`, `"You can restore them from Trash within 30 days."`, `"Cancel"` / `"Move to Trash"`. Confirms -> moves to trash, exits selection, shows `"<N> document(s) moved to Trash"` with `Undo`.
