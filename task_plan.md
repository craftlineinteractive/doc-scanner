# Task Plan: Doc Scanner UI Implementation

Goal: Build the complete UI of the Flutter "Doc Scanner" app with realistic dummy data and zero business logic, matching mockups and design system specifications.

## Milestones & File Roadmap

### [x] M0: Project Setup, Theme, Router & UI Gallery (`4adb380`)
- `docs/AI_RULES.md`
- `lib/core/constants/app_strings.dart`
- `lib/core/constants/app_assets.dart`
- `lib/core/constants/app_durations.dart`
- `lib/core/constants/app_limits.dart`
- `lib/core/theme/app_colors.dart`
- `lib/core/theme/app_typography.dart`
- `lib/core/theme/app_spacing.dart`
- `lib/core/theme/app_radii.dart`
- `lib/core/theme/app_shadows.dart`
- `lib/core/theme/doc_colors.dart`
- `lib/core/theme/app_theme.dart`
- `lib/app/routes.dart`
- `lib/app/app_router.dart`
- `lib/app/app.dart`
- `lib/main.dart`
- `lib/dev/ui_gallery/ui_gallery_screen.dart`
- `test/theme_test.dart`
- `test/app_smoke_test.dart`

### [x] M1: Common Widgets UI Kit (`9b28d5a`)
- `lib/core/widgets/buttons/primary_button.dart`
- `lib/core/widgets/buttons/secondary_button.dart`
- `lib/core/widgets/buttons/text_action_button.dart`
- `lib/core/widgets/buttons/dual_pill_fab.dart`
- `lib/core/widgets/buttons/shutter_button.dart`
- `lib/core/widgets/buttons/icon_circle_button.dart`
- `lib/core/widgets/buttons/tool_button.dart`
- `lib/core/widgets/navigation/app_top_bar.dart`
- `lib/core/widgets/navigation/pro_pill.dart`
- `lib/core/widgets/inputs/app_search_field.dart`
- `lib/core/widgets/inputs/app_text_field.dart`
- `lib/core/widgets/inputs/app_switch.dart`
- `lib/core/widgets/inputs/radio_tile.dart`
- `lib/core/widgets/inputs/segmented_pill.dart`
- `lib/core/widgets/cards/info_banner.dart`
- `lib/core/widgets/chips/status_chip.dart`
- `lib/core/widgets/chips/count_badge.dart`
- `lib/core/widgets/sheets/app_bottom_sheet.dart`
- `lib/core/widgets/dialogs/app_dialog.dart`
- `lib/core/widgets/feedback/app_snackbar.dart`
- `lib/core/widgets/feedback/empty_state.dart`
- `lib/dev/ui_gallery/components_gallery_screen.dart`

### [x] M2: Home & Drawer (`m2-home-drawer`)
- `lib/features/home/domain/home_repository.dart`
- `lib/features/home/data/mock_home_repository.dart`
- `lib/features/home/presentation/screens/home_screen.dart`
- `lib/features/home/presentation/screens/home_empty_screen.dart`
- `lib/features/home/presentation/sheets/home_overflow_menu.dart`
- `lib/features/home/presentation/sheets/add_document_sheet.dart`
- `lib/features/home/presentation/widgets/folder_tile.dart`
- `lib/features/home/presentation/widgets/document_list_card.dart`
- `lib/features/drawer/presentation/widgets/app_drawer.dart`
- `lib/features/drawer/presentation/widgets/drawer_header_signed_in.dart`
- `lib/features/drawer/presentation/widgets/drawer_header_signed_out.dart`
- `lib/features/drawer/presentation/widgets/drawer_item.dart`
- `lib/features/drawer/presentation/widgets/expandable_section.dart`
- `lib/features/drawer/presentation/widgets/premium_upsell_card.dart`

