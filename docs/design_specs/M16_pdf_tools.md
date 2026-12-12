# Design Spec — M16: PDF Tools Suite & Hub

## 1. Purpose & Style Anchors
M16 implements the interactive UI screens, sheets, dialogs, and hub behind the PDF Toolkit (`06_pdf_tools`) using the existing Doc Scanner design system:
- **Style Anchors**: `PdfToolkitDrawer` (M6 tile matrix), `ExportSheet` & `ExportSuccessScreen` (M13 options, validation, progress & result), `PageManagerScreen` & `ArrangePagesScreen` (M4/M5 3-column page grids & drag reorder), `SettingsScreen` (grouped cards & switches), and `WatermarkScreen` (live preview + controls card + sticky bottom bar).
- **Tokens**: `AppColors` / `DocColors` (surface, hairline, primaryTint, success/warning/destructive), `AppTypography` (Inter), `AppSpacing` (`screenMargin`, `md`, `sm`, `xs`), `AppRadii` (`roundedCard`, `roundedPill`), `AppShadows.level1` (light mode only).
- **Icons**: `Symbols` (`material_symbols_icons`) rounded outline only, 24px default.
- **Constraints**: UI only, in-memory mock state behind `PdfToolsRepository` + `PdfPasswordChecker`, <= ~200 lines per file, >= 48dp touch targets, `0` hardcoded non-painter colours/sizes, no timers left pending in tests.

---

## 2. Shared Pattern & Reusable Components
### Tool Screen Pattern
All full-screen PDF tool routes (`MergePdfScreen`, `SplitPdfScreen`, `CompressPdfScreen`, `PageSizeScreen`, `RotateDeletePagesScreen`, `ImagesToPdfScreen`, `TextToPdfScreen`) share:
1. `BackTitleBar(title: <Tool Name>)` (with optional Undo/Redo/Select-all actions where applicable).
2. Scrollable body (`ListView` / `CustomScrollView` / `SingleChildScrollView`) with `PdfSourceCard` (`name` ellipsized 1-line, `"12 pages • 3.4 MB"`, `"Change"` `TextActionButton`) when operating on a single PDF.
3. Tool controls in `Container(color: surface, borderRadius: AppRadii.roundedCard, border: hairline, boxShadow: level1)`.
4. Sticky bottom bar (`SafeArea(top: false)`) with optional one-line validation reason (`destructiveText`) read before the full-width `PrimaryButton` (disabled when invalid).
5. If opened without a `sourceId`, `PdfSourcePickerSheet` opens on first frame; dismissing without selection pops the route.

### Shared Pickers, Dialogs & Result
- **`PdfSourcePickerSheet`** (`AppBottomSheet`, tall): title `"Choose PDF"`, `AppSearchField`, `ListView.builder` rows with PDF icon badge, name, `"12 pages • 3.4 MB"`, lock icon + `"Locked"` `StatusChip` for encrypted sources, single-tap or multi-select checkboxes + `"Add (N)"` primary button; `"No PDFs found"` empty state; footer `"Browse files"` -> `"Browsing files is coming later"` snackbar.
- **`ImagePickerSheet`** (`AppBottomSheet`, tall): title `"Choose images"`, 3-column `GridView.builder` of 18 mock images (`IMG_001`..`IMG_018` with `MockDocumentPage` thumbnails), numbered selection badges in tap order, counter, `"Add (N)"` button (disabled at 0; limit banner at 100), footer `"Take photo"` -> `AppRoutes.camera`.
- **`UnlockDialog`** (`AppDialog`, keyboard-safe): title `"Enter password"`, subtitle `<fileName>`, obscured `AppTextField` with show/hide toggle (`48dp`), `"Incorrect password. Try again."` error text, `"Cancel"` & `"Unlock"` (disabled when empty). Success adds `sourceId` to `unlockedPdfIdsProvider`.
- **`SimulatedJobDialog`**: reuses `ExportProgressDialog` refactored to accept `(title, progress, errorReason, onCancel, onClose, onRetry)` so Export and PDF Tools share one modal implementation.
- **`ToolResultView`** (`lib/core/widgets/feedback/tool_result_view.dart`): shared by `ExportSuccessScreen` and `ToolResultScreen` (animated green check circle, heading, single-file card OR `"N files created"` file list, size/pages/extra line, `"Downloads / Doc Scanner"` + copy icon, `"Open"` / `"Share"` / `"Back to home"`, Drive card/chip).

---

