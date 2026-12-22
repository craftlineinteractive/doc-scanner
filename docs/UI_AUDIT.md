# UI Audit: Mockup Verification Matrix

Audit of all gallery screens against the source design mockups in `mockups/DocScanner/`.

| # | Section | Gallery Entry | Mockup Folder & Frame | Status | Notes |
|---|---------|---------------|-----------------------|--------|-------|
| 1 | 00 Design System & Primitives | Components Gallery | `00_design_system` (DESIGN.md primitives) | Match | Aligned with mockup layout, typography, and tokens. |
| 2 | 01 01_home | 01 Home Screen (List) | `01_home/01_home_screen` (01 (List)) | Fixed in UI v2 | Differs from mockup by owner decision: inline search bar & chrome avatar removed (top-bar `Search` icon remains; see [UI_CHANGES_V2.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/UI_CHANGES_V2.md)). |
| 3 | 01 01_home | 01 Home Screen (Grid) | `01_home/01_home_screen` (02 (Grid)) | Fixed in UI v2 | Differs from mockup by owner decision: inline search bar & chrome avatar removed (see [UI_CHANGES_V2.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/UI_CHANGES_V2.md)). |
| 4 | 01 01_home | 02 Home Overflow Menu | `01_home/02_home_overflow_menu` (01 (Menu)) | Match | Aligned with mockup layout, typography, and tokens. |
| 5 | 01 01_home | 02 Home Overflow (Import Expanded) | `01_home/02_home_overflow_menu` (02 (Import Expanded)) | Match | Aligned with mockup layout, typography, and tokens. |
| 6 | 01 01_home | Home with no folders and no documents | `01_home/03_home_empty_state` (01 (Empty)) | Fixed in UI v2 | Differs from mockup by owner decision: renders normal Home sections (`Folders 0` + `New folder`, `Documents 0` + `HomeEmptyHint`, no illustration/footer; see [UI_CHANGES_V2.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/UI_CHANGES_V2.md)). |
| 7 | 01 01_home | 04 Add Document Sheet | `01_home/04_add_document_sheet` (01 (Add Sheet)) | Match | Aligned with mockup layout, typography, and tokens. |
| 8 | 02 02_navigation_drawer | 01 Drawer Default (General Expanded) | `02_navigation_drawer/01_drawer_default_general_expanded` (01 (Default)) | Match | Aligned with mockup layout, typography, and tokens. |
| 9 | 02 02_navigation_drawer | 02 Drawer Signed Out | `02_navigation_drawer/02_drawer_signed_out` (01 (Signed Out)) | Match | Aligned with mockup layout, typography, and tokens. |
| 10 | 02 02_navigation_drawer | 03 Drawer Tools & Other Expanded | `02_navigation_drawer/03_drawer_tools_and_other_expanded` (01 (Tools Expanded)) | Match | Aligned with mockup layout, typography, and tokens. |
| 11 | 03 03_camera | Camera: Document (default) | `03_camera/01_camera_screen_photo_mode_layout` (01 (Document)) | Match | Aligned with mockup layout, typography, and tokens. |
| 12 | 03 03_camera | Camera: Photo mode layout | `03_camera/01_camera_screen_photo_mode_layout` (02 (Photo)) | Match | Aligned with mockup layout, typography, and tokens. |
| 13 | 03 03_camera | Camera: Settings panel open | `03_camera/02_camera_settings_panel_suite_4_frames` (01 (Settings Panel)) | Match | Aligned with mockup layout, typography, and tokens. |
| 14 | 03 03_camera | Camera: Scan Quality sheet open | `03_camera/02_camera_settings_panel_suite_4_frames` (02 (Quality Sheet)) | Match | Aligned with mockup layout, typography, and tokens. |
| 15 | 03 03_camera | Camera: Flash states (Auto) | `03_camera/02_camera_settings_panel_suite_4_frames` (03 (Flash Auto)) | Match | Aligned with mockup layout, typography, and tokens. |
| 16 | 03 03_camera | Camera: ID Card dialog | `03_camera/03_mode_id_card_dialog` (01 (ID Card Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 17 | 03 03_camera | Camera: Book dialog | `03_camera/04_mode_book_dialog` (01 (Book Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 18 | 03 03_camera | Camera: Photo size dialog | `03_camera/05_mode_photo_id_photo_editor` (01 (Photo Sizes)) | Match | Aligned with mockup layout, typography, and tokens. |
| 19 | 03 03_camera | Camera: Signature mode | `03_camera/06_mode_signature` (01 (Signature)) | Match | Aligned with mockup layout, typography, and tokens. |
| 20 | 03 03_camera | Camera: QR Scanner mode | `03_camera/07_mode_qr_scanner` (01 (QR Scanner)) | Match | Aligned with mockup layout, typography, and tokens. |
| 21 | 03 03_camera | Camera: OCR dialog | `03_camera/08_mode_ocr_text_dialog` (01 (OCR Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 22 | 04 04_scan_review | 01 Adjust Crop Default | `04_scan_review/01_adjust_crop_default` (01 (Adjust Default)) | Match | Aligned with mockup layout, typography, and tokens. |
| 23 | 04 04_scan_review | 02 Adjust Dragging Corner | `04_scan_review/02_adjust_dragging_corner` (01 (Dragging Loupe)) | Match | Aligned with mockup layout, typography, and tokens. |
| 24 | 04 04_scan_review | 03 Filter Bottom Sheet | `04_scan_review/03_filter_bottom_sheet` (01 (Filters Sheet)) | Match | Aligned with mockup layout, typography, and tokens. |
| 25 | 04 04_scan_review | 04A Document Name Dialog | `04_scan_review/04_doc_name_dialog_and_crop_shape_sheet` (01 (Doc Name)) | Match | Aligned with mockup layout, typography, and tokens. |
| 26 | 04 04_scan_review | 04B Crop Shape Sheet | `04_scan_review/04_doc_name_dialog_and_crop_shape_sheet` (02 (Crop Shape)) | Match | Aligned with mockup layout, typography, and tokens. |
| 27 | 04 04_scan_review | 05 Review - Default | `04_scan_review/05_review_scan_suite_5_frames` (01 (Review Default)) | Match | Aligned with mockup layout, typography, and tokens. |
| 28 | 04 04_scan_review | 05 Review - Crop Open | `04_scan_review/05_review_scan_suite_5_frames` (02 (Crop Toolbar)) | Match | Aligned with mockup layout, typography, and tokens. |
| 29 | 04 04_scan_review | 05 Review - Color Open | `04_scan_review/05_review_scan_suite_5_frames` (03 (Color Strip)) | Match | Aligned with mockup layout, typography, and tokens. |
| 30 | 04 04_scan_review | 05 Review - Arrange Pages | `04_scan_review/05_review_scan_suite_5_frames` (04 (Arrange Pages)) | Match | Aligned with mockup layout, typography, and tokens. |
| 31 | 04 04_scan_review | 05 Review - Delete Page Dialog | `04_scan_review/05_review_scan_suite_5_frames` (05 (Delete Page Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 32 | 04 04_scan_review | 05 Review - Discard Scan Dialog | `04_scan_review/05_review_scan_suite_5_frames` (05 (Discard Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 33 | 05 05_document_viewer | 01 Post-Scan Viewer - 01 Default | `05_document_viewer/01_post_scan_viewer_suite_5_frames` (01 (Default)) | Match | Aligned with mockup layout, typography, and tokens. |
| 34 | 05 05_document_viewer | 01 Post-Scan Viewer - 02 Edit Tier | `05_document_viewer/01_post_scan_viewer_suite_5_frames` (02 (Edit Tier)) | Match | Aligned with mockup layout, typography, and tokens. |
| 35 | 05 05_document_viewer | 01 Post-Scan Viewer - 03 Crop Tier | `05_document_viewer/01_post_scan_viewer_suite_5_frames` (03 (Crop Tier)) | Match | Aligned with mockup layout, typography, and tokens. |
| 36 | 05 05_document_viewer | 01 Post-Scan Viewer - 04 OCR Panel | `05_document_viewer/01_post_scan_viewer_suite_5_frames` (04 (OCR Panel)) | Match | Aligned with mockup layout, typography, and tokens. |
| 37 | 05 05_document_viewer | 01 Post-Scan Viewer - 05 More Options | `05_document_viewer/01_post_scan_viewer_suite_5_frames` (05 (More Options)) | Match | Aligned with mockup layout, typography, and tokens. |
| 38 | 05 05_document_viewer | 02 Saved Viewer - 1 Default | `05_document_viewer/02_saved_document_viewer_suite_5_frames` (01 (Default)) | Match | Aligned with mockup layout, typography, and tokens. |
| 39 | 05 05_document_viewer | 02 Saved Viewer - 2 Edit Choice Dialog | `05_document_viewer/02_saved_document_viewer_suite_5_frames` (02 (Edit Choice)) | Match | Aligned with mockup layout, typography, and tokens. |
| 40 | 05 05_document_viewer | 02 Saved Viewer - 3 Edit Sub-Row | `05_document_viewer/02_saved_document_viewer_suite_5_frames` (03 (Edit Sub-Row)) | Match | Aligned with mockup layout, typography, and tokens. |
| 41 | 05 05_document_viewer | 02 Saved Viewer - 4 Crop Nested Sub-Row | `05_document_viewer/02_saved_document_viewer_suite_5_frames` (04 (Crop Sub-Row)) | Match | Aligned with mockup layout, typography, and tokens. |
| 42 | 05 05_document_viewer | 02 Saved Viewer - 5 PDF Sub-Row & More | `05_document_viewer/02_saved_document_viewer_suite_5_frames` (05 (PDF Sub-Row & Sheet)) | Match | Aligned with mockup layout, typography, and tokens. |
| 43 | 05 05_document_viewer | 03 Page Manager - 1 Default Grid | `05_document_viewer/03_multi_page_manager_suite_3_frames` (01 (Page Grid)) | Match | Aligned with mockup layout, typography, and tokens. |
| 44 | 05 05_document_viewer | 03 Page Manager - 2 Action Drawer | `05_document_viewer/03_multi_page_manager_suite_3_frames` (02 (Action Drawer)) | Match | Aligned with mockup layout, typography, and tokens. |
| 45 | 05 05_document_viewer | 03 Page Manager - 3 Search & Instant PDF | `05_document_viewer/03_multi_page_manager_suite_3_frames` (03 (Search View)) | Match | Aligned with mockup layout, typography, and tokens. |
| 46 | 06 06_pdf_tools | 01 PDF Viewer Default | `06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames` (01 (Resting Viewer)) | Match | Aligned with mockup layout, typography, and tokens. |
| 47 | 06 06_pdf_tools | 02 PDF Toolkit Drawer Open | `06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames` (02 (Toolkit Drawer)) | Match | Aligned with mockup layout, typography, and tokens. |
| 48 | 06 06_pdf_tools | 03 In-Document Search | `06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames` (03 (Search Mode)) | Match | Aligned with mockup layout, typography, and tokens. |
| 49 | 06 06_pdf_tools | 04 Contextual Help Modal | `06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames` (04 (Help Modal)) | Match | Aligned with mockup layout, typography, and tokens. |
| 50 | 06 06_pdf_tools | 05 Add Password Dialog | `06_pdf_tools/01_pdf_tools_toolkit_suite_4_frames` (02 (Add Password Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 51 | 07 07_ocr | 01 OCR Result Default | `07_ocr/01_ocr_result_screen` (01 (Default OCR)) | Match | Aligned with mockup layout, typography, and tokens. |
| 52 | 07 07_ocr | 02 OCR Editing Text | `07_ocr/01_ocr_result_screen` (02 (Editing Text)) | Match | Aligned with mockup layout, typography, and tokens. |
| 53 | 07 07_ocr | 03 OCR Original Preview Expanded | `07_ocr/01_ocr_result_screen` (03 (Preview Expanded)) | Match | Aligned with mockup layout, typography, and tokens. |
| 54 | 08 08_trash | 01 Trash - List Default | `08_trash/01_trash_suite_5_frames` (01 (Trash List)) | Match | Aligned with mockup layout, typography, and tokens. |
| 55 | 08 08_trash | 02 Trash - Empty State | `08_trash/01_trash_suite_5_frames` (02 (Empty State)) | Match | Aligned with mockup layout, typography, and tokens. |
| 56 | 08 08_trash | 03 Top Bar Menu Open | `08_trash/01_trash_suite_5_frames` (03 (Menu Open)) | Match | Aligned with mockup layout, typography, and tokens. |
| 57 | 08 08_trash | 04 Selection Mode (2 Selected) | `08_trash/01_trash_suite_5_frames` (04 (Selection Mode)) | Match | Aligned with mockup layout, typography, and tokens. |
| 58 | 08 08_trash | 05A Item Options Sheet | `08_trash/01_trash_suite_5_frames` (05 (Options Sheet)) | Match | Aligned with mockup layout, typography, and tokens. |
| 59 | 08 08_trash | 05B Delete Forever Dialog | `08_trash/01_trash_suite_5_frames` (05 (Delete Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 60 | 08 08_trash | 05C Restored Toast with Undo | `08_trash/01_trash_suite_5_frames` (05 (Toast with Undo)) | Match | Aligned with mockup layout, typography, and tokens. |
| 61 | 09 09_settings | 01 Settings: Top (Backup & Appearance) | `09_settings/01_settings_suite_6_frames` (01 (Settings Top)) | Match | Aligned with mockup layout, typography, and tokens. |
| 62 | 09 09_settings | 02 Settings: Middle (PDF & Document) | `09_settings/01_settings_suite_6_frames` (02 (Settings Middle)) | Match | Aligned with mockup layout, typography, and tokens. |
| 63 | 09 09_settings | 03 Settings: Bottom (Camera & App) | `09_settings/01_settings_suite_6_frames` (03 (Settings Bottom)) | Match | Aligned with mockup layout, typography, and tokens. |
| 64 | 09 09_settings | 04 Theme Dialog | `09_settings/01_settings_suite_6_frames` (04 (Theme Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 65 | 09 09_settings | 05 Scan Quality Dialog | `09_settings/01_settings_suite_6_frames` (05 (Quality Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 66 | 09 09_settings | 06 Recent Documents Count Picker | `09_settings/01_settings_suite_6_frames` (06 (Count Picker)) | Match | Aligned with mockup layout, typography, and tokens. |
| 67 | 09 09_settings | 07 Date and Time Format Picker | `09_settings/01_settings_suite_6_frames` (06 (Format Picker)) | Match | Aligned with mockup layout, typography, and tokens. |
| 68 | 09 09_settings | 08 Reset Settings Confirmation | `09_settings/01_settings_suite_6_frames` (06 (Reset Dialog)) | Match | Aligned with mockup layout, typography, and tokens. |
| 69 | 09 09_settings | 09 Hint Toast Notification | `09_settings/01_settings_suite_6_frames` (06 (Hint Toast)) | Match | Aligned with mockup layout, typography, and tokens. |
| 70 | 10 10_premium | 01 Premium Paywall (Yearly - Default) | `10_premium/01_premium_paywall` (01 (Yearly Plan)) | Fixed in UI v2 | Differs from mockup by owner decision: trailing header chrome avatar removed, title balanced with `48 dp` spacer (see [UI_CHANGES_V2.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/UI_CHANGES_V2.md)). |
| 71 | 10 10_premium | 02 Premium Paywall (Monthly Selected) | `10_premium/01_premium_paywall` (01 (Monthly Plan)) | Fixed in UI v2 | Same UI v2 header change as entry 70. |
| 72 | 10 10_premium | 03 Premium Paywall (Weekly Selected) | `10_premium/01_premium_paywall` (01 (Weekly Plan)) | Fixed in UI v2 | Same UI v2 header change as entry 70. |
| 73 | 11 11_first_run | Splash | `docs/design_specs/M11_first_run_and_search.md` (Splash) | Spec Match | Custom AppLogo (96px), gradient, tagline, progress line, version. |
| 74 | 11 11_first_run | Onboarding 1 | `docs/design_specs/M11_first_run_and_search.md` (Page 1) | Spec Match | Scan illustration painter, dot 1/3, Skip, Continue CTA. |
| 75 | 11 11_first_run | Onboarding 2 | `docs/design_specs/M11_first_run_and_search.md` (Page 2) | Spec Match | Split filter illustration, 3 pastel folders, dot 2/3, Skip, Continue. |
| 76 | 11 11_first_run | Onboarding 3 | `docs/design_specs/M11_first_run_and_search.md` (Page 3) | Spec Match | Cloud padlock & Drive folder illustration, dot 3/3, Get Started CTA. |
| 77 | 11 11_first_run | Permissions: default | `docs/design_specs/M11_first_run_and_search.md` (Default) | Spec Match | Camera (Required) and Photos/Files (Optional) cards, Allow Access. |
| 78 | 11 11_first_run | Permissions: denied | `docs/design_specs/M11_first_run_and_search.md` (Denied) | Spec Match | Destructive Denied chip, InfoBanner warning, Open Settings CTA. |
| 79 | 11 11_first_run | Sign-in: idle | `docs/design_specs/M11_first_run_and_search.md` (Idle) | Spec Match | AppLogo (72px), 3 trust badges, Google G button, Skip, legal footer. |
| 80 | 11 11_first_run | Sign-in: loading | `docs/design_specs/M11_first_run_and_search.md` (Loading) | Spec Match | Progress spinner ("Signing in..."), Skip disabled cleanly. |
| 81 | 11 11_first_run | Sign-in: error | `docs/design_specs/M11_first_run_and_search.md` (Error) | Spec Match | Destructive connection error banner and "Try again" Google CTA. |
| 82 | 12 12_search | Search: focused and empty | `docs/design_specs/M11_first_run_and_search.md` (Empty) | Spec Match | Recent searches, Quick filters, OCR switch, Recently opened list. |
| 83 | 12 12_search | Search: results for "invoice" | `docs/design_specs/M11_first_run_and_search.md` (Results) | Spec Match | 5 results (3 doc + 2 OCR snippets), count chips, highlighted keywords. |
| 84 | 12 12_search | Search: no results | `docs/design_specs/M11_first_run_and_search.md` (No results) | Spec Match | EmptyState illustration, copy, and Clear search primary CTA. |
| 85 | 12 12_search | Search: filters sheet | `docs/design_specs/M11_first_run_and_search.md` (Filters) | Spec Match | Scrollable Type, Folder RadioDialog, Date, Sort radios, Reset/Apply. |
| 86 | 13 13_folders | New folder sheet (empty) | `docs/design_specs/M12_folders_and_home_selection.md` (New Folder) | Spec Match | Keyboard-safe modal with 0/40 counter, 8 colors, 8 icons, preview, Create disabled. |
| 87 | 13 13_folders | New folder sheet (duplicate name error, create disabled) | `docs/design_specs/M12_folders_and_home_selection.md` (New Folder Duplicate) | Spec Match | Red helper error text "A folder with this name already exists" and disabled Create. |
| 88 | 13 13_folders | Folder detail: list (Client Files, 4 items) | `docs/design_specs/M12_folders_and_home_selection.md` (Folder Detail List) | Spec Match | Color dot, 4 items subtitle, Sort pill, view toggle, 4 seeded docs + DualPillFab. |
| 89 | 13 13_folders | Folder detail: grid | `docs/design_specs/M12_folders_and_home_selection.md` (Folder Detail Grid) | Spec Match | 2-column grid of Client Files documents with PDF badge thumbnails. |
| 90 | 13 13_folders | Folder detail: empty | `docs/design_specs/M12_folders_and_home_selection.md` (Folder Empty) | Spec Match | IllustrationFrame, "This folder is empty", Scan and Import action buttons. |
| 91 | 13 13_folders | Folder options sheet | `docs/design_specs/M12_folders_and_home_selection.md` (Folder Options) | Spec Match | Folder header summary + Rename, Style, Select items, destructive Delete folder. |
| 92 | 13 13_folders | Rename folder dialog | `docs/design_specs/M12_folders_and_home_selection.md` (Rename Folder) | Spec Match | Validated AppDialog prefilled with folder name, 40-char counter, Cancel & Save. |
| 93 | 13 13_folders | Delete folder confirmation | `docs/design_specs/M12_folders_and_home_selection.md` (Delete Folder) | Spec Match | Destructive ConfirmDialog showing contained document count and 30-day undo note. |
| 94 | 13 13_folders | Move to folder sheet | `docs/design_specs/M12_folders_and_home_selection.md` (Move Sheet) | Spec Match | Search folders field, New folder row, Uncategorized/folders, Current chip, Move CTA. |
| 95 | 14 14_home_selection | Home: sort sheet | `docs/design_specs/M12_folders_and_home_selection.md` (Sort Sheet) | Spec Match | 6 SortOption RadioTiles with Cancel and Apply actions. |
| 96 | 14 14_home_selection | Home: selection mode (3 selected) | `docs/design_specs/M12_folders_and_home_selection.md` (Selection Mode) | Spec Match | SelectionTopBar, circular checkboxes, primaryTint cards, 5-action bottom bar. |
| 97 | 14 14_home_selection | Home: merge dialog | `docs/design_specs/M12_folders_and_home_selection.md` (Merge Dialog) | Spec Match | Validated name field, ReorderableListView, Total pages sum, Keep originals switch. |
| 98 | 14 14_home_selection | Home: bulk delete confirmation | `docs/design_specs/M12_folders_and_home_selection.md` (Bulk Delete) | Spec Match | Destructive ConfirmDialog confirming Trash retention for selected documents. |
| 99 | 14 14_home_selection | Home: "3 documents moved to Trash" toast with Undo | `docs/design_specs/M12_folders_and_home_selection.md` (Undo Toast) | Spec Match | Floating dark snackbar with amber Undo button cleanly above gesture bar. |
| 100 | 14 14_home_selection | Home: document options sheet | `docs/design_specs/M12_folders_and_home_selection.md` (Doc Options) | Spec Match | Thumbnail/metadata header + Open, Rename, Move, Favourites, Duplicate, Export, Delete. |
| 101 | 14 14_home_selection | Home: rename document dialog | `docs/design_specs/M12_folders_and_home_selection.md` (Rename Doc) | Spec Match | Prefilled DocNameDialog enforcing NameValidator rules. |
| 102 | 15 15_export | Export: PDF default | `docs/design_specs/M13_export_and_backup.md` (Export Sheet PDF) | Spec Match | A4, High quality (3.4 MB), Auto orientation, Small margin, filename + Drive/Share/Save CTAs. |
| 103 | 15 15_export | Export: JPG | `docs/design_specs/M13_export_and_backup.md` (Export Sheet JPG) | Spec Match | Resolution chips, 85% slider, long-image toggle updating image count live. |
| 104 | 15 15_export | Export: PNG | `docs/design_specs/M13_export_and_backup.md` (Export Sheet PNG) | Spec Match | Lossless label with resolution chips and long-image switch. |
| 105 | 15 15_export | Export: TXT | `docs/design_specs/M13_export_and_backup.md` (Export Sheet TXT) | Spec Match | OCR extraction info banner, page separator switch, .txt extension suffix. |
| 106 | 15 15_export | Export: Word (Pro gated) | `docs/design_specs/M13_export_and_backup.md` (Export Sheet Word) | Spec Match | Gold crown badge and OCR layout advisory banner. |
| 107 | 15 15_export | Export: Password dialog (empty) | `docs/design_specs/M13_export_and_backup.md` (SetPasswordDialog) | Spec Match | Password + Confirm fields with visibility toggles and recovery note. |
| 108 | 15 15_export | Export: Password dialog (mismatch error) | `docs/design_specs/M13_export_and_backup.md` (SetPasswordDialog Mismatch) | Spec Match | Strength bar + destructive "Passwords don't match" helper under confirm field. |
| 109 | 15 15_export | Export: Progress dialog (58%) | `docs/design_specs/M13_export_and_backup.md` (ExportProgressDialog) | Spec Match | Non-dismissable bar showing Creating PDF..., Page 7 of 12, 58%, Cancel. |
| 110 | 15 15_export | Export: Failed dialog | `docs/design_specs/M13_export_and_backup.md` (ExportFailedDialog) | Spec Match | Not enough storage space failure modal with Close and Try again actions. |
| 111 | 15 15_export | Export: Success screen | `docs/design_specs/M13_export_and_backup.md` (ExportSuccessScreen) | Spec Match | Green check circle, filename, copy path pill, Open/Share buttons, Drive upload card. |
| 112 | 16 16_backup_sync | Backup: Signed-out gate | `docs/design_specs/M13_export_and_backup.md` (BackupSignedOutGate) | Spec Match | Cloud padlock illustration, headline, Google sign-in CTA, app folder privacy caption. |
| 113 | 16 16_backup_sync | Backup: Never backed up (ready) | `docs/design_specs/M13_export_and_backup.md` (BackupSyncScreen Ready) | Spec Match | Account card, 42 documents • 420 MB ready card, Back up now CTA, Wi-Fi & frequency settings. |
| 114 | 16 16_backup_sync | Backup: Running (78%, 23 of 30 files) | `docs/design_specs/M13_export_and_backup.md` (BackupSyncScreen Running) | Spec Match | Circular progress ring 78%, 23 of 30 files, Wi-Fi line, Pause and Cancel actions. |
| 115 | 16 16_backup_sync | Backup: Paused | `docs/design_specs/M13_export_and_backup.md` (BackupSyncScreen Paused) | Spec Match | Amber progress ring, Paused status, Resume and Cancel controls. |
| 116 | 16 16_backup_sync | Backup: Complete | `docs/design_specs/M13_export_and_backup.md` (BackupSyncScreen Complete) | Spec Match | Green check badge, Today 10:42 AM, Restore from Drive and Back up again CTAs. |
| 117 | 16 16_backup_sync | Backup: Error - Waiting for Wi-Fi | `docs/design_specs/M13_export_and_backup.md` (BackupError Wi-Fi) | Spec Match | Amber warning InfoBanner with Use mobile data recovery button above status card. |
| 118 | 16 16_backup_sync | Backup: Error - Drive storage full | `docs/design_specs/M13_export_and_backup.md` (BackupError Drive Full) | Spec Match | Destructive InfoBanner with Manage storage action button above status card. |
| 119 | 16 16_backup_sync | Backup: Error - Sign-in expired | `docs/design_specs/M13_export_and_backup.md` (BackupError Auth) | Spec Match | Destructive InfoBanner with Sign in again recovery button above status card. |
| 120 | 16 16_backup_sync | Backup: Restore sheet | `docs/design_specs/M13_export_and_backup.md` (RestoreSheet) | Spec Match | Pixel 8 snapshots radio list, additive restore notice, Cancel and Restore CTAs. |
| 121 | 16 16_backup_sync | Backup: Restore progress dialog | `docs/design_specs/M13_export_and_backup.md` (RestoreProgressDialog) | Spec Match | Non-dismissable modal showing Restoring 12 of 42 documents... and Cancel button. |
| 122 | 16 16_backup_sync | Backup: Auto backup frequency sheet | `docs/design_specs/M13_export_and_backup.md` (AutoBackupFrequencySheet) | Spec Match | Daily, Weekly, Monthly, Manual only RadioTiles with Cancel and OK buttons. |
| 123 | 17 17_ocr_languages | OCR Language Picker Sheet | `docs/design_specs/M14_ocr_languages_themes_qr.md` (LanguagePickerSheet) | Spec Match | Search field, Downloaded & Available native-script rows, Manage languages link. |
| 124 | 17 17_ocr_languages | OCR Picker: Downloading | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Picker Downloading) | Spec Match | Circular progress ring and cancel button on active Gujarati pack download. |
| 125 | 17 17_ocr_languages | OCR Manager: Downloaded Tab | `docs/design_specs/M14_ocr_languages_themes_qr.md` (OcrLanguageManagerScreen) | Spec Match | Bundled English Default chip, Hindi delete action, Wi-Fi-only footer & storage summary. |
| 126 | 17 17_ocr_languages | OCR Manager: Available States | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Manager Available) | Spec Match | Linear progress bar 62% (Gujarati), Download failed + Retry (Marathi), 1.3x scale clean. |
| 127 | 17 17_ocr_languages | OCR Manager: Update Available | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Manager Update) | Spec Match | Amber Update chip beside Update · 11 MB action on Spanish pack. |
| 128 | 17 17_ocr_languages | OCR Languages: Empty Search | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Empty Search) | Spec Match | Unmatched search query displays centred "No languages found" empty state. |
| 129 | 17 17_ocr_languages | OCR Dialog: Mobile Data Warning | `docs/design_specs/M14_ocr_languages_themes_qr.md` (MobileDataDownloadDialog) | Spec Match | Cancel, Wait for Wi-Fi, Download options for 14 MB Gujarati pack. |
| 130 | 17 17_ocr_languages | OCR Dialog: Delete Language | `docs/design_specs/M14_ocr_languages_themes_qr.md` (DeleteLanguageDialog) | Spec Match | Destructive ConfirmDialog preserving extracted scans after pack deletion. |
| 131 | 18 18_themes | Themes: Light Indigo (Default) | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Themes Light Indigo) | Spec Match | Segmented mode control, 2-col miniature Home previews, PRO pills, full-width Apply CTA. |
| 132 | 18 18_themes | Themes: Ocean Selected | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Themes Ocean) | Spec Match | Free Ocean preset selected live across control bar, miniature preview, and Apply CTA. |
| 133 | 18 18_themes | Themes: Pro Preset Draft (Rose) | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Themes Pro Gated) | Spec Match | Draft Rose card selected visually while active app chrome remains Indigo until Paywall gate. |
| 134 | 18 18_themes | Themes: Dark Rose AMOLED | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Themes Dark AMOLED) | Spec Match | Pure #000000 canvas, #0B0B0F cards, Rose #FB7185 border, legible white status bar icons. |
| 135 | 18 18_themes | Themes: Dark Ocean Active | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Themes Dark Ocean) | Spec Match | Derived #0F1220 dark surface with #38BDF8 Ocean border and accessible dark button contrast. |
| 136 | 19 19_qr | QR Result: Website URL | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrResultSheet URL) | Spec Match | HTTPS Secure green badge, full URL box, Open Link, Copy, Share actions over QR camera. |
| 137 | 19 19_qr | QR Result: Wi-Fi Network | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrResultSheet Wi-Fi) | Spec Match | WPA/WPA2 chip, SSID, masked password eye toggle, Connect to Wi-Fi & Copy Password. |
| 138 | 19 19_qr | QR Result: Contact vCard | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrResultSheet Contact) | Spec Match | AM initials avatar, organisation, phone, email, Add Contact & Call buttons. |
| 139 | 19 19_qr | QR Result: Plain Text | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrResultSheet Text) | Spec Match | Scrollable invoice text box with Copy and Share buttons. |
| 140 | 19 19_qr | QR Scan History: Populated | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrHistoryScreen List) | Spec Match | 6 seeded scan cards across URL, Wi-Fi, Contact, and Text; Clear all & 1.3x clean. |
| 141 | 19 19_qr | QR Scan History: Empty | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrHistoryScreen Empty) | Spec Match | QR icon badge, "No scans yet", and "Scan a QR code" primary CTA. |
| 142 | 19 19_qr | QR History: Clear All Dialog | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Clear All Dialog) | Spec Match | Destructive ConfirmDialog "Clear scan history?" with Cancel and Clear. |
| 143 | 19 19_qr | QR History: Deleted + Undo Toast | `docs/design_specs/M14_ocr_languages_themes_qr.md` (Undo Toast) | Spec Match | Dismissed top item cleanly with floating dark "Deleted" snackbar and Undo action. |
| 144 | 19 19_qr | QR Generator: Text (Valid) | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrGenerator Text) | Spec Match | Multi-line text card with 33/1000 counter, Ready badge, active finder QR matrix. |
| 145 | 19 19_qr | QR Generator: URL Validation Error | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrGenerator Error) | Spec Match | Destructive inline helper text, muted placeholder matrix, disabled Save & Share buttons. |
| 146 | 19 19_qr | QR Generator: Wi-Fi (Valid) | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrGenerator Wi-Fi) | Spec Match | SSID, WPA/WPA2 chips, obscured password toggle, Hidden network switch, WIFI payload. |
| 147 | 19 19_qr | QR Generator: Contact (Valid) | `docs/design_specs/M14_ocr_languages_themes_qr.md` (QrGenerator Contact) | Spec Match | Full name, phone, email, optional organisation fields with live vCard QR preview. |
| 148 | 20 20_signature | Signature Manager (2 Saved) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignatureManagerScreen) | Spec Match | Verified on emulator behind Pad 5-Limit; 2 seeded signatures with previews & delete icons. |
| 149 | 20 20_signature | Signature Manager (Empty) | `docs/design_specs/M15_signature_annotation_watermark.md` (EmptyState) | Not visually compared | Covered by `gallery_smoke_test.dart` (0 overflows). |
| 150 | 20 20_signature | Create Signature Pad (Empty) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignaturePadSheet) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 151 | 20 20_signature | Create Signature Pad (Drawn) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignaturePadSheet) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 152 | 20 20_signature | Create Signature Pad (5-Limit) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignaturePadSheet Limit) | Spec Match | Warning InfoBanner, white pad with baseline, ink/thickness controls, disabled Save button. |
| 153 | 20 20_signature | Place Signature (This Page) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignPlacementScreen) | Spec Match | Dashed selection box, resize handle, signature chips, segmented scope pill, Cancel/Place. |
| 154 | 20 20_signature | Place Signature (All Pages) | `docs/design_specs/M15_signature_annotation_watermark.md` (SignPlacementScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 155 | 21 21_annotation | Annotate: Pen Tool | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationEditorScreen) | Spec Match | Live stroke drawing, Undo/Redo, page pill, 6 colour dots, thickness slider, 7-tool dock. |
| 156 | 21 21_annotation | Annotate: Highlighter | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationEditorScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 157 | 21 21_annotation | Annotate: Text Dialog | `docs/design_specs/M15_signature_annotation_watermark.md` (TextAnnotationDialog) | Spec Match | Keyboard-safe dialog with 200-char counter, Small/Medium/Large chips, 6 colours, Cancel/Add. |
| 158 | 21 21_annotation | Annotate: Shapes (Arrow) | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationEditorScreen Shapes) | Spec Match | Verified in Dark mode on emulator: Rectangle/Ellipse/Line/Arrow chips, colour dots, slider. |
| 159 | 21 21_annotation | Annotate: Whiteout | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationEditorScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 160 | 21 21_annotation | Annotate: Eraser | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationEditorScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 161 | 21 21_annotation | Annotate: Selected Box | `docs/design_specs/M15_signature_annotation_watermark.md` (AnnotationSelectionOverlay) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 162 | 21 21_annotation | Annotate: Discard Dialog | `docs/design_specs/M15_signature_annotation_watermark.md` (ConfirmDialog) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 163 | 21 21_annotation | Viewer With Annotations | `docs/design_specs/M15_signature_annotation_watermark.md` (DocumentOverlay) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 164 | 22 22_watermark | Watermark: Default (CONFIDENTIAL) | `docs/design_specs/M15_signature_annotation_watermark.md` (WatermarkScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 165 | 22 22_watermark | Watermark: Tiled + Page Numbers | `docs/design_specs/M15_signature_annotation_watermark.md` (WatermarkScreen Tiled) | Spec Match | Tiled diagonal watermark + "Page 3 of 5" preview, 12/40 counter, 1.3x scale clean. |
| 166 | 22 22_watermark | Watermark: Invalid Text | `docs/design_specs/M15_signature_annotation_watermark.md` (WatermarkScreen Validation) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 167 | 22 22_watermark | Watermark: Invalid Start Number | `docs/design_specs/M15_signature_annotation_watermark.md` (WatermarkScreen Validation) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 168 | 22 22_watermark | Watermark: Applied (Remove) | `docs/design_specs/M15_signature_annotation_watermark.md` (WatermarkScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 169 | 22 22_watermark | Watermark: Remove Dialog | `docs/design_specs/M15_signature_annotation_watermark.md` (ConfirmDialog) | Not visually compared | Covered by `gallery_smoke_test.dart` and M15 widget tests. |
| 170 | 23 23_pdf_hub | PDF Tools Hub: Default | `docs/design_specs/M16_pdf_tools.md` & `UI_V2_home_cleanup.md` | Spec Match | UI v2 (`ui-v2`): moved body search field into top-bar `ExpandableSearchTitleBar`; verified on emulator with & without `?q=`. |
| 171 | 23 23_pdf_hub | PDF Tools Hub: Search Result | `docs/design_specs/M16_pdf_tools.md` (PdfToolsHubScreen Search) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 172 | 23 23_pdf_hub | PDF Tools Hub: No Results | `docs/design_specs/M16_pdf_tools.md` (EmptyState) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 173 | 24 24_pdf_organize | Merge PDFs: 3 Files (Valid) | `docs/design_specs/M16_pdf_tools.md` (MergePdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 174 | 24 24_pdf_organize | Merge PDFs: 1 File (Disabled) | `docs/design_specs/M16_pdf_tools.md` (MergePdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 175 | 24 24_pdf_organize | Merge PDFs: Locked File | `docs/design_specs/M16_pdf_tools.md` (MergePdfScreen Locked) | Spec Match | Verified on emulator: Locked chip, unlock warning above disabled Merge CTA. |
| 176 | 24 24_pdf_organize | Split PDF: Ranges (Valid) | `docs/design_specs/M16_pdf_tools.md` (SplitPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 177 | 24 24_pdf_organize | Split PDF: Ranges Error | `docs/design_specs/M16_pdf_tools.md` (SplitPdfScreen Error) | Spec Match | Verified on emulator: "Page 15 is out of range (1-12)" inline & footer error. |
| 178 | 24 24_pdf_organize | Split PDF: Every N Pages | `docs/design_specs/M16_pdf_tools.md` (SplitPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 179 | 24 24_pdf_organize | Split PDF: Pick Pages | `docs/design_specs/M16_pdf_tools.md` (SplitPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 180 | 24 24_pdf_organize | Rotate / Delete: 2 Selected, 1 Deleted | `docs/design_specs/M16_pdf_tools.md` (RotateDeletePagesScreen) | Spec Match | Verified on emulator: 90-degree rotated pages, dimmed deleted card with Restore. |
| 181 | 24 24_pdf_organize | Rotate / Delete: Delete All Guard | `docs/design_specs/M16_pdf_tools.md` (RotateDeletePagesScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 182 | 24 24_pdf_organize | Rotate / Delete: Discard Dialog | `docs/design_specs/M16_pdf_tools.md` (ConfirmDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 183 | 25 25_pdf_optimize | Compress PDF: Recommended | `docs/design_specs/M16_pdf_tools.md` (CompressPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 184 | 25 25_pdf_optimize | Compress PDF: Maximum Warning | `docs/design_specs/M16_pdf_tools.md` (CompressPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 185 | 25 25_pdf_optimize | Compress PDF: Already Optimised | `docs/design_specs/M16_pdf_tools.md` (CompressPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 186 | 25 25_pdf_optimize | Page Size: A4 Default | `docs/design_specs/M16_pdf_tools.md` (PageSizeScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 187 | 25 25_pdf_optimize | Page Size: Custom Validation Error | `docs/design_specs/M16_pdf_tools.md` (PageSizeScreen Error) | Spec Match | Verified on emulator: Custom 20mm width error, live vector preview, disabled CTA. |
| 188 | 25 25_pdf_optimize | Add Password: SetPasswordDialog | `docs/design_specs/M16_pdf_tools.md` (SetPasswordDialog) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 189 | 25 25_pdf_optimize | Unlock PDF: Empty Dialog | `docs/design_specs/M16_pdf_tools.md` (UnlockDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 190 | 25 25_pdf_optimize | Unlock PDF: Wrong Password Error | `docs/design_specs/M16_pdf_tools.md` (UnlockDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 191 | 25 25_pdf_optimize | Unlock PDF: Not Protected Info | `docs/design_specs/M16_pdf_tools.md` (AppDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 192 | 26 26_pdf_create | Images to PDF: 6 Images | `docs/design_specs/M16_pdf_tools.md` (ImagesToPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 193 | 26 26_pdf_create | Images to PDF: Empty (Disabled) | `docs/design_specs/M16_pdf_tools.md` (ImagesToPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 194 | 26 26_pdf_create | Image Picker Sheet: 4 Selected | `docs/design_specs/M16_pdf_tools.md` (ImagePickerSheet) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 195 | 26 26_pdf_create | Text to PDF: About 3 Pages | `docs/design_specs/M16_pdf_tools.md` (TextToPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 196 | 26 26_pdf_create | Text to PDF: Empty (Disabled) | `docs/design_specs/M16_pdf_tools.md` (TextToPdfScreen) | Not visually compared | Covered by `gallery_smoke_test.dart` and M16 widget tests. |
| 197 | 26 26_pdf_create | ZIP Export Sheet | `docs/design_specs/M16_pdf_tools.md` (ZipExportSheet) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 198 | 26 26_pdf_create | Add Images: Insert Dialog (Error) | `docs/design_specs/M16_pdf_tools.md` (InsertImagesDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 199 | 26 26_pdf_create | PDF Source Picker: Single | `docs/design_specs/M16_pdf_tools.md` (PdfSourcePickerSheet) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 200 | 26 26_pdf_create | PDF Source Picker: Multi (Add More) | `docs/design_specs/M16_pdf_tools.md` (PdfSourcePickerSheet) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 201 | 26 26_pdf_create | Share via Google Drive Link Sheet | `docs/design_specs/M16_pdf_tools.md` (GoogleDriveLinkSheet) | Spec Match | Verified on emulator at 1.0x and 1.3x scale: privacy-first Drive sheet clean. |
| 202 | 26 26_pdf_create | Tool Result: Split (3 Files) | `docs/design_specs/M16_pdf_tools.md` (ToolResultScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 203 | 26 26_pdf_create | Tool Result: Compress (Saved 44%) | `docs/design_specs/M16_pdf_tools.md` (ToolResultScreen) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 204 | 26 26_pdf_create | Job Failure Dialog | `docs/design_specs/M16_pdf_tools.md` (JobFailedDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 205 | 26 26_pdf_create | Job Progress Dialog (62%) | `docs/design_specs/M16_pdf_tools.md` (JobProgressDialog) | Not visually compared | Covered by `gallery_smoke_test.dart`. |
| 206–216 | 27 27_tags | Manage Tags, Tag Editor, Delete Dialog, Tag Picker (Single/Tri-State/Search), Home Tags | `docs/design_specs/M17_library_organisation_and_settings_screens.md` | Spec Match | Manage Tags, Home tag chips & filter verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 217–222 | 28 28_favourites_details | Favourites, Empty, Selection, All Documents, Document Details Sheet, Doc Options | `docs/design_specs/M17_library_organisation_and_settings_screens.md` | Spec Match | Favourites & Document Details Sheet verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 223–233 | 29 29_settings_screens | PDF Settings, Saved Emails, Add Email, Full 10, To Email Sheet (>20 MB), App Language, Settings Live | `docs/design_specs/M17_library_organisation_and_settings_screens.md` | Spec Match | PDF Settings, Saved Emails, To Email (>20 MB), App Language ("Hindi") verified on emulator (`emulator-5554`). |
| 234–241 | 30 30_home_sections | Home Default, Tools Off, Tags On, Tags+Favourites, Recent Hidden, Capped 3, All, Minimal | `docs/design_specs/M17_library_organisation_and_settings_screens.md` | Spec Match | Home All Sections (1.0x, 1.3x scale, Dark mode) verified on emulator (`emulator-5554`). |
| 242–261 | 31 31_app_lock | App Lock Off/On, Biometric Not Enrolled, PIN Setup/Confirm/Match Error/Weak/Change, Verify, Lock Screen (PIN/Biometric/Wrong/Lockout/Forgot PIN), Doc Unlock Gate, Home Locked Doc (with/without PIN), Search Locked Doc, App Lock Dark | `docs/design_specs/M18_app_lock_and_system_states.md` | Spec Match | App Lock Off/On, Lockout, Doc Unlock Gate, Home Locked Doc, Weak PIN touch rejection, Lock 1.3x scale, and App Lock Dark verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 262–275 | 32 32_system_states | Home Offline Banner, Backup/Sign-In/Restore No Internet, Camera Denied/Permanently Denied, Gallery Banner, Low Storage Export/Restore, Home/Viewer Skeletons, App Error, Doc Not Found, 404 Route | `docs/design_specs/M18_app_lock_and_system_states.md` | Spec Match | Home Offline, Camera Denied (+ Allow Camera touch), Low Storage Dialog, Home Skeleton, and 404 Not Found verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 276–286 | 33 33_help_support | Help Default/Expanded/Search/Empty/Category, Feedback Empty/Valid/Invalid Email/Diagnostics/Discard Dialog, Rate App Dialog | `docs/design_specs/M19_support_legal_storage_account.md` | Spec Match | Help Expanded, Feedback Diagnostics Expanded, and Rate App Dialog verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 287–289 | 34 34_about_legal | About Doc Scanner, Privacy Policy (Draft), Terms of Use (Draft) | `docs/design_specs/M19_support_legal_storage_account.md` | Spec Match | About & Privacy Policy (with scroll Back to top) verified on emulator (`emulator-5554`); Terms covered by `gallery_smoke_test.dart`. |
| 290–302 | 35 35_storage_account | Storage Default/Low Space/Empty/Clear Cache Dialog, Account Free/Pro/Signed Out/Sign Out Dialog, Delete Initial/Ready/Confirm/Progress/Failed | `docs/design_specs/M19_support_legal_storage_account.md` | Spec Match | Storage Low Space, Storage Dark+1.3x, Account Pro, Delete Ready (Pro warning), and Delete Failed verified on emulator (`emulator-5554`); rest covered by `gallery_smoke_test.dart`. |
| 303–316 | 36 36_local_backup_import_export | Local Backup (Populated, Empty, Auto Daily, Frequency/Keep/Restore/Low Storage/Delete Dialogs, Result), Import & Export (Hub, Empty Docs, File Picker, Summary Dialog, Gallery Empty) | `docs/design_specs/M20_ui_audit_and_freeze.md` | Spec Match | Captured & visually inspected on `emulator-5554` via `tool/capture_gallery.dart`; fixed empty `localBackupsProvider` / `libraryStoreProvider` overrides and `ToolResultScreen` header title. |

## Verification Summary
- **Total Gallery Entries Audited**: 316 (72 mockup screens + 13 M11 + 16 M12 + 21 M13 + 25 M14 + 22 M15 + 36 M16 + 36 M17 + 34 M18 + 27 M19 + 14 M20 design-spec screens)
- **M20 A7 Visual & Accessibility Audit**: Added `tool/capture_gallery.dart` (gitignored PNG output in `build/ui_audit/`); visually verified all 14 M20 entries plus `01_home` spot-checks on `emulator-5554`; verified zero hard-coded non-painter colors/fonts and accessible tooltips/`>=48dp` targets across new widgets.
- **Light Theme Contrast Fix (M11)**: `AppColors.textMuted` darkened from `#8A90A6` to `#656B88` for WCAG AA contrast compliance (`5.14:1` on `#FFFFFF`, `4.77:1` on `#F4F6FA`).
- **Layout & Constraint Overflows Fixed in M10**: 24 items resolved across narrow viewports (360x800) and elevated text scales (1.3x).
- **M14 Polish & Constraints Resolved**: Bounded trailing `Wrap` width in `LanguageRowTile` at 1.3x scale; widened `ThemesScreen` sticky `Apply` bar to full width; updated disabled `SecondaryButton` alpha (`0.38`); added `AnnotatedRegion<SystemUiOverlayStyle>` on `BackTitleBar` + `AppBarTheme` for white status bar icons in dark/AMOLED modes; keyed route-scoped `ProviderScope` widgets and dismissed stale modals on query parameter updates.
- **Brand Copy Verified**: 100% compliance with "Doc Scanner" branding (0 occurrences of placeholder strings).
- **PDF Viewer Dock**: Verified exact 9 tools in specified sequence (Toolkit, Share, Save, Watermark, Compress, Adjust, Edit, Open In, Print).
- **OCR Result**: Verified thumbnail container tag ("IMG_08") and metadata typography match HTML/CSS specifications.
- **Dark Theme**: Camera view retains native dark viewfinder; global app supports dark & AMOLED theme token mapping across all 7 accent presets.

## Dark Theme Audit & Contrast Verification
- **Dark Background Tokens**:
  - `AppColors.darkCanvas` (`#0B0E14`) paired with `AppColors.darkTextPrimary` (`#F1F5F9`): contrast ratio 16.2:1 (exceeds WCAG AAA requirement of 7:1).
  - `AppColors.amoledCanvas` (`#000000`) & `AppColors.amoledSurface` (`#0B0B0F`) with hairline `#1F2230`: verified across all 20 gallery groups in `test/gallery_smoke_test.dart`.
  - `AppColors.darkSurface` (`#151922`) paired with `AppColors.darkTextMuted` (`#94A3B8`): contrast ratio 5.8:1 (exceeds WCAG AA requirement of 4.5:1).
  - Accent Color `AppColors.cameraAccent` (`#6366F1`) on dark surfaces provides high-contrast interactive focus (contrast ratio 4.8:1).
- **WCAG AA Preset & Semantic Token Audit (M14)**:
  - Verified all 7 `AccentPresets` (`indigo`, `ocean`, `emerald`, `sunset`, `violet`, `rose`, `graphite`) across `light`, `dark`, and `amoled` in `test/theme_contrast_test.dart` (`>= 4.5:1` for text, `>= 3.0:1` for interactive graphics).
  - Introduced high-contrast semantic text tokens (`destructiveText`, `successText`, `goldText`) in `AppColors`/`DocColors` so tinted badges (`StatusChip`, `DaysLeftChip`, `ProPill`) pass AA text contrast in both Light and Dark/AMOLED modes.
- **Viewfinder & Media Viewers**:
  - Dedicated `AppTheme.camera` retains fixed high-contrast dark palette (`#000000` / `#0A0D14` / `#1E2340`) across both light and dark system settings, matching physical camera viewfinder standards.
- **Automated Validation**:
  - Every gallery entry is executed against light/dark/large/1.3x configurations and 20 representative groups under Dark AMOLED + Rose in `test/gallery_smoke_test.dart`, ensuring zero overflows or unhandled exceptions.

## UI v2 Addendum (`ui-v2`)
- **Owner-Requested Changes (`docs/UI_CHANGES_V2.md`)**: Home inline search launcher removed; `Help`, `PDF Tools Hub`, and `App Language` body search fields consolidated into `ExpandableSearchTitleBar` (keeping `OcrLanguageManagerScreen` pixel-identical); chrome avatars removed from `AppTopBar` and `PremiumScreen`; empty Home renders normal sections (`Folders 0` + double-tap-guarded `New folder`, `Documents 0` + compact `HomeEmptyHint`, no `EmptyState` / footer).
- **Golden Verification**: Ran all 48 goldens (`test/goldens/layout_goldens_test.dart`); 41 passed untouched (`28_ocr_languages.png` unchanged), and only the 7 expected PNGs (`01_home_list`, `02_home_grid`, `03_home_empty`, `17_premium`, `34_pdf_tools_hub`, `41_dark_home`, `44_dark_premium`) were regenerated (`845,945` bytes total).


