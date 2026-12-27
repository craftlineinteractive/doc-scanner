# Project Progress Log: Doc Scanner UI

## Definition of Done
Every task must tick:
- [x] Code complete and follows AI_RULES.md
- [x] flutter analyze: 0 issues
- [x] flutter test: all pass
- [x] Installed and run on the emulator, no crashes, no overflow errors
- [x] Compared against mockup screen.png
- [x] progress.md updated
- [x] Committed with a Conventional Commit message (hash recorded)

## Session Status
- **Current Milestone**: Wave 2A done (image pipeline, page edges, crop, filters, edit settings). Next: live camera, multi-page scanning and crash recovery
- **W1-6 Rollback Start Commit (`logic-w1-05`):** `a6c3aa7f3ac708aa850200b921e9b0c6dc81cd8f` on `main` (Baseline: `dart analyze lib test` 0 issues; `flutter test -j 2` `798 passed, 5 skipped` in `2m23s`; Release APK `70,472,486` bytes; 3-run cold starts: Release median `965 ms` (`1323`, `965`, `829`), Debug median `3412 ms` (`4683`, `3412`, `2815`)).
- **Status**: `logic-w1-05` tagged on `a6c3aa7`; Step 0 W1-5 gap fixes (`b59f921` orphan warnings vs violations, `c237756` `dart_test.yaml` perf tag exclusion, [W1_05_verification.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/reports/W1_05_verification.md)) complete; plain `flutter test` passed 3x consecutively (`84.1s`, `80.2s`, `86.5s`).

