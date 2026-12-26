# Design Spec: UI v3, iOS-style redesign

> Replaces the mockups in `mockups/` as the visual reference for every screen.
> The mockups still describe which content and actions a screen has.
> Tests that hold these rules: `test/ui_v3_style_guard_test.dart`,
> `test/theme_contrast_test.dart`.

## 1. Rules

- No gradients, no blur or glow, no coloured shadows, no indigo or violet.
- No decorative borders or divider lines. Separate with canvas against
  surface, fill and spacing.
- A line is allowed only where it has a job: crop frame and handles, camera
  guides, signature and annotation handles, selected colour swatch, document
  page edge, keyboard focus. Each file that draws one is listed with a reason
  in the guard test.
- Presentation only. A redesign never removes a route, action, state or label.

## 2. Colour

| Token | Light | Dark | AMOLED |
|---|---|---|---|
| Canvas | F2F3F5 | 0B0C0E | 000000 |
| Surface: cards, sheets, dialogs | FFFFFF | 191B1F | 111214 |
| Fill: fields, icon tiles, grey buttons | ECEDF0 | 272A30 | 1E2024 |
| Text | 14171C | F4F5F7 | F4F5F7 |
| Muted text | 5F6570 | A3A9B3 | A3A9B3 |
| Control: switch, slider, progress | 2673D1 | 4C9BF5 | 4C9BF5 |
| Switch off | D3D6DB | 434851 | 434851 |
| Destructive on tint | B42323 on FCE8E8 | FF7B7B on 3B1D1F | same as dark |
| Success on tint | 1C6B3A on E3F4E8 | 8BDBA5 on 17341F | same as dark |
| Amber on tint | 7A4B00 on FFF0CF | F5CB73 on 3A2C0C | same as dark |

Link text is 1F66BD in light mode so that it also passes 4.5:1 on grey.

**Accents.** Stored keys do not change. `graphite` is shown as Black and is the
default for a fresh install and for Reset. `violet` is shown as Teal. `indigo`
(Blue) was removed at the owner's request on 2026-12-26: the key is retired, a
saved value loads as Black, and it must not be reused. Black and Ocean are free.
Ocean, Emerald, Sunset and Rose keep their colours. Under
Black, controls and links are blue; under any other accent they use that accent.
Black turns near-white in dark and AMOLED, so content on it always comes from
`docColors.onAccent` or `colorScheme.onPrimary`, never a fixed white.

## 3. Shape, type and shadow

- Radius: thumbnail 10, icon tile 12 to 14, field 16, card 20, grouped list 22,
  dialog 28, sheet top and drawer 32. Buttons, chips and round buttons are pills.
- Inter: large title 32/700, sheet title 22/700, section title 20/700, row title
  16, body 15 to 16, secondary 13, labels 12 or larger. No all-caps labels.
- Cards and rows are flat. Only floating parts (scan pill, menus, dialogs) carry
  the one neutral shadow in `AppShadows`.

## 4. Shared parts

| Part | Use |
|---|---|
| `PrimaryButton`, `SecondaryButton` | Black or accent pill; grey pill, never outlined |
| `AppChoiceChip` | 40 high pill, selected is filled |
| `BackTitleBar` | Round buttons, centred title; `large` title on root and settings screens |
| `SettingsSection`, `SettingsTile` | Grouped white card with icon tile rows |
| `RadioTile`, `SheetOptionTile` | Option rows; selected is filled with a check |
| `AppBottomSheet`, `AppDialog`, `DialogActionRow` | One base each |
| `ToolDock` | Floating bottom tools on viewer and editors |
| `SurfaceTheme` | Turns fields, chips and grey buttons grey inside a white card |

`docColors.controlFill` is white on canvas and grey inside `SurfaceTheme`. Wrap a
new white card in `SurfaceTheme` when it holds a field, chip or grey button.

## 5. Decisions that differ from the first brief

- Crop frame and handles are blue 2673D1, because white vanished on white paper.
- Scan review and arrange follow the app theme instead of always being light.
- PDF page sheets stay light in every theme, because they are document content.

## 6. Checklist

Every item is on the new style and was looked at on the emulator.

### about

- [x] AboutScreen (screen)

### account

- [x] AccountScreen (screen)
- [x] DeleteAccountScreen (screen)
- [x] DeleteProgressDialog (dialog)

### annotation

- [x] AnnotationEditorScreen (screen)
- [x] TextAnnotationDialog (dialog)

### app_lock

- [x] AppLockSettingsScreen (screen)
- [x] LockScreen (screen)
- [x] PinSetupScreen (screen)
- [x] PinVerifyScreen (screen)
- [x] ForgotPinSheet (sheet)

### auth

- [x] SignInScreen (screen)

### backup

- [x] BackupSyncScreen (screen)
- [x] AutoBackupFrequencySheet (sheet)
- [x] RestoreSheet (sheet)
- [x] RestoreProgressDialog (dialog)

### camera

- [x] CameraScreen (screen)
- [x] ScanQualitySheet (sheet)
- [x] BookModeDialog (dialog)
- [x] IdCardModeDialog (dialog)
- [x] OcrModeDialog (dialog)
- [x] PhotoSizeDialog (dialog)

### document_viewer

- [x] PageManagerScreen (screen)
- [x] PostScanViewerScreen (screen)
- [x] SavedDocumentViewerScreen (screen)
- [x] DocumentDetailsSheet (sheet)
- [x] DocumentMoreOptionsSheet (sheet)
- [x] PdfMoreOptionsSheet (sheet)
- [x] EditVersionDialog (dialog)