### [x] M3: Camera & Modes (`m3-camera`)
- `lib/features/camera/domain/photo_size.dart`
- `lib/features/camera/data/mock_photo_sizes.dart`
- `lib/features/camera/application/camera_mode.dart`
- `lib/features/camera/application/flash_mode.dart`
- `lib/features/camera/application/camera_settings.dart`
- `lib/features/camera/application/id_scan_sides.dart`
- `lib/features/camera/application/book_scan_type.dart`
- `lib/features/camera/application/photo_size_provider.dart`
- `lib/features/camera/presentation/screens/camera_screen.dart`
- `lib/features/camera/presentation/widgets/camera_viewfinder.dart`
- `lib/features/camera/presentation/widgets/camera_bottom_controls.dart`
- `lib/features/camera/presentation/widgets/camera_settings_panel.dart`
- `lib/features/camera/presentation/widgets/spirit_level_widget.dart`
- `lib/features/camera/presentation/widgets/camera_grid_overlay.dart`
- `lib/features/camera/presentation/sheets/scan_quality_sheet.dart`
- `lib/features/camera/presentation/dialogs/id_card_mode_dialog.dart`
- `lib/features/camera/presentation/dialogs/book_mode_dialog.dart`
- `lib/features/camera/presentation/dialogs/photo_size_dialog.dart`
- `lib/features/camera/presentation/dialogs/ocr_mode_dialog.dart`

### [x] M4: Scan Review & Adjust (`m4-scan-review`)
- `lib/features/scan_review/domain/crop_quad.dart`
- `lib/features/scan_review/domain/crop_shape.dart`
- `lib/features/scan_review/domain/scan_filter.dart`
- `lib/features/scan_review/domain/scan_page.dart`
- `lib/features/scan_review/application/scan_session_provider.dart`
- `lib/features/scan_review/application/review_ui_provider.dart`
- `lib/features/scan_review/presentation/screens/adjust_screen.dart`
- `lib/features/scan_review/presentation/screens/review_scan_screen.dart`
- `lib/features/scan_review/presentation/screens/arrange_pages_screen.dart`
- `lib/features/scan_review/presentation/widgets/adjust_canvas.dart`
- `lib/features/scan_review/presentation/widgets/adjust_controls.dart`
- `lib/features/scan_review/presentation/widgets/review_top_bar.dart`
- `lib/features/scan_review/presentation/widgets/review_bottom_bar.dart`
- `lib/features/scan_review/presentation/widgets/review_crop_bar.dart`
- `lib/features/scan_review/presentation/widgets/review_color_bar.dart`
- `lib/features/scan_review/presentation/sheets/filter_bottom_sheet.dart`
- `lib/features/scan_review/presentation/sheets/crop_shape_sheet.dart`
- `lib/features/scan_review/presentation/dialogs/doc_name_dialog.dart`
- `lib/features/scan_review/presentation/dialogs/delete_page_dialog.dart`
- `lib/features/scan_review/presentation/dialogs/discard_scan_dialog.dart`
- `test/scan_review_test.dart`

### [x] M5: Document Viewers & Multi-Page Manager (`lib/features/document_viewer/`)
- `lib/features/document_viewer/domain/viewer_tool_tier.dart`
- `lib/features/document_viewer/domain/viewer_page.dart`
- `lib/features/document_viewer/domain/saved_document.dart`
- `lib/features/document_viewer/data/mock_saved_documents.dart`
- `lib/features/document_viewer/application/viewer_providers.dart`
- `lib/features/document_viewer/presentation/screens/post_scan_viewer_screen.dart`
- `lib/features/document_viewer/presentation/screens/saved_document_viewer_screen.dart`
- `lib/features/document_viewer/presentation/screens/page_manager_screen.dart`
- `lib/features/document_viewer/presentation/sheets/post_scan_more_options_sheet.dart`
- `lib/features/document_viewer/presentation/sheets/document_details_sheet.dart`
- `lib/features/document_viewer/presentation/sheets/more_pdf_options_sheet.dart`
- `lib/features/document_viewer/presentation/sheets/page_manager_action_drawer.dart`
- `lib/features/document_viewer/presentation/dialogs/edit_version_dialog.dart`
- `lib/features/document_viewer/presentation/widgets/page_manager_search_view.dart`
- `test/document_viewer_test.dart`