## Milestone Checklist
- [x] **M0: Foundation & UI Gallery** (`4adb380`)
  - [x] Step 0: Onboard & inspection
  - [x] Step 1: Planning files (`task_plan.md`, `progress.md`)
  - [x] Step 2: Add core packages (`flutter_riverpod`, `go_router`, `material_symbols_icons`, `google_fonts`, `flutter_animate`, `shimmer`)
  - [x] Step 3: Rules file (`docs/AI_RULES.md`)
  - [x] Step 4: Folder structure setup
  - [x] Step 5: Constants (`app_strings.dart`, `app_assets.dart`, `app_durations.dart`, `app_limits.dart`)
  - [x] Step 6: Theme implementation (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_radii.dart`, `app_shadows.dart`, `doc_colors.dart`, `app_theme.dart`)
  - [x] Step 7: App & Router (`main.dart`, `app.dart`, `routes.dart`, `app_router.dart`, `placeholder_screen.dart`)
  - [x] Step 8: UI Gallery (`ui_gallery_screen.dart`)
  - [x] Step 9: Verification (`test/theme_test.dart`, `test/app_smoke_test.dart`, `flutter analyze`, `flutter test`)
- [x] **Workflow Setup (Part A)** (`acfc359`)
  - [x] A1: Git setup check & ignore cleanup
  - [x] A2: Permanent Rule 11 (Commits) in `docs/AI_RULES.md`
  - [x] A3: Permanent Rule 12 (Emulator testing) in `docs/AI_RULES.md`
  - [x] A4: Definition of Done checklist in `progress.md`
  - [x] A5: Verification & commit (`acfc359`)
- [x] **M1: Common Widgets UI Kit** (`9b28d5a`)
  - [x] Group 1: Mock visuals and buttons (`lib/core/widgets/mock/`, `lib/core/widgets/buttons/`)
  - [x] Group 2: Navigation and inputs (`lib/core/widgets/navigation/`, `lib/core/widgets/inputs/`)
  - [x] Group 3: Cards and chips (`lib/core/widgets/cards/`, `lib/core/widgets/chips/`)
  - [x] Group 4: Overlays and feedback (`lib/core/widgets/sheets/`, `dialogs/`, `feedback/`)
  - [x] Group 5: Camera widgets (`lib/core/widgets/camera/`)
  - [x] Group 6: Components page & integration (`lib/dev/ui_gallery/`, `/dev/components`)
- [x] **M2: Home & Drawer** (tagged `m2-home-drawer`)
  - [x] Models & dummy data: `ScanDocument`, `ScanFolder`, `DrawerUser`, mock repositories (`8b2ba0e`)
  - [x] Navigation Drawer: `AppDrawer`, signed-in & signed-out headers, accordion sections, preview screen (`d369388`)
  - [x] Home Screen: `HomeScreen`, `HomeFoldersSection`, `HomeDocumentsSection`, grid mode, empty onboarding state (`2cc7ffa`)
  - [x] Menus & sheets: `HomeOverflowMenu`, `AddDocumentSheet`, gallery routes integration (`2a01452`)
  - [x] Tests: 6 widget tests for home and drawer (`e12cff8`)
- [x] **M3: Camera & Modes** (tagged `m3-camera`)
  - [x] Models & state: `PhotoSize`, mock sizes, `CameraMode`, `FlashMode`, `CameraSettings`, `IdScanSides`, `BookScanType`, `photoSizeProvider` (`df88ae3`)
  - [x] Camera screen: `CameraScreen`, `CameraViewfinder`, `CameraBottomControls`, `CameraTopBar`, `SpiritLevelWidget`, `CameraGridOverlay`, `MockCameraBackground` (`a62fc9c`)
  - [x] Settings panel & sheets: `CameraSettingsPanel`, `SettingTile`, `ScanQualitySheet`, flash cycling (`2214a5f`)
  - [x] Mode dialogs: `IdCardModeDialog`, `BookModeDialog`, `PhotoSizeDialog`, `OcrModeDialog`, route params & UI Gallery entries (`78f7a40`)
  - [x] Tests: 7 widget tests in `test/camera_test.dart`, total 19 tests all passing (`5aba597`)
  - [x] Verification: Android emulator verification on `emulator-5554` (API 36), font scale 1.3 tested with 0 overflows, 0 unhandled exceptions
- [x] **M4: Scan Review & Adjust** (tagged `m4-scan-review`)
  - [x] Step 1: Session models & providers: `ScanPage`, `CropQuad`, `CropShape`, `ScanFilter`, `ScanSessionNotifier`, `ReviewUiNotifier` (`6fc4112`)
  - [x] Step 2: Adjust screen: `AdjustScreen`, `AdjustCanvas`, `AdjustControls`, `CropOverlay`, `CropMagnifier` (`c475438`)
  - [x] Step 3: Sheets & dialogs: `FilterBottomSheet`, `DocNameDialog`, `CropShapeSheet` (`4556a02`)
  - [x] Step 4: Review screen: `ReviewScanScreen`, `ReviewTopBar`, `ReviewBottomBar`, `ReviewCropBar`, `ReviewColorBar` (`efe9244`)
  - [x] Step 5: Arrange pages & dialogs: `ArrangePagesScreen`, `DeletePageDialog`, `DiscardScanDialog` (`69229f4`)
  - [x] Step 6: Tests: 7 widget tests in `test/scan_review_test.dart`, 26 total passing tests (`74535c1`)
  - [x] Step 7: Android emulator verification on `emulator-5554` (API 36), font scale 1.3 tested with 0 overflows, 0 unhandled exceptions
- [x] **M5: Document Viewers & Multi-Page Manager** (tagged `m5-document-viewer`)
  - [x] Step 1: Models & state: `ViewerToolTier`, `ViewerPage`, `SavedDocument`, `mockSavedDocuments`, `savedDocumentsProvider`, `activeDocumentIdProvider`, `viewerToolTierProvider` (`ae3dbb8`)
  - [x] Step 2: Post-scan viewer screen: `PostScanViewerScreen`, 3 tool tiers (main bar, 2nd-tier edit sub-toolbar with "Editing Page X/Y" banner, 3rd-tier elevated crop bar with `CropOverlay`), OCR preview panel (`8905cd4`)
  - [x] Step 3: Sheets & dialogs: `PostScanMoreOptionsSheet`, `DocumentDetailsSheet`, `EditVersionDialog`, `MorePdfOptionsSheet` (`f8399f2`)
  - [x] Step 4: Saved document viewer: `SavedDocumentViewerScreen`, light canvas, 5-page document, PDF sub-toolbar + More PDF options sheet (`ba1b047`)
  - [x] Step 5: Multi-page manager: `PageManagerScreen`, 2-column page grid, `PageManagerGridCard`, `LabelledDualPillFab`, `PageManagerActionDrawer` (3x2 grid), `PageManagerSearchView` (`7178984`)
  - [x] Step 6: Navigation updates: Home document card tap navigates to `PageManagerScreen`, Review check button opens `PostScanViewerScreen` (`fcc769c`)
  - [x] Step 7: Tests: 9 comprehensive widget tests in `test/document_viewer_test.dart`, 35 total project tests green (`8cc14d8`)
  - [x] Step 8: Refinement: Fixed search view flex constraints, custom `_ThumbnailPreview`, search dismiss navigation (`0b4f9c8`)
  - [x] Step 9: Android emulator verification on `emulator-5554` (API 36), font scale 1.3 tested with 0 overflows, 0 unhandled exceptions
- [x] **M6: PDF Tools & OCR Result** (tagged `m6-pdf-ocr`)
  - [x] Step 1: Models & mock data: `PdfTool`, `PdfToolGroup`, 14 mock tools across 3 groups + 2 extra options, `PdfPageContent`, 6-page mock report `Annual_Report_2026_Q3.pdf`, `OcrResult`, `mockConsultingAgreementResult` (`105e252`)
  - [x] Step 2: PDF Viewer screen: 6-page horizontal swipe `PageView`, resting viewer with 68px bottom dock (Tools, Share, Print, More), top title bar with back, search, help, more menu, and page counter pill (`dfa1f1e`)
  - [x] Step 3: Toolkit drawer: 14 tools in responsive grid cards, header chip "14 TOOLS", group labels, "9 actions", and extra share options (`a5d58c5`)
  - [x] Step 4: Search & Help: In-document search bar, dynamic highlighting, previous/next jump card, contextual help modal (`8471047`)
  - [x] Step 5: OCR Result screen: Extracted Text header, copy action, summary card with 99.4% badge and collapsible original document preview, recognized text editor card, copy & share bottom actions (`3fa8268`)
  - [x] Step 6: Navigation updates: Connected PDF Tools entry in drawer, OCR navigation from toolkit drawer and viewer (`b40bbb2`)
  - [x] Step 7: Tests & responsiveness: 8 widget tests in `test/pdf_tools_and_ocr_test.dart` (43 total passing tests), resolved all RenderFlex overflow constraints across cards and headers (`b9b07c7`)
- [x] **M7: Trash** (tagged `m7-trash`)
  - [x] Step 1: Models & mock data: `TrashItem`, `mockTrashItems` (1 folder, 6 docs), `TrashRepository`, `trashProvider` (`fe47a31`)
  - [x] Step 2: Trash Screen & List: `TrashScreen`, `TrashCard`, `TrashInfoBanner`, `TrashEmptyState`, routing & UI Gallery (`3fb6ed1`)
  - [x] Step 3: Selection mode & sheets: `TrashSelectionBottomBar`, `TrashItemOptionsSheet`, `ConfirmDialog` integration (`6a7494d`)
  - [x] Step 4: Tests: 5 widget tests in `test/trash_test.dart` (48 total passing tests) (`126df4b`)
  - [x] Step 5: Android emulator verification: verified List, Empty, Selection, Options sheet, Delete dialog, font scale 1.3, safe area gesture bar fix (`3366b9d`)
- [x] **M8: Settings** (tagged `m8-settings`)
  - [x] Step 1: State & data: `AppSettings`, `SettingsRepository`, `settingsProvider` synced with theme and capture sound (`bb34495`)
  - [x] Step 2: Screen & sections: `SettingsScreen`, `BackupAppearanceSections`, `DocumentCameraSections`, `AppAboutSections` (`6198ff2`)
  - [x] Step 3: Dialogs & toast: Theme, Scan Quality, Count, Date/Name formats, Color filter dialogs, hint toast (`f788e1a`)
  - [x] Step 4: Tests: 6 widget tests in `test/settings_test.dart` (54 total passing tests) (`26fe199`)
  - [x] Step 5: Android emulator verification: verified Top, Middle, Bottom, Dialogs, Hint toast, font scale 1.3 (`42ec87d`)
- [x] **M9: Premium Paywall** (tagged `m9-premium`)
  - [x] Step 1: State & data: `PremiumPlan` enum, `mockPremiumPlans`, `mockPremiumFeatures`, `premiumPlanProvider` (`be9e206`)
  - [x] Step 2: Paywall Screen & widgets: `PremiumScreen`, `PremiumHeroMedallion`, `PremiumFeaturesCard`, `PremiumPlanCard`, router & gallery entries (`0f93af8`)
  - [x] Step 3: Navigation wiring: Home `ProPill` and Drawer `PremiumUpsellCard` connected to `/premium`
  - [x] Step 4: Tests: 5 widget tests in `test/premium_test.dart` (59 total passing tests) (`643be9b`)
  - [x] Step 5: Android emulator verification: verified resting state, plan selection, CTA & fine print changes, snackbar feedback, Home & Drawer entries, font scale 1.3 tested with 0 overflows
- [x] **M10: UI Quality Pass & Polish** (tagged `m10-ui-polish`)
  - [x] Step 1: Gallery registry typed list (`gallery_entries.dart`)
  - [x] Step 2: Gallery smoke test (`test/gallery_smoke_test.dart`) covering 72 entries across 4 configurations
  - [x] Step 3: Mockup comparison audit (`docs/UI_AUDIT.md`)
  - [x] Step 4: Dark mode contrast validation & camera dark theme preservation
  - [x] Step 5: Design tokens refactor (`AppColors.goldDark`, `goldMuted`)
  - [x] Step 6: Accessibility audit (Semantics, tooltips, min 48x48 touch targets)
  - [x] Step 7: Performance & code formatting (`dart format .`)
  - [x] Step 8: Comprehensive inventories & documentation (`docs/COMING_LATER_INVENTORY.md`, `README.md`)
- [x] **M11: First-Run Flow & Global Search** (tagged `m11-first-run-search`)
  - [x] Step 0: Light-theme muted text contrast fix `#8A90A6` -> `#656B88` (`ee3291e`)
  - [x] Step 1: Design specification `docs/design_specs/M11_first_run_and_search.md` (`2913022`)
  - [x] Step 2: Shared `AppLogo`, `IllustrationFrame`, `StatusChipVariant.destructive`, `TextHighlight` utility (`194a220`)
  - [x] Step 3–4: Splash (1.8s auto-advance + static gallery preview), 3-page Onboarding + custom painters (`7950e3b`), Permissions (`f78062c`)
  - [x] Step 5: Sign-In with Google G painter, idle/loading/error states & legal links (`ae9aafd`)
  - [x] Step 6: Pure Dart `search()`, mock index (`"invoice"` = 3 doc + 2 OCR snippet matches), `SearchScreen` & `SearchFiltersSheet` (`2f1a6ba`, `668c279`)
  - [x] Step 7: Navigation & 13 UI Gallery entries in `11_first_run` and `12_search` (`38f2b14`)
  - [x] Step 8: Unit & widget tests in `test/m11_first_run_and_search_test.dart` (`c23e1d3`) + visual polish (`3eb0c26`)
- [x] **M12: Folders, Home Selection, Sort, Merge & Document Options** (`m12-folders-selection`)
  - [x] Step 0: Dark mode `StatusChipVariant.destructive` AA contrast fix (`a2ea521`)
  - [x] Step 1: Design spec `docs/design_specs/M12_folders_and_home_selection.md` (`02a0833`)
  - [x] Step 2: `NameValidator`, `SortOption`, `LibraryStore` (15 seeded folder docs), `SelectionNotifier`, & bidirectional Trash link (`6edcf15`, `cb6e1c1`)
  - [x] Step 3: `NewFolderSheet` + 8-color/8-icon `FolderStyleTokens` & extended `DocColors` (`7cf3689`)
  - [x] Step 4–5: `FolderDetailScreen`, `FolderOptionsSheet`, `RenameFolderDialog`, `DeleteFolderDialog`, `/folders/:id`, `/search?folder=` (`ce32ccd`)
  - [x] Step 6: `SortSheet` & `MoveToFolderSheet` (`e9bab44`)
  - [x] Step 7: Shared selection widgets, Home/Folder selection mode, `SelectionMoreSheet`, `MergeDialog`, `BulkDeleteDialog` (`44f3c4f`)
  - [x] Step 8: `DocumentOptionsSheet` & validated `DocNameDialog` (`2ec3e7b`)
  - [x] Step 9: 16 gallery entries (`13_folders`, `14_home_selection`) & `test/m12_folders_and_selection_test.dart` (`64781e8`)
  - [x] Step 10: Visual emulator check, Search folder hit route, & docs (`COMING_LATER_INVENTORY`, `UI_AUDIT`)
- [x] **M13: Export & Backup and Sync** (tagged `m13-export-backup`)
  - [x] Step 0: M12 MergeDialog drag-reorder test (`aad1ed4`)
  - [x] Step 1: Design spec `docs/design_specs/M13_export_and_backup.md` (`f074531`)
  - [x] Step 2: Export models, `estimateSizeMb`, `evaluatePasswordStrength`, `FileNameValidator`, `ExportController`, `ExportOptionsNotifier`, `isPremiumProvider` (`dd95c23`)
  - [x] Step 3: `ExportSheet` with PDF/JPG/PNG/Word/TXT options (`0e82beb`)
  - [x] Step 4–5: `SetPasswordDialog`, `ExportProgressDialog`, `ExportSuccessScreen`, `ExportHostScreen` (`0823e43`)
  - [x] Step 6: Connected Export entry points across Viewer, Page Manager, Home & PDF Tools (`24ad5d9`)
  - [x] Step 7: Backup state machine (`BackupController`, `RestoreController`, `BackupSettingsNotifier`, `MockBackupRepository`) (`5630400`)
  - [x] Step 8: `BackupSyncScreen` (signed-out gate, ready, running, paused, complete, 4 error banners) (`574377e`)
  - [x] Step 9: `RestoreSheet`, `RestoreProgressDialog`, `AutoBackupFrequencySheet` (`408f884`)
  - [x] Step 10: Connected Drawer & Settings Backup entry points + 21 M13 gallery entries (`d563baa`, `6537628`)
  - [x] Step 11: Unit & widget tests in `test/m13_export_and_backup_test.dart` (`fe54981`)
- [x] **M14: OCR Languages, Accent Themes, Dark-Mode Audit & QR** (tagged `m14-languages-themes-qr`)
  - [x] Step 0: M13 password eye icon & query-change modal fixes (`40acd99`)
  - [x] Step 1: Design spec `docs/design_specs/M14_ocr_languages_themes_qr.md` (`7ced19b`)
  - [x] Step 2: OCR Languages catalog (16 packs), `filterLanguages`, `LanguageRules`, `OcrLanguagesNotifier` (`e4771dd`), `LanguagePickerSheet`, `OcrLanguageManagerScreen`, dialogs (`aab8865`), entry points synced to `ocrDefaultLanguageProvider` (`2b11ea2`)
  - [x] Step 3: `AccentPreset` (7 presets), `AppTheme.lightFor` / `AppTheme.darkFor` + AMOLED `#000000`, `AppColors` -> theme migration (`fb05ecf`), `ThemesScreen`, `ThemePresetCard`, Settings `"Accent Theme"` (`5aca641`)
  - [x] Step 4: WCAG AA contrast test `test/theme_contrast_test.dart` (`a7913da`) & full non-camera dark/AMOLED token audit + gallery pass (`db42481`)
  - [x] Step 5: QR payload parser, validators & 100-cap `QrHistoryNotifier` (`8908e24`), `QrResultSheet`, `QrHistoryScreen`, `QrGeneratorScreen`, `QrPlaceholderPainter` (`bd880c6`), Drawer/Camera QR entry points & 25 gallery entries (`74cc06c`)
  - [x] Step 6: Unit & widget tests `test/m14_languages_themes_qr_test.dart` (`9b41c16`), emulator visual polish fixes (`000da5e`), docs & verification (`m14-languages-themes-qr`)
- [x] **M15: Signature, Annotation & Watermark with Page Numbers** (tagged `m15-signature-annotation-watermark`)
  - [x] Step 0: M14 test timing (`41.12s` full / `32.43s` smoke), touch walkthrough & dark/AMOLED fixes (`e095881`)
  - [x] Step 1: Design spec `docs/design_specs/M15_signature_annotation_watermark.md` (`90c7654`)
  - [x] Step 2: Normalized geometry, `Annotation` sealed hierarchy, `simplifyPoints`, `hitTestAnnotations`, `AnnotationHistory` (50-step), `PageAnnotationsNotifier`, `AnnotationEditorNotifier` (`71c33bc`)
  - [x] Step 3: `SavedSignature`, `SignaturePadSheet`, `SignatureManagerScreen` (`dc20876`), `SignPlacementScreen` & Drawer/Viewer/PDF entry points (`2341364`)
  - [x] Step 4: `AnnotationEditorScreen` core (`8168597`), `TextAnnotationDialog` & `Select` overlay (`eae2273`), shared `DocumentOverlay` & Erase/Annotate/Edit entry points (`28c7fa4`)
  - [x] Step 5–6: `WatermarkSpec`, `PageNumberSpec`, `watermarkProvider`, `pageNumbersProvider` (`1249973`), `WatermarkScreen`, `WatermarkOverlay` & 22 gallery entries (`0cf83a2`)
  - [x] Step 7: Unit & widget tests `test/m15_signature_annotation_watermark_test.dart` (`1eb155c`), emulator touch & visual verification, docs & tag (`m15-signature-annotation-watermark`)
- [x] **M16: PDF Tools Suite & Hub** (tagged `m16-pdf-tools`)
  - [x] Step 0: Debug/profile `FrameTimingLogger` (`4ef3fe9`), profile-mode emulator stroke timing (`0` >16ms frames during active drawing), M15 360x640 & tool touch checks
  - [x] Step 1: Design spec `docs/design_specs/M16_pdf_tools.md` (`64ada71`)
  - [x] Step 2: Pure domain for ranges, merge, split, compress, page size, page edits (`4f7649b`) + images, text, zip, mock sources, password checker (`8bfdba9`)
  - [x] Step 3–4: `ToolJobController`, shared `JobProgressDialog`/`ToolResultView`, pickers & `UnlockDialog` (`6785202`)
  - [x] Step 5: Merge & Split (`2be99d9`), Compress & Page Size (`7a48d1e`), Rotate/Delete, Add Pass & Unlock (`07e787d`), Images/Text to PDF, ZIP & Insert Images (`b4cc0bc`), PDF Tools Hub & Open PDF (`5c08482`)
  - [x] Step 6–7: Connected Toolkit, Drawer & Home entry points + 36 gallery entries (`c0e9b7b`)
  - [x] Step 8–9: Unit & widget tests `test/m16_pdf_tools_test.dart` (`f3cb799`), emulator verification, docs & tag (`m16-pdf-tools`)
- [x] **M17: Library Organisation & Settings Sub-Screens** (tagged `m17-library-organisation`)
  - [x] Step 0: M16 emulator touch verification (`Compress PDF`, `PdfViewer` toolkit `Rotate/Del` skipping picker) — 0 M16 bugs found
  - [x] Step 1: Design spec `docs/design_specs/M17_library_organisation_and_settings_screens.md` (`c6a7d65`)
  - [x] Step 2: Pure domain for tags, favourites, Home sections, document details, saved emails, PDF defaults & app language (`8d9ab91`)
  - [x] Step 3–4: `TagsStoreNotifier`, `MockTagsRepository`, `LibraryStore` tag assignment + Undo, `TagChip`, `TagEditorSheet`, `TagPickerSheet`, `DeleteTagDialog`, `ManageTagsScreen` (`3cc97a0`) & `DocumentListCard`/`DocumentGridCard` tag chips (`4630147`)
  - [x] Step 5: Home sections driven by Settings (`HomeToolsRow`, `HomeTagsRow`, `HomeFavouritesRow`, `HomeDocumentsSection` filter/limit/hidden) (`83a456c`)
  - [x] Step 6–7: `FavouritesScreen` & `AllDocumentsScreen` (`9e7e426`), `LibraryDocumentDetailsSheet` (`6d23f4c`)
  - [x] Step 8: `PdfSettingsScreen`, `SavedEmailsScreen`, `ToEmailSheet`, `AppLanguageScreen` & `pdfDefaultsProvider` wired to Export/Page Size + `resetSettings` (`3c48135`)
  - [x] Step 9: Connected Drawer, Settings & Document Options entry points + 36 gallery entries (`9c6e09d`)
  - [x] Step 10: Unit & widget tests `test/m17_library_and_settings_test.dart` (`e69688e`), emulator verification, docs & tag (`m17-library-organisation`)
- [x] **M18: App Lock & System States** (tagged `m18-app-lock-system-states`)
  - [x] Step 0: M17 test timing (`60.58s` smoke / `102.71s` full < 6 min, kept untiered)
  - [x] Step 1: Design spec `docs/design_specs/M18_app_lock_and_system_states.md` (`47bee88`)
  - [x] Step 2: Pure domain for PIN, lockout, auto-lock, biometric, document lock, storage check, connectivity, permissions, document resolver (`afa5265`)
  - [x] Step 3: `InMemoryPinVault`, `MockBiometricAuthenticator`, `AppLockNotifier`, `PinSetupController`, `LibraryStore` lock/unlock + Undo, `system_state_providers` (`e78e05a`)
  - [x] Step 4: `PinDots`, `PinKeypad`, `PinSetupScreen`, `LockScreen`, `ForgotPinSheet` (`a8ebd76`)
  - [x] Step 5–6: `AppLockSettingsScreen`, `PinVerifyScreen`, `PrivacyCover`, `AppLockGate` (`f0d6e70`) & `LockedDocumentPlaceholder`, `DocumentUnlockGate`, Search/Merge lock rules (`d9387b8`)
  - [x] Step 7–8: `ConnectivityBanner`, `NoInternetView`, `AppErrorView`, `DocumentNotFoundView`, `NotFoundScreen` (`c7e9801`) & `PermissionDeniedView`, `LowStorageDialog`, `HomeSkeleton`/`DocumentListSkeleton`/`PageGridSkeleton` (`140b129`)
  - [x] Step 9: Connected Settings, Camera, Add Document, Backup, Restore, OCR Languages, Sign In, Export, Page Manager, Viewers, Router `errorBuilder`, `main.dart` `ReleaseErrorFallback`, and 34 gallery entries (`b5e9448`)
  - [x] Step 10: Unit & widget tests `test/m18_app_lock_and_system_states_test.dart` (`cdb2633`), emulator visual + touch verification, docs & tag (`m18-app-lock-system-states`)
- [x] **M19: Support, Legal, Storage & Account** (tagged `m19-support-legal-account`)
  - [x] Step 0: M18 emulator touch verification (PIN setup validations, 3rd/4th/5th lockout + countdown + expiry, `<3s` vs `>=5s` auto-lock, deep link lock-gate, Recents cover, `docscanner:///nope`) + M18 spec lockout persistence note (`0037221`)
  - [x] Step 1: Design spec `docs/design_specs/M19_support_legal_storage_account.md` (`ed9b847`)
  - [x] Step 2: `AppConfig`, version text unification, `docs/RELEASE_BLOCKERS.md`, `test/release_blockers_test.dart` (`113f6f5`)
  - [x] Step 3–4: Pure domain for FAQ search, feedback rules/mailto, rating/share (`7063133`), storage usage, and account deletion rules
  - [x] Step 5: `HelpScreen` (`05d859a`), `FeedbackScreen` & `RateAppDialog` (`51db70e`), `LegalScreen` & `AboutScreen` (`9f044b5`), `StorageScreen` (`210362f`), `AccountScreen` & `DeleteAccountScreen` (`0401648`)
  - [x] Step 6–7: Connected Drawer, Settings, Backup, Sign-In & Paywall + `m19_routes.dart` + 27 gallery entries (`040183c`)
  - [x] Step 8: `test/m19_domain_test.dart` & `test/m19_screens_test.dart` (`b19c28f`), gallery ProviderScope override fix, `docs/LOGIC_PHASE_HANDOFF.md`, docs & tag (`m19-support-legal-account`)
- [x] **M20 Part A: Final UI Audit, Dead-End Completion & UI Freeze**
  - [x] A0–A1: M19 emulator touch gap checks + `docs/design_specs/M20_ui_audit_and_freeze.md` (`a469acf`)
  - [x] A2: Unified `StubKind` / `showStubNotice` (`lib/core/stubs/stub_action.dart`, `test/stub_helper_test.dart`, `241ccc0`)
  - [x] A3: Local Backup (`lib/features/local_backup/`, `23e8957`), Import & Export (`lib/features/import_export/`, `f8f1fc4`), navigation wiring + 14 gallery entries + `test/a3_local_backup_import_export_test.dart` (`be12175`)
  - [x] A4: Route registry & navigation audit script (`d375cbf`) + viewer/low-storage/sync wiring (`62d73d2`) -> `docs/NAVIGATION_MAP.md`
  - [x] A5: Predictive back, `PopScope` guards, deep-link Home stack, drawer back fix (`473b839`, `320eace`) -> `docs/BACK_NAVIGATION.md`
  - [x] A6: Debug `?state=` release gating (`lib/dev/debug_state_params.dart`, `test/security_state_params_test.dart`, `917f07b`)
  - [x] A7: Visual/a11y audit, empty gallery overrides & context titles (`a685730`) -> `docs/UI_AUDIT.md`
  - [x] A8: 48 layout goldens (`test/goldens/layout_goldens_test.dart`, `0.819 MB`, `40480fd`)
  - [x] A9: Updated `COMING_LATER_INVENTORY.md`, `LOGIC_PHASE_HANDOFF.md`, `RELEASE_BLOCKERS.md`, created `docs/UI_COMPLETE.md`, tagged `m20-ui-audit` & `ui-complete`, branched `archive/ui-complete`
- [x] **Logic Wave 1, Prompt 1: Platform Foundation** (`logic/w1-01-platform-foundation`)
  - [x] Step 0–1: Audited `AndroidManifest.xml` (no `INTERNET` permission), added `bootstrap()` + `BootstrapFallbackApp` + `productionOverrides` (`4a4b771`)
  - [x] Step 2: Added `package_info_plus ^10.2.2`, wired live platform `AppVersionInfo` / `appVersionProvider` across Splash, Drawer, Settings, About, and Feedback (`da43ed5`)
  - [x] Step 3: Added `redact()`/`redactFields()`, 300-entry `AppLogger`, sealed `AppFailure` + `AppErrorView.fromFailure`, chained error hooks (`e24d95f`)
  - [x] Step 4: Bundled static Inter `.ttf` fonts (`400/500/600/700`) + `OFL.txt`, disabled runtime fetching, kept Ahem test metrics globally (`1375841`)
  - [x] Step 5–6: Added `test/architecture_test.dart` (`14` allowlist entries) and `test/support/` helpers (`39d54e1`)
  - [x] Step 7: Added `docs/ARCHITECTURE.md`, updated `docs/LOGIC_STATUS.md` (`85` rows + owner review gaps), `docs/LOGIC_PHASE_HANDOFF.md`, and `progress.md`
- [x] **Logic Wave 1, Prompt 2: Local Database Foundation (`F-001`)** (`logic/w1-02-database`)
  - [x] Step 0: Confirmed tag `logic-w1-01`, recorded baseline, verified W1-1 `(a)–(h)`, non-Latin glyphs offline, and `AndroidManifest.xml` backup flags (`2f22dea`)
  - [x] Step 1–2: Database design spec `docs/design_specs/L_W1_02_database.md` (`d3720e9`)
  - [x] Step 3: Added `drift 2.36.0`, `drift_flutter 0.3.1`, `path_provider 2.1.6`, `sqlite3 3.5.2`, `drift_dev 2.36.0`, `build_runner 2.15.1`, schema v1 tables, `drift_schemas/`, `IdGenerator`, `normalizeNameKey` (`28ba40e`)
  - [x] Step 4: Added `DatabaseOpener`, read-only `PRAGMA user_version` guard, `DatabaseRecovery.quarantine`, recursive `DriftRemoteException`/`SqliteException` failure mapping, `appDatabaseProvider` (`47a8427`)
  - [x] Step 5–6: Added `FoldersDao`, `DocumentsDao` (`ee4add1`) and `PagesDao`, `TagsDao`, `TrashDao` (`f991512`) with DAO tests
  - [x] Step 7: Added `/dev/database`, `runDatabaseSelfTest`, and `DB_SELFTEST` switch (`9dbec9b`)
  - [x] Step 8: Added schema/migration, constraints/cascades, `EXPLAIN QUERY PLAN`, perf & privacy tests + Rule D architecture guard (`a34dc5c`)
  - [x] Step 9: Updated `docs/ARCHITECTURE.md`, `docs/LOGIC_STATUS.md` (`90` rows, `11 DONE`), `docs/LOGIC_PHASE_HANDOFF.md`, `docs/RELEASE_BLOCKERS.md`, and `progress.md` (`main` merged `486fd55`, tag `logic-w1-02`)
- [x] **Logic Wave 1, Prompt 3: Private File Vault & Storage Measurement (`F-002`, `F-057` partial)** (`logic/w1-03-vault`)
  - [x] Step 0–1: Merged W1-2 (`486fd55`, tag `logic-w1-02`), recorded baseline & host/git/hook info (`4fff4c7`), disabled Android backup & device transfer (`allowBackup="false"`, `data_extraction_rules.xml`, `a0c5d59`), added `docs/design_specs/L_W1_03_vault.md` (`1b2f10b`)
  - [x] Step 2–3: Added `path 1.9.1`, pure `PathValidator`, `VaultLayout`, `AppDirectories`, `storage_check` (`eaea103`), atomic `Vault` file ops (`writeBytes`/`writeStream`/`readBytes`/`deleteSafe`/`copyMany`) with serialized `.vault-v1` marker init (`fdd9d15`, `57063bb`)
  - [x] Step 4: Added DAO relative path validation, `planDuplicate`/`commitDuplicate`, and `PagesDao.allReferencedRelPaths` (`cb4ffe7`)
  - [x] Step 5: Added orphan detection & safeguarded sweeper, startup 10s temp cleanup, `vault_providers.dart`, and `productionOverrides` / `demoOverrides` wiring (`5bf123d`)
  - [x] Step 6: Added Kotlin `StatFs` `MethodChannel`, `MethodChannelFreeSpaceSource`, background-isolate `VaultStats`, `storageTelemetryProvider`, `effectiveFreeMbProvider`, and live `StorageScreen` wiring (`c525244`)
  - [x] Step 7: Added `runVaultSelfTest`, `STORAGE_SELFTEST` hook, `/dev/storage` (`StorageDevScreen`), and route gating (`c31c75d`)
  - [x] Step 8: Added vault architecture rules (`architecture_test.dart`), privacy, perf (`VAULT_PERF`), and null/demo screen wiring tests (`80443fd`)
  - [x] Step 9: Updated `docs/ARCHITECTURE.md`, `docs/LOGIC_STATUS.md` (`98` rows, `16 DONE`), `docs/LOGIC_PHASE_HANDOFF.md`, `docs/RELEASE_BLOCKERS.md`, and `progress.md`

## Verification Log
| Date | Check | Result | Notes |
|---|---|---|---|
| 2026-12-24 | Step 0 Baseline & Perf Tagging (`logic-w1-05`) | PASS (`84.1s` / `80.2s` / `86.5s`) | Tagged `logic-w1-05` (`a6c3aa7`); `b59f921` orphan warnings vs violations verified on emulator; `c237756` plain `flutter test` x3 (`797 passed, 10 skipped`); `flutter test --tags perf --run-skipped -j 1` (`5 passed` in `1m03s`, `watch3kTagsFirst=37ms`, `watchTag20Reemit=35ms`) |
| 2026-12-26 | Wave 1 Prompt 7 (`F-004`, `F-005` on `main`) | PASS (`0 issues` / `870 passed, 10 skipped` + 48 goldens unchanged) | Allow, deny, deny twice, settings and back, revoke in background, "Only this time" expiry, dismissed dialog, first run refusing everything in airplane mode, banner on/off/dismiss, Wi-Fi to mobile handover and backup on mobile data checked by touch on `emulator-5554` with the release build; `DB_SELFTEST`, `LIBRARY_SELFTEST`, `SETTINGS_SELFTEST` pass in release; Release APK `70,762,312 bytes` (redesign build `70,478,150`); cold start medians of 16 alternating runs: before `3053 ms`, after `3084 ms` (slow emulator session) |
| 2026-12-26 | Wave 1 Prompt 8 (`F-007` without app lock on `main`) | PASS (`0 issues` / full suite + 48 goldens; golden 20 updated for the new setup line) | Links to a closed, background and open app, first run, rotation, Back, recent apps after Back and after a system kill, document found / locked / in Trash / deleted for good, folder found / missing, bad and developer links, unsaved feedback and a PDF tool, checked by touch on `emulator-5554` with the release build; `DB_SELFTEST`, `LIBRARY_SELFTEST`, `SETTINGS_SELFTEST` pass in release; Release APK `70,860,668 bytes` (before `70,762,312`) |
| 2026-12-26 | App icon from `assets/doc_scanner.png` (launcher, launch screen, splash, About and every `AppLogo`) | PASS (`0 issues` / full suite + 48 goldens; goldens 18 and 21 updated) | Clean install on `emulator-5554` (Android 16): app list, recents, app info, launch screen light and dark, splash logo within 1 px of the launch screen, About light and dark; Release APK `71,478,094 bytes` |
| 2026-12-26 | Wave 1 Prompt 9 (`F-009`, `F-015`, `F-057`, `F-059`, `F-060`, `F-061`, `F-074` on `main`) and closing Wave 1 | PASS (`0 issues` / full suite 3 times, last `1,367 passed, 10 skipped` with 48 goldens; goldens 16, 24 and 42 updated: "System default" and the folder path) | Release build on `emulator-5554`: clean install with every library action, settings, restart, cache clearing and Reset; upgrade from the `logic-w1-05` build with data; first start in light and dark; `DB_SELFTEST`, `LIBRARY_SELFTEST`, `SETTINGS_SELFTEST` pass; 5 of 5 `perf` tests on a quiet computer; Release APK `71,820,890 bytes`; start time in turns on a slow emulator: `logic-w1-06` median `8.5 s`, this build `8.1 s` |
| 2026-12-26 | Wave 1 Prompt 6 (`F-006`, `F-058`, `F-060`, `F-061`, `F-075` on `main`) | PASS (`0 issues` / `847 passed, 10 skipped`; 5 of 5 `perf` tests run separately) | Settings and first-run flags saved in schema v2; upgrade from v1, restart, dark first frame, Reset and demo checked on `emulator-5554`; `DB_SELFTEST`, `LIBRARY_SELFTEST`, `SETTINGS_SELFTEST` pass in release; Release APK `70,849,318 bytes`; cold start medians, same session: old release `1222`/`1212 ms`, new release `1266`/`1158 ms`; debug `3764` -> `3243 ms` |
| 2026-12-23 | Wave 1 Prompt 5 (`F-011`, `F-012`, `F-013` on `main`) | PASS (`0 issues` / `798 passed, 5 skipped` in `2m42s` w/ `-j 2`) | Commits `7d9bbd2`..`c082ee1` (+ docs); 48 goldens unchanged; Release APK `70,472,486` bytes (`+393,216` vs `70,079,270`); Release cold start median `913 ms` (`1291`, `913`, `733 ms`); `LIBRARY_SELFTEST PASS steps=10`; `ageTrashForDev` absent from release `libapp.so`; `RealReleaseTag` persisted across `am force-stop`; purge 29d/31d boundary + kill-mid-delete + 3,020-doc emulator bench verified |
| 2026-12-22 | Post-W1-4 `main` Baseline (`61cca6f`, tag `logic-w1-04`) | PASS (`0 issues` / `749 passed, 5 skipped` in `1m13s`) | 71 routes, 318 gallery entries; Release APK `70,079,270 bytes` (`66.8 MB`); 3-run medians: Release `936 ms` (`2333`, `936`, `869 ms`), Debug `3185 ms` (`4625`, `3185`, `3061 ms`) |
| 2026-12-22 | Wave 1 Prompt 4 Gate (`logic/w1-04-library`) | PASS (`emulator-5554` + DB/Vault) | `DatabaseLibraryRepository`, `DatabaseLibraryOps`, `DatabaseTrashBridge`, `/dev/library` (71 routes); Release APK `70,079,270 bytes` (`66.8 MB`, `+1.74%`); Release cold start `1468 ms` (`WaitTime 1476`); `LIBRARY_SELFTEST PASS steps=6`; 6,052-doc scroll & Demo toggle fix (`bb3f822`) verified |
| 2026-12-21 | Wave 1 Prompt 4 Baseline (`logic/w1-04-library`) | PASS (`0 issues` / `718 passed, 5 skipped` in `1m12s` on `main` @ `eb33ec0`) | Merged W1-3 (`eb33ec0`), tagged `logic-w1-03`; 70 routes, 318 gallery entries; Release APK `68,883,238 bytes` (`65.7 MB`); cold start Debug `4840 ms`, Release `1488 ms` |
| 2026-12-20 | Wave 1 Prompt 3 Gate (`logic/w1-03-vault`) | PASS (`0 issues` / `718 passed, 5 skipped` in `1m13s`) | `dart analyze lib test` 0 issues, `tool/audit_navigation.dart` 70/70 routes, 48 goldens untouched, `VAULT_PERF`: 500 writes `1884 ms`, 5000-file stats `334 ms`, 20k orphans `95 ms` |
| 2026-12-20 | Wave 1 Prompt 3 Baseline (`logic/w1-03-vault`) | PASS (`0 issues` / `683 passed, 4 skipped` in `1m14s`) | Release APK `68,751,618 bytes` (`65.6 MB`); cold start Debug `4569 ms`, Release `1238 ms` |
| 2026-12-17 | Wave 1 Prompt 2 Baseline (`logic/w1-02-database`) | PASS (`0 issues` / `655 passed, 4 skipped` in `1m15s`) | Release APK `62,202,732 bytes` (`59.3 MB`); cold start Debug `7946 ms`, Release `1078 ms`; W1-1 `(a)-(h)` `PASS-TEST`; Non-Latin glyphs offline `PASS-TOUCH`; `AndroidManifest` has no `allowBackup`/`dataExtractionRules` |
| 2026-12-16 | Wave 1 Prompt 1 Baseline (`logic/w1-01-platform-foundation`) | PASS (`0 issues` / `631 passed, 4 skipped` in `1m12s`) | `dart analyze lib test`, `tool/audit_navigation.dart` (68/68), `flutter test`; `AndroidManifest.xml` has NO `INTERNET` permission |
| 2026-12-14 | `dart analyze lib test` | PASS (0 issues) | Post-final M20 edits |
| 2026-12-14 | `dart run tool/audit_navigation.dart` | PASS (68/68 routes) | All routes reachable & registered |
| 2026-12-14 | `flutter test test/gallery_smoke_test.dart` | PASS (353/353 in 59.09s) | 316 gallery entries (4 configs) + 37 AMOLED Rose |
| 2026-12-14 | `flutter test` | PASS (625 passed, 4 skipped in 77.9s) | 4 intentional skips in `release_blockers_test.dart` |
| 2026-12-16 | `flutter build apk --release` | PASS (`58.6MB`) | Release build compiles cleanly; `lib/main.dart` & `lib/app/app.dart` zero fixture references |
| 2026-12-16 | Empty-app emulator walkthrough | PASS-TOUCH | Fresh uninstall/install on `emulator-5554`: empty Home, empty Drawer/Trash/Favourites/Tags/Search/Backup/Storage (`0 MB`)/Account/Merge/Import-Export, Camera placeholder shutter, in-memory tag+folder creation, Onboarding flow, Gallery `Demo data` toggle |
| 2026-12-16 | `dart analyze lib test` & `flutter test` | PASS (0 issues / 631 passed, 4 skipped) | Includes `no_dev_imports_test.dart`, `no_dummy_markers_test.dart`, `empty_app_smoke_test.dart`, `stub_helper_test.dart`, `navigation_audit_test.dart`, 48 layout goldens |
| 2026-12-22 | **UI v2** (`ui-v2` tag) & **W1-4 Verification** | PASS | Merged W1-4 (`61cca6f`, `logic-w1-04`), verified `LIBRARY_SELFTEST` & 3k watch perf (`6ms`/`55ms`/`58ms`), removed Home launcher search & chrome avatars, extracted `ExpandableSearchTitleBar`, updated empty Home, verified 7 regenerated goldens (48/48 pass), and verified on `emulator-5554`. |
| 2026-12-14 | `flutter test test/goldens/layout_goldens_test.dart` | PASS (48/48) | 40 light + 8 dark @ 360×800 (`0.819 MB`) |
| 2026-12-14 | Emulator back/deep-link/M19 touch audit | PASS | `sdk_gphone64_x86_64` (Android 16 / API 36) |
| M19 | `dart analyze lib test` | 0 issues found | Clean static analysis across all features, pure domain, and tests |
| M19 | `flutter test` | All passed | 302 gallery entries (1..4 configs) + 36 Dark AMOLED Rose checks + M19 domain/screen tests + M0–M18 suites (`release_blockers_test.dart` verified skipped by default & failing with `RELEASE_CHECK=true`) |
| M19 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); Help, Feedback Diagnostics, About, Rate Dialog, Privacy Policy (scroll + Back to top), Storage Low Space & Dark+1.3x, Account Pro, Delete Ready (Pro warning), Delete Failed |
| M18 | `dart analyze lib test` | 0 issues found | Clean static analysis across all features, pure domain, and tests |
| M18 | `flutter test` | 482/482 passed | 275 gallery entries (1..4 configs) + 33 Dark AMOLED Rose checks + M18 unit/widget tests + M0–M17 suites |
| M18 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); App Lock Off/On/Dark, Lockout, Lock 1.3x, PIN setup weak-PIN touch, Doc Unlock Gate, Home Locked Doc, Offline Banner, Camera Denied + Allow Camera touch, Low Storage, Skeleton, 404 Not Found |
| M17 | `dart analyze lib test` | 0 issues found | Clean static analysis across all features, pure domain, and tests |
| M17 | `flutter test` | 434/434 passed | 241 gallery entries (1..4 configs) + 31 Dark AMOLED Rose checks + M17 unit/widget tests + M0–M16 suites |
| M17 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); Manage Tags, Home Sections (1.0x, 1.3x, Dark), Favourites, Details Sheet, PDF Settings, Saved Emails, To Email (>20 MB), App Language verified |
| M16 | `dart analyze lib test` | 0 issues found | Clean static analysis across all features, pure domain, and tests |
| M16 | `flutter test` | All passed | 205 gallery entries (1..4 configs) + 27 Dark AMOLED Rose checks + M16 unit/widget tests + M0–M15 suites |
| M16 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); Hub, Locked Merge, Split Error, Page Size Custom Error, Rotate/Delete, Drive Link Sheet, and 1.3x scale verified |
| M15 | `dart analyze lib test` | 0 issues found | Clean static analysis across all 17 features, painters, and tests |
| M15 | `flutter test` | 334/334 passed | 169 gallery entries (1..4 configs) + 23 Dark AMOLED Rose checks + 13 M15 tests + M0–M14 suites |
| M15 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); Pen touch drawing, Text dialog + keyboard, Signature 5-limit pad, Sign placement drag, Watermark tiled + 1.3x scale, and Dark mode Shapes verified |
| M14 | `dart analyze lib test` | 0 issues found | Clean static analysis across all features, theme tokens, and tests |
| M14 | `flutter test` | 295/295 passed | 147 gallery entries (1..4 configs) + 20 Dark AMOLED Rose checks + 22 contrast tests + 12 M14 tests + M0–M13 suites |
| M14 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); all 25 M14 gallery entries, keyboard open, and 1.3x text scale verified visually via screenshots |
| M13 | `dart analyze lib test` | 0 issues found | Clean static analysis across all 14 features and tests |
| M13 | `flutter test` | 213/213 passed | 122 gallery entries (1..4 configs) + 9 M13 tests + M0–M12 tests |
| M13 | Android Emulator verification | Passed (`emulator-5554`) | `sdk_gphone64_x86_64`, Android 16 (API 36); Export & Backup states, dark mode, and 1.3x text scale verified visually via screenshots |
| M12 | `dart analyze lib test` | 0 issues found | Clean static analysis across all 13 features and tests |
| M12 | `flutter test` | 182/182 passed | 101 gallery entries x 4 configs + 11 M12 unit/widget tests + M0–M11 tests |
| M12 | Android Emulator verification | Passed (`emulator-5554`) | `Pixel_6_Pro`, Android 16 (API 36); all 16 M12 gallery states verified visually by eye, dark mode & font_scale 1.3 clean |
| M11 | `dart analyze lib test` | 0 issues found | Clean static analysis across all 12 features and tests |
| M11 | `flutter test` | 155/155 passed | 85 gallery entries x 4 configs + 11 M11 tests + M0–M9 tests |
| M11 | Android Emulator verification | Passed (`emulator-5554`) | `Pixel_6_Pro`, Android 16 (API 36); interactive first-run flow, Search keyboard, dark mode & font_scale 1.3 clean |
| M10 | `flutter test test/gallery_smoke_test.dart` | 288/288 passed | All 72 gallery entries passed under 4 screen/font/theme configurations |
| M10 | `flutter analyze` | 0 issues found | Clean static analysis across all files |
| M10 | Android Emulator verification | Passed (`emulator-5554`) | Fixed custom scheme routing and verified deep-links on Android 16 |
| Step 0 | `flutter --version` | Flutter 3.44.9, Dart 3.12.2 | Verified |
| Step 2 | `flutter pub add` | 6 packages added | Resolved versions logged |
| Step 9 | `flutter analyze` | 0 issues found | Clean static analysis |
| Step 9 | `flutter test` | All 4 tests passed | Theme sanity & app smoke passed |
| Part A | `flutter analyze` & `test` | 0 issues / 4 passed | Clean gate check before commit `acfc359` |
| Part B (M1) | `flutter analyze` | 0 issues found | Clean static analysis across all 40+ widgets |
| Part B (M1) | `flutter test` | All 6 tests passed | Added & verified `test/components_page_test.dart` |
| Part B (M1) | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); launched Components Page, switched light/dark/camera themes, font scale 1.3 test clean |
| M2 | `flutter analyze` | 0 issues found | Clean static analysis across models, repository, drawer, and home |
| M2 | `flutter test` | All 12 tests passed | 6 new tests in `test/home_and_drawer_test.dart`, all project tests green |
| M2 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); verified 9 states (Home list/grid, empty state, overflow menu, import submenu, add sheet, drawer signed-in/signed-out/tools-other), font scale 1.3 tested with 0 overflows and 0 exceptions |
| M3 | `flutter analyze` | 0 issues found | Clean static analysis across camera domain, application, presentation, dialogs, sheets, and router |
| M3 | `flutter test` | All 19 tests passed | 7 new tests in `test/camera_test.dart`, 19/19 project tests green |
| M3 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); tested all 11 gallery states (Document default, Photo layout, Settings panel, Scan Quality sheet, Flash cycle, ID Card dialog + flip back side, Book dialog + 2-page split, Photo size dialog + reorder/add/select, Signature mode, QR Scanner mode + scan line, OCR dialog), font scale 1.3 tested with 0 overflows and 0 unhandled exceptions |
| M4 | `flutter analyze` | 0 issues found | Clean static analysis across scan review domain, application, presentation, sheets, dialogs, and router |
| M4 | `flutter test` | All 26 tests passed | 7 new tests in `test/scan_review_test.dart`, 26/26 project tests green |
| M4 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); tested all 11 gallery states (Adjust default, Dragging corner + 2.5x loupe, Filter bottom sheet, Doc Name dialog, Crop Shape sheet, Review default, Crop open, Color open, Arrange pages grid, Delete page dialog, Discard scan dialog), font scale 1.3 tested with 0 overflows and 0 unhandled exceptions |
| M5 | `flutter analyze` | 0 issues found | Clean static analysis across viewer domain, application, presentation, sheets, and widgets |
| M5 | `flutter test` | All 35 tests passed | 9 new tests in `test/document_viewer_test.dart`, 35/35 project tests green |
| M5 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); tested Post-Scan Viewer, Saved Document Viewer, Multi-Page Manager, font scale 1.3 tested with 0 overflows |
| M6 | `flutter analyze` | 0 issues found | Clean static analysis across PDF tools and OCR domains, application, presentation, dialogs, sheets, and widgets |
| M6 | `flutter test` | All 43 tests passed | 8 new tests in `test/pdf_tools_and_ocr_test.dart`, 43/43 project tests green |
| M6 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); PDF Viewer resting/dock/tools drawer/search/help modal, OCR Result default/edit/expand preview, font scale 1.3 verified clean with 0 overflows |
| M7 | `flutter analyze` | 0 issues found | Clean static analysis across trash domain, application, presentation, dialogs, sheets, and widgets |
| M7 | `flutter test` | All 48 tests passed | 5 new tests in `test/trash_test.dart`, 48/48 project tests green |
| M7 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); Trash list with 1 folder and 6 docs, empty state, selection mode, item options sheet, delete dialog, font scale 1.3 tested clean with 0 overflows |
| M8 | `flutter analyze` | 0 issues found | Clean static analysis across settings domain, application, presentation, dialogs, and sections |
| M8 | `flutter test` | All 54 tests passed | 6 new tests in `test/settings_test.dart`, 54/54 project tests green |
| M8 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); Verified Settings Top, Middle, Bottom, Theme Dialog, Scan Quality Dialog, Count Picker, Date & Time Format Picker, Reset Confirmation, Hint Toast, font scale 1.3 tested clean with 0 overflows |
| M9 | `flutter analyze` | 0 issues found | Clean static analysis across premium domain, application, presentation, widgets, and tests |
| M9 | `flutter test` | All 59 tests passed | 5 new tests in `test/premium_test.dart`, 59/59 project tests green |
| M9 | Android Emulator verification | Passed (`emulator-5554`) | Android 16 (API 36); Hero medallion, 8-feature checklist, 3 plans (Yearly, Monthly, Weekly), dynamic CTA & fine print, toast feedback, Home ProPill & Drawer entry points, font scale 1.3 tested clean with 0 overflows |
| UI v3 | `flutter analyze` | 0 issues found | Whole project after the redesign |
| UI v3 | `flutter test` | 807 passed, 10 skipped | Plus 48 golden images, refreshed and reviewed |
| UI v3 | Android Emulator verification | Passed (`emulator-5554`) | All 317 gallery entries in light, in dark, and at font scale 1.3 with width 360; release build in light, AMOLED, Ocean and Teal; DB, library and settings self-tests pass |
| W2A | `dart analyze` | 0 issues found | Whole project |
| W2A | `flutter test` | 1,458 passed, 13 skipped | Three parts; one part was started twice because the parts clashed in the build folder at the start |
| W2A | Engine tests on the emulator | 17 of 17 passed | 12 MP photo to finished page 0.39 to 0.46 s, 100 pages in a row +9 MB |
| W2A | Touch check on the emulator | Passed (`emulator-5554`) | Adjust: drag with loupe, undo, rotate, filters, Continue, leaving at once, 45 MP photo. Review with a real photo was not checked by hand |
| W2A | Release build | 100,593,509 bytes | Starts; first screen shown |
| W2B camera | `flutter test` | 1,489 checks: 1,483 passed at first, 13 skipped, 6 failed; the 6 were fixed and passed when run again | A background task watched for sample pages too; a missing entry in the settings catalogue |
| W2B camera | Engine tests on the emulator | 17 of 17 passed | With the lens value and the border trim |
| W2B camera | Touch check on the emulator | Passed (`emulator-5554`) | Permission refused and allowed, outline, automatic photo, many pages, retake, arrange, delete with undo, discard, turned phone, Home and back, forced stops during a photo and in Review. Zoom, front camera and a full phone were not tried |