### drawer

- [x] DrawerPreviewScreen (screen)

### export

- [x] ExportHostScreen (screen)
- [x] ExportSuccessScreen (screen)
- [x] ExportSheet (sheet)
- [x] ExportProgressDialog (dialog)
- [x] SetPasswordDialog (dialog)

### folders

- [x] FolderDetailScreen (screen)
- [x] FolderOptionsSheet (sheet)
- [x] NewFolderSheet (sheet)
- [x] DeleteFolderDialog (dialog)
- [x] RenameFolderDialog (dialog)

### help

- [x] HelpScreen (screen)

### home

- [x] HomeScreen (screen)
- [x] AddDocumentSheet (sheet)
- [x] DocumentOptionsSheet (sheet)
- [x] MoveToFolderSheet (sheet)
- [x] SelectionMoreSheet (sheet)
- [x] SortSheet (sheet)
- [x] BulkDeleteDialog (dialog)
- [x] MergeDialog (dialog)

### import_export

- [x] DocumentImportExportScreen (screen)
- [x] ImportPickerSheet (sheet)
- [x] ImportSummaryDialog (dialog)

### legal

- [x] LegalScreen (screen)

### library

- [x] AllDocumentsScreen (screen)
- [x] FavouritesScreen (screen)
- [x] LibraryDocumentDetailsSheet (sheet)

### local_backup

- [x] LocalBackupScreen (screen)

### ocr

- [x] OcrResultScreen (screen)

### ocr_languages

- [x] OcrLanguageManagerScreen (screen)
- [x] LanguagePickerSheet (sheet)
- [x] MobileDataDownloadDialog (dialog)
- [x] DeleteLanguageDialog (dialog)

### onboarding

- [x] OnboardingScreen (screen)
- [x] PermissionsScreen (screen)
- [x] SplashScreen (screen)

### pdf_tools

- [x] CompressPdfScreen (screen)
- [x] ImagesToPdfScreen (screen)
- [x] MergePdfScreen (screen)
- [x] PageSizeScreen (screen)
- [x] PdfToolsHubScreen (screen)
- [x] PdfViewerScreen (screen)
- [x] RotateDeletePagesScreen (screen)
- [x] SplitPdfScreen (screen)
- [x] TextToPdfScreen (screen)
- [x] ToolResultScreen (screen)
- [x] GoogleDriveLinkSheet (sheet)
- [x] ImagePickerSheet (sheet)
- [x] PdfSourcePickerSheet (sheet)
- [x] ZipExportSheet (sheet)
- [x] AddPasswordDialog (dialog)
- [x] InsertImagesDialog (dialog)
- [x] PdfHelpDialog (dialog)
- [x] SimulatedJobDialog (dialog)
- [x] UnlockDialog (dialog)

### premium

- [x] PremiumScreen (screen)

### qr

- [x] QrGeneratorScreen (screen)
- [x] QrHistoryScreen (screen)
- [x] QrResultSheet (sheet)

### scan_review

- [x] AdjustScreen (screen)
- [x] ArrangePagesScreen (screen)
- [x] ReviewScanScreen (screen)
- [x] CropShapeSheet (sheet)
- [x] FilterBottomSheet (sheet)
- [x] DeletePageDialog (dialog)
- [x] DiscardScanDialog (dialog)
- [x] DocNameDialog (dialog)

### search

- [x] SearchScreen (screen)
- [x] SearchFiltersSheet (sheet)

### settings

- [x] AppLanguageScreen (screen)
- [x] PdfSettingsScreen (screen)
- [x] SavedEmailsScreen (screen)
- [x] SettingsScreen (screen)
- [x] ToEmailSheet (sheet)
- [x] ColorFilterDialog (dialog)
- [x] DateFormatDialog (dialog)
- [x] NameFormatDialog (dialog)
- [x] RecentCountDialog (dialog)
- [x] ScanQualityDialog (dialog)
- [x] ThemeSelectDialog (dialog)

### signature

- [x] SignPlacementScreen (screen)
- [x] SignatureManagerScreen (screen)
- [x] SignaturePadSheet (sheet)

### storage

- [x] StorageScreen (screen)

### support

- [x] FeedbackScreen (screen)
- [x] RateAppDialog (dialog)

### system_states

- [x] NotFoundScreen (screen)
- [x] SystemGalleryPreviewScreen (screen)

### tags

- [x] ManageTagsScreen (screen)
- [x] TagEditorSheet (sheet)
- [x] TagPickerSheet (sheet)
- [x] DeleteTagDialog (dialog)

### themes

- [x] ThemesScreen (screen)

### trash

- [x] TrashScreen (screen)
- [x] TrashItemOptionsSheet (sheet)

### watermark

- [x] WatermarkScreen (screen)

### Shared parts

- [x] AppBottomSheet (sheet base)
- [x] AppDialog, ConfirmDialog, RadioDialog, JobProgressDialog, JobFailedDialog,
  LowStorageDialog (dialog base)
- [x] AppDrawer, PageManagerActionDrawer, PdfToolkitDrawer, HomeOverflowMenu
  (files under `sheets/` that are drawers or a menu, so not in the sheet count)
- [x] AppTopBar, BackTitleBar, ExpandableSearchTitleBar
- [x] ToolDock
- [x] Snackbars, banners, empty and error views, skeletons

**Totals:** 61 screens, 31 sheets, 33 dialogs, plus shared parts.