### [x] M6: PDF Tools & OCR Result (tagged `m6-pdf-ocr`)
- `lib/features/pdf_tools/domain/pdf_tool.dart`
- `lib/features/pdf_tools/domain/pdf_page_content.dart`
- `lib/features/pdf_tools/domain/pdf_search_match.dart`
- `lib/features/pdf_tools/data/mock_pdf_tools.dart`
- `lib/features/pdf_tools/data/mock_pdf_document.dart`
- `lib/features/pdf_tools/application/pdf_viewer_providers.dart`
- `lib/features/pdf_tools/presentation/screens/pdf_viewer_screen.dart`
- `lib/features/pdf_tools/presentation/widgets/pdf_page_card.dart`
- `lib/features/pdf_tools/presentation/widgets/pdf_bottom_dock.dart`
- `lib/features/pdf_tools/presentation/widgets/pdf_search_bar.dart`
- `lib/features/pdf_tools/presentation/widgets/pdf_search_jump_card.dart`
- `lib/features/pdf_tools/presentation/sheets/pdf_toolkit_drawer.dart`
- `lib/features/pdf_tools/presentation/dialogs/pdf_help_dialog.dart`
- `lib/features/pdf_tools/presentation/dialogs/add_password_dialog.dart`
- `lib/features/ocr/domain/ocr_result.dart`
- `lib/features/ocr/data/mock_ocr_result.dart`
- `lib/features/ocr/application/ocr_provider.dart`
- `lib/features/ocr/presentation/screens/ocr_result_screen.dart`
- `lib/features/ocr/presentation/widgets/ocr_summary_card.dart`
- `lib/features/ocr/presentation/widgets/ocr_content_card.dart`
- `test/pdf_tools_and_ocr_test.dart`

### [x] M7: Trash (tagged `m7-trash`)
- `lib/features/trash/domain/trash_item.dart`
- `lib/features/trash/domain/trash_repository.dart`
- `lib/features/trash/data/mock_trash.dart`
- `lib/features/trash/data/mock_trash_repository.dart`
- `lib/features/trash/application/trash_providers.dart`
- `lib/features/trash/presentation/screens/trash_screen.dart`
- `lib/features/trash/presentation/widgets/trash_card.dart`
- `lib/features/trash/presentation/widgets/trash_empty_state.dart`
- `lib/features/trash/presentation/widgets/trash_info_banner.dart`
- `lib/features/trash/presentation/widgets/trash_selection_bottom_bar.dart`
- `lib/features/trash/presentation/sheets/trash_item_options_sheet.dart`
- `test/trash_test.dart`

### [x] M8: Settings (tagged `m8-settings`)
- `lib/features/settings/domain/app_settings.dart`
- `lib/features/settings/domain/settings_repository.dart`
- `lib/features/settings/data/mock_settings_repository.dart`
- `lib/features/settings/application/settings_provider.dart`
- `lib/features/settings/presentation/screens/settings_screen.dart`
- `lib/features/settings/presentation/widgets/backup_appearance_sections.dart`
- `lib/features/settings/presentation/widgets/document_camera_sections.dart`
- `lib/features/settings/presentation/widgets/app_about_sections.dart`
- `lib/features/settings/presentation/dialogs/theme_select_dialog.dart`
- `lib/features/settings/presentation/dialogs/scan_quality_dialog.dart`
- `lib/features/settings/presentation/dialogs/recent_count_dialog.dart`
- `lib/features/settings/presentation/dialogs/date_format_dialog.dart`
- `lib/features/settings/presentation/dialogs/name_format_dialog.dart`
- `lib/features/settings/presentation/dialogs/color_filter_dialog.dart`
- `test/settings_test.dart`

### [x] M9: Premium Paywall (tagged `m9-premium`)
- `lib/features/premium/domain/premium_plan.dart`
- `lib/features/premium/data/mock_plans.dart`
- `lib/features/premium/application/premium_provider.dart`
- `lib/features/premium/presentation/screens/premium_screen.dart`
- `lib/features/premium/presentation/widgets/premium_hero_medallion.dart`
- `lib/features/premium/presentation/widgets/premium_features_card.dart`
- `lib/features/premium/presentation/widgets/premium_plan_card.dart`
- `test/premium_test.dart`

### [x] M10: UI Quality Pass & Polish (tagged `m10-ui-polish`)
- `lib/dev/ui_gallery/gallery_entries.dart` (single source of truth registry for 72 screens)
- `test/gallery_smoke_test.dart` (table-driven smoke test across 4 viewport & scale configurations)
- `docs/UI_AUDIT.md` (mockup verification matrix and WCAG AA dark mode contrast check)
- `docs/COMING_LATER_INVENTORY.md` (complete inventory of simulated & dummy actions)
- `README.md` (project documentation and test instructions)