## 3. Screens & Flows
1. **`PdfToolsHubScreen`** (`AppRoutes.pdfToolsHub`): `BackTitleBar("PDF Tools")`, `AppSearchField` filtering tiles by name (`EmptyState` `"No tools found"` on 0 matches), 5 sections (`Organise`, `Optimise and protect`, `Create`, `Convert`, `Open`) reusing `PdfToolTile`. PDF-requiring tools open `PdfSourcePickerSheet` first; `Image to PDF` and `Text to PDF` open directly; `Open PDF` opens `PdfSourcePickerSheet` (with unlock gate) then `AppRoutes.pdfViewer`.
2. **`MergePdfScreen`** (`AppRoutes.mergePdf`): `ReorderableListView.builder` (48dp drag handle, number badge, name, pages/size, remove icon, tappable `"Locked"` chip -> `UnlockDialog`), `"+ Add PDFs"` `SecondaryButton`, live summary card (`"4 files • 46 pages • about 10.5 MB"`), `"Merged file name"` with `.pdf` suffix, `"Merge PDFs"` CTA.
3. **`SplitPdfScreen`** (`AppRoutes.splitPdf`): `PdfSourceCard`, `SegmentedPill` (`Ranges`, `Every N`, `Each page`, `Pick pages`), mode-specific controls (`AppTextField` for ranges, numeric stepper/field for `Every N`, info line for `Each page`, 3-column `GridView` + Select all/Clear for `Pick pages`), output filename preview (up to 5 + `"+ N more"`), `"Split PDF"` CTA -> multi-file `ToolResultScreen`.
4. **`CompressPdfScreen`** (`AppRoutes.compressPdf`): `PdfSourceCard`, 3 selectable cards (`Light`, `Recommended` preselected with chip, `Maximum` with `"Images may look softer"` warning), result preview card (`"3.4 MB -> about 1.9 MB"`, `"Saves 44%"` in `successText`), `"Keep text searchable"` `AppSwitch`, already-optimised `InfoBanner` (<5% saving), `"Compress PDF"` CTA.
5. **`PageSizeScreen`** (`AppRoutes.pdfPageSize`): `PdfSourceCard`, live `CustomPaint` page/content preview driven by `fitRect`, preset chips (`A4`, `A5`, `Letter`, `Legal`, `Custom`), Custom width/height mm fields with validation (`50..1000 mm`), Orientation `SegmentedPill`, Fit `SegmentedPill` (`Fit`, `Fill`, `Stretch`) + description, Margin chips (`None`, `Small`, `Large`), `"Apply page size"` CTA.
6. **`RotateDeletePagesScreen`** (`AppRoutes.pdfPages`): `BackTitleBar("Rotate / Delete")` with `Select all`, 3-column `GridView.builder` of rotatable/dimmable `PageThumbnailCard`s with number & trash badges + Restore action, live selection count, bottom toolbar (`Rotate left`, `Rotate right`, `Delete`, `Restore`, `Undo`, `Redo`, tooltips + `48dp`), summary line, `"Save changes"` CTA, `ConfirmDialog("Discard changes?")` on close with unsaved edits.
7. **`AddPasswordFlow` & `UnlockPdfFlow`**: helper flows from Toolkit/Hub. `AddPasswordFlow` checks `isEncrypted` (snackbar `"This PDF already has a password"`), gates on `isPremiumProvider` (free -> `/premium?plan=yearly`, premium -> `SetPasswordDialog`), runs job -> `"Password added"` (`<name>_protected.pdf`). `UnlockPdfFlow` shows `AppDialog("This PDF isn't password protected.")` if unencrypted, else `UnlockDialog` -> job -> `"Password removed"` (`<name>_unlocked.pdf`).
8. **`ImagesToPdfScreen`** (`AppRoutes.imagesToPdf`): header `"Images (N)"`, `"+ Add images"` (`ImagePickerSheet`), `ReorderableListView.builder` of selected images, Page Size / Orientation / Margin / Quality chips (with live MB estimates), file name + `.pdf` suffix, summary, `"Create PDF"` CTA.
9. **`TextToPdfScreen`** (`AppRoutes.textToPdf`): multi-line `AppTextField` (`0/20000` counter, keyboard-safe), `"Import .txt"` action, Font Size / Page Size / Margin chips, `"About N pages"`, debounced first-page `MockDocumentPage`-style text preview, file name, `"Create PDF"` CTA.
10. **`ZipExportSheet`** (`AppBottomSheet`): source summary, 3 `RadioTile`s (`Page images (JPG)`, `Page images (PNG)`, `Original PDF` with estimates), `.zip` file name, info line, `"Cancel"` / `"Create ZIP"` -> `"ZIP created"`.
11. **`AddImagesToPdfFlow`**: source picker -> `ImagePickerSheet` -> `"Insert images"` `AppDialog` (`At the end` / `After page` `1..pageCount`) -> job -> `"Pages added"`.
12. **Share Rows**: `"Share as Long Image"` opens `ExportSheet` (JPG + merge-long-image on). `"Share via Google Drive link"` (renamed from `"Share via Secure Doc Scanner Link"` because Doc Scanner never stores files on its own servers) opens an `AppBottomSheet` explaining Google Drive-only storage with `"Cancel"` / `"Continue"` (signed-in -> `"Drive sharing is coming later"`, signed-out -> `AppRoutes.signIn`).