### [x] M11: First-Run Flow & Global Search (tagged `m11-first-run-search`)
- `docs/design_specs/M11_first_run_and_search.md`
- `lib/core/widgets/brand/app_logo.dart`, `illustration_frame.dart`, `lib/core/utils/text_highlight.dart`
- `lib/features/onboarding/` (Splash, Onboarding 3 pages + painters, Permissions, FirstRun state)
- `lib/features/auth/` (Google Drive backup Sign-In, Google G painter, SignIn state)
- `lib/features/search/` (Mock search index, pure Dart search engine, SearchScreen, SearchFiltersSheet)
- `test/m11_first_run_and_search_test.dart`

### [x] M12: Folders, Home Selection, Sort, Merge & Document Options (tagged `m12-folders-selection`)
- `docs/design_specs/M12_folders_and_home_selection.md`
- `lib/core/utils/name_validator.dart`, `lib/core/theme/folder_style_tokens.dart`
- `lib/core/widgets/selection/` (`selection_check_circle.dart`, `selection_top_bar.dart`, `selection_action_bar.dart`)
- `lib/features/home/domain/sort_option.dart`, `lib/features/home/application/` (`library_store.dart`, `selection_provider.dart`, `sort_providers.dart`, `library_state.dart`, `library_undo.dart`, `library_mutations.dart`)
- `lib/features/folders/` (`FolderDetailScreen`, `NewFolderSheet`, `FolderOptionsSheet`, `RenameFolderDialog`, `DeleteFolderDialog`)
- `lib/features/home/presentation/` (`SortSheet`, `MoveToFolderSheet`, `DocumentOptionsSheet`, `SelectionMoreSheet`, `MergeDialog`, `BulkDeleteDialog`)
- `test/m12_folders_and_selection_test.dart`

### [x] M13: Export & Backup and Sync (tagged `m13-export-backup`)
- `docs/design_specs/M13_export_and_backup.md`
- `lib/features/export/` (`ExportFormat`, `ExportOptions`, `estimateSizeMb`, `evaluatePasswordStrength`, `FileNameValidator`, `ExportController`, `ExportSheet`, `SetPasswordDialog`, `ExportProgressDialog`, `ExportSuccessScreen`, `ExportHostScreen`)
- `lib/features/backup/` (`BackupState`, `BackupErrorKind`, `BackupSettings`, `BackupSnapshot`, `BackupRepository`, `MockBackupRepository`, `BackupController`, `RestoreController`, `BackupSyncScreen`, `RestoreSheet`, `RestoreProgressDialog`, `AutoBackupFrequencySheet`)
- `test/m13_export_and_backup_test.dart`

### [x] M14: OCR Languages, Accent Themes, Dark-Mode Audit & QR (tagged `m14-languages-themes-qr`)
- `docs/design_specs/M14_ocr_languages_themes_qr.md`
- `lib/features/ocr_languages/` (`OcrLanguage`, `LanguageStatus`, `filterLanguages`, `LanguageRules`, `mockLanguageCatalog`, `OcrLanguagesNotifier`, `ocrDefaultLanguageProvider`, `LanguagePickerSheet`, `OcrLanguageManagerScreen`, `MobileDataDownloadDialog`, `DeleteLanguageDialog`)
- `lib/features/themes/` + `lib/core/theme/` (`AccentPreset`, `AccentPresets`, `AppTheme.lightFor`, `AppTheme.darkFor`, `themeModeProvider`, `accentPresetProvider`, `amoledProvider`, `ThemesScreen`, `ThemePresetCard`)
- `lib/features/qr/` (`QrPayload`, `parseQrPayload`, `QrGenerator`, `QrHistoryEntry`, `QrHistoryRepository`, `MockQrHistoryRepository`, `QrHistoryNotifier`, `QrResultSheet`, `QrHistoryScreen`, `QrGeneratorScreen`, `QrPlaceholderPainter`)
- `test/theme_contrast_test.dart`, `test/m14_languages_themes_qr_test.dart`

### [x] M15: Signature, Annotation & Watermark with Page Numbers (tagged `m15-signature-annotation-watermark`)
- `docs/design_specs/M15_signature_annotation_watermark.md`
- `lib/features/annotation/` (`NormalizedPoint`, `Annotation`, `geometry.dart`, `AnnotationHistory`, `AnnotationPalette`, `AnnotationRepository`, `MockAnnotations`, `PageAnnotationsNotifier`, `AnnotationEditorNotifier`, `AnnotationEditorScreen`, `AnnotationPainter`, `AnnotationContextBar`, `AnnotationToolRow`, `TextAnnotationDialog`, `AnnotationSelectionOverlay`, `DocumentOverlay`)
- `lib/features/signature/` (`SavedSignature`, `mock_signatures.dart`, `SavedSignaturesNotifier`, `SignatureStrokesPainter`, `SignaturePadControls`, `SignaturePadSheet`, `SignatureManagerScreen`, `SignPlacementOverlay`, `SignPlacementScreen`)
- `lib/features/watermark/` (`WatermarkSpec`, `PageNumberSpec`, `watermarkProvider`, `pageNumbersProvider`, `WatermarkOverlay`, `WatermarkControlsCard`, `PageNumberControlsCard`, `WatermarkScreen`)
- `test/m15_signature_annotation_watermark_test.dart`

### [x] M16: PDF Tools Suite & Hub (tagged `m16-pdf-tools`)
- `docs/design_specs/M16_pdf_tools.md`
- `lib/dev/frame_timing_logger.dart`
- `lib/core/widgets/dialogs/job_progress_dialog.dart`, `lib/core/widgets/feedback/tool_result_view.dart`
- `lib/features/pdf_tools/` (pure domain for ranges, merge, split, compress, page size, page edits, images, text, zip, password checker, repository; `ToolJobController`; `PdfToolsHubScreen`, `MergePdfScreen`, `SplitPdfScreen`, `CompressPdfScreen`, `PageSizeScreen`, `RotateDeletePagesScreen`, `ImagesToPdfScreen`, `TextToPdfScreen`, `ToolResultScreen`, pickers, dialogs, sheets, flows)
- `test/m16_pdf_tools_test.dart`

### [x] M17: Library Organisation & Settings Sub-Screens (tagged `m17-library-organisation`)
- `docs/design_specs/M17_library_organisation_and_settings_screens.md`
- `lib/core/widgets/chips/tag_chip.dart`
- `lib/features/tags/` (`Tag`, `tag_rules.dart`, `MockTagsRepository`, `TagsStoreNotifier`, `homeTagFilterProvider`, `TagEditorSheet`, `TagPickerSheet`, `DeleteTagDialog`, `ManageTagsScreen`)
- `lib/features/library/` (`favourites_rules.dart`, `home_sections.dart`, `document_details.dart`, `FavouritesScreen`, `AllDocumentsScreen`, `LibraryDocumentDetailsSheet`)
- `lib/features/home/presentation/widgets/` (`HomeToolsRow`, `HomeTagsRow`, `HomeFavouritesRow`, updated `HomeDocumentsSection` & `HomeScreen`)
- `lib/features/settings/` (`email_rules.dart`, `pdf_defaults.dart`, `app_language.dart`, `settings_sub_providers.dart`, `PdfSettingsScreen`, `SavedEmailsScreen`, `ToEmailSheet`, `AppLanguageScreen`)
- `test/m17_library_and_settings_test.dart`

### [x] M18: App Lock & System States (tagged `m18-app-lock-system-states`)
- `docs/design_specs/M18_app_lock_and_system_states.md`
- `lib/core/widgets/inputs/` (`PinDots`, `PinKeypad`)
- `lib/features/app_lock/` (`pin_rules.dart`, `lockout_policy.dart`, `auto_lock_policy.dart`, `biometric_policy.dart`, `app_lock_settings.dart`, `document_lock_rules.dart`, `PinVault`/`InMemoryPinVault`, `BiometricAuthenticator`/`MockBiometricAuthenticator`, `AppLockNotifier`, `PinSetupController`, `PinSetupScreen`, `LockScreen`, `ForgotPinSheet`, `AppLockSettingsScreen`, `PinVerifyScreen`, `PrivacyCover`, `LockedDocumentPlaceholder`, `DocumentUnlockGate`) + `lib/app/app_lock_gate.dart`
- `lib/features/system_states/` (`storage_check.dart`, `connectivity_status.dart`, `permission_service.dart`, `document_resolver.dart`, `system_state_providers.dart`, `ConnectivityBanner`, `NoInternetView`, `AppErrorView`, `DocumentNotFoundView`, `NotFoundScreen`, `PermissionDeniedView`, `LowStorageDialog`, `HomeSkeleton`, `DocumentListSkeleton`, `PageGridSkeleton`)
- `test/m18_app_lock_and_system_states_test.dart`

### [x] M19: Support, Legal, Storage & Account (tagged `m19-support-legal-account`)
- `docs/design_specs/M19_support_legal_storage_account.md`, `docs/RELEASE_BLOCKERS.md`, `docs/LOGIC_PHASE_HANDOFF.md`
- `lib/core/constants/app_config.dart`, `lib/app/m19_routes.dart`
- `lib/features/help/` (`FaqCategory`, `FaqItem`, `searchFaq`, `kFaqItems`, `HelpSearchNotifier`, `HelpScreen`, `FaqAccordionCard`)
- `lib/features/support/` (`FeedbackType`, `validateFeedbackMessage`, `validateOptionalEmail`, `DiagnosticsInfo`, `buildFeedbackMailto`, `shouldPromptForRating`, `buildShareText`, `FeedbackDraftNotifier`, `FeedbackScreen`, `RateAppDialog`)
- `lib/features/legal/` & `lib/features/about/` (`LegalDocument`, `kLegalTextIsFinal`, `kPrivacyPolicyDraft`, `kTermsOfUseDraft`, `LegalScreen`, `AboutScreen`)
- `lib/features/storage/` (`StorageUsage`, `StorageCategory`, `formatSize`, `isLowSpace`, `clearCache`, `storageUsageProvider`, `StorageScreen`, `StorageHeaderCard`)
- `lib/features/account/` (`AccountPlan`, `AccountUser`, `DeleteAccountOptions`, `canConfirmDeletion`, `buildDeletionSteps`, `subscriptionWarningNeeded`, `AccountRepository`, `DeleteAccountController`, `AccountScreen`, `DeleteAccountScreen`, `DeleteProgressDialog`)
- `test/release_blockers_test.dart`, `test/m19_domain_test.dart`, `test/m19_screens_test.dart`

### [x] M20 (Part A): UI Audit, Dead-End Completion & Freeze
- `lib/core/stubs/stub_action.dart` (`StubKind`, `showStubNotice`), `test/stub_helper_test.dart`
- `lib/features/local_backup/` (`LocalBackup`, `LocalBackupSettings`, `local_backup_rules.dart`, `localBackupsProvider`, `LocalBackupSettingsScreen`, `LocalBackupListScreen`)
- `lib/features/import_export/` (`ImportCandidate`, `validateImportBatch`, `ImportController`, `DocumentImportExportScreen`, `ImportProgressDialog`)
- `lib/app/route_registry.dart`, `lib/app/m20_routes.dart`, `tool/audit_navigation.dart`, `test/navigation_audit_test.dart`, `test/back_navigation_test.dart`
- `lib/dev/debug_state_params.dart` (`debugStatesEnabledProvider`, sanitizers), `test/security_state_params_test.dart`
- `test/a3_local_backup_import_export_test.dart`, `test/goldens/layout_goldens_test.dart` (48 PNGs)
- `docs/design_specs/M20_ui_audit_and_freeze.md`, `docs/NAVIGATION_MAP.md`, `docs/BACK_NAVIGATION.md`, `docs/UI_AUDIT.md`, `docs/UI_COMPLETE.md`

### [x] M20 (Part B): Clear Dummy Data & Logic Status (`dummy-data-cleared`)
- `docs/DUMMY_DATA_INVENTORY.md` (62 items classified A–E)
- `lib/dev/fixtures/` (9 modular fixture files + `demoOverrides()`; deleted 18 obsolete `lib/features/*/data/mock_*.dart` files)
- `lib/dev/demo_data_scope.dart` (`DemoRootScope`, `demoDataProvider`, UI Gallery Demo Data switch)
- Privacy cleanup across `lib/`, `test/`, and `docs/` (leaving `mockups/` untouched)
- `test/helpers/test_app_helper.dart`, `test/no_dev_imports_test.dart`, `test/no_dummy_markers_test.dart`, `test/empty_app_smoke_test.dart`
- `docs/LOGIC_STATUS.md` (80-item Phase 2 matrix `F-001`–`F-080`, wave roadmap, device/OS requirements, top 10 risks)





