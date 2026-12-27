# Logic Phase Handoff Checklist

Every mocked interface, in-memory store, seeded fixture, and placeholder from Phase 1 (M0–M20 Part A) is listed below for Phase 2 native/backend implementation.

## 1. Security & App Lock
- [ ] **`PinVault` -> Salted Slow Hash**: Replace `InMemoryPinVault` (`lib/features/app_lock/application/app_lock_providers.dart`) with Argon2id/PBKDF2 salted hash stored in `flutter_secure_storage`. Never store or log raw PINs.
- [ ] **`BiometricAuthenticator`**: Replace `MockBiometricAuthenticator` (`lib/features/app_lock/application/app_lock_providers.dart`) with `local_auth` fingerprint/face prompt and hardware availability check.
- [ ] **Persistent Lockout & Monotonic Clock**: Persist `failedAttempts` and `lockedUntil` to disk and measure elapsed lockout using a monotonic clock (`SystemClock.elapsedRealtime()`) (`lib/features/app_lock/domain/lockout_policy.dart`, `docs/design_specs/M18_app_lock_and_system_states.md`).
- [ ] **Android Recent Apps `FLAG_SECURE`**: Toggle `WindowManager.LayoutParams.FLAG_SECURE` natively when `hideRecentPreview` is enabled (`lib/features/app_lock/presentation/widgets/privacy_cover.dart`).
- [ ] **`ForgotPinSheet` Fresh Re-Authentication**: Replace cached `drawerUserProvider` check with fresh OAuth re-authentication (`reauthenticateWithCredential`) before clearing PIN (`lib/features/app_lock/presentation/widgets/forgot_pin_sheet.dart`).
- [ ] **`MockPdfPasswordChecker` & `"demo1234"`**: Remove `MockPdfPasswordChecker` and `"demo1234"` test password (`lib/features/pdf_tools/domain/pdf_password_checker.dart`); integrate real PDF encryption/decryption check.
- [ ] **Seeded PIN & Seeded Locked Document**: Remove dev gallery PIN overrides (`lib/dev/fixtures/demo_lock_fixtures.dart`, `lib/app/app_router.dart`) and demo `isLocked: true` seed on `Rent_Agreement_2026` (`lib/dev/fixtures/demo_home_fixtures.dart`) when wiring the real encrypted vault.

## 2. Storage, Database & Repositories (`InMemory*` Production Defaults + Class A Dev Fixtures)
- [x] **Local Database Foundation (`F-001`, `F-086`–`F-089`)**: Drift engine (`drift 2.36.0` / `sqlite3 3.5.2`), schema v1 (`folders`, `documents`, `pages`, `tags`, `document_tags`), 8 indexes, pragmas, read-only `PRAGMA user_version` downgrade guard, `IdGenerator`, recursive `DriftRemoteException`/`SqliteException` failure mapping, `DatabaseRecovery.quarantine` (no UI yet), 5 transactional DAOs, `/dev/database`, and `DB_SELFTEST`. **No repositories or screens are wired yet.**
- [x] **Private File Vault & Path Guards (`F-002`, `F-091`, `F-092`)**: `lib/core/storage/` (`Vault`, `VaultLayout`, `PathValidator`, `AppDirectories`, atomic staging writes/copies/deletes, 50 MB reserve pre-check, startup 10s stale temp cleanup, orphan detection & safeguarded sweeper, DAO path validation, `planDuplicate`/`commitDuplicate`, `/dev/storage`, `STORAGE_SELFTEST`). Periodic sweeper scheduling (`F-095`), dangling-ref UI (`F-096`), layout migrations (`F-097`), and encryption (`F-098`) remain for later prompts.
- [x] **Android Cloud Backup & Device Transfer Disabled (`F-094`)**: `android/app/src/main/AndroidManifest.xml` (`android:allowBackup="false"`, `android:dataExtractionRules="@xml/data_extraction_rules"`) and `res/xml/data_extraction_rules.xml` exclude SQLite DBs and private vault files from cloud backup and device transfer; phone migration uses Google Drive backup.
- [x] **Library Repository, Async Queue, Persistent Tags & Real Trash Purge (`F-008`, `F-010`, `F-011`, `F-012`, `F-013`, `F-016`, partial `F-009`/`F-015`/`F-057`)**: `DatabaseLibraryRepository`, `DatabaseLibraryOps`, `DatabaseTagsRepository`, and `DatabaseTrashRepository` share the serialized `SerialWriteQueue` (`60 s` per-task timeout), back Home/Folders/Favourites/Tags/Trash cleanly (live `tags` + `document_tags` join, duplicate/merge tag union propagation, all-or-nothing `HardDeleteRefused`, DB-first/Vault-second `Delete forever` & `Empty trash`, `TrashPurgeScheduler` 30-day auto-purge with clock-skew guard & lifecycle/open/startup triggers), feed active & trashed byte totals to `storageUsageProvider`, and keep `DatabaseOpener.closeActiveProduction()` Demo toggles safe. (`Lock/Unlock` stay stubbed `F-046`).
- [x] **Settings & First-Run Persistence (`F-006`, `F-058`, `F-060`, `F-061`, `F-075`)**: schema v2 `app_settings`, `SettingsDao`, `SettingsStore`, `SettingsCoordinator`, 43 settings + 3 first-run flags, one read-only query before the first frame, atomic Reset, `/dev/database` settings panel and `SETTINGS_SELFTEST`. See [ARCHITECTURE.md](ARCHITECTURE.md) section 9.
- [ ] **Saved settings with no effect yet**: date format (`F-059`), PDF tools (`F-062`), name format (`F-063`), scan quality and filter (`F-064`), gallery save (`F-065`), system camera (`F-067`), camera as Home (`F-068`), shutter sound (`F-069`), volume keys (`F-070`), language (`F-071`), analytics (`F-072`), system gallery (`F-073`), folder path (`F-074`) and backup schedules (`F-050`, `F-051`) are stored and restored; their features must read them.
- [ ] **Saved emails stay in memory (`F-053`)**: they are user data, not a setting, so Reset keeps them, but they are still lost on restart.
- [ ] **Database Recovery UX Decision**: Decide the user-facing flow when `DatabaseOpener` reports corruption (offer restore from backup vs start fresh after `DatabaseRecovery.quarantine` with explicit user confirmation — never auto-wipe silently).
- [ ] **Plaintext Database Guardrail (`F-046` / `F-090`)**: Because the schema is plaintext SQLite, never store OCR text or decrypted locked-document content in this DB until encryption is decided and implemented.
- [ ] **`resolveDocument` & `documentFixtureIdsProvider`**: Replace empty-default `documentFixtureIdsProvider` fallback (`lib/features/system_states/domain/document_resolver.dart`, overridden only in `lib/dev/fixtures/demo_overrides.dart`) once real local DB queries back viewers.
- [ ] **Local Database & File Repositories**: Replace remaining `InMemory*` / `Empty*` production implementations with SQLite/Drift + local file storage (`home_providers`, `tags_providers`, and `trash_providers` are DB+Vault wired cleanly; sample fixtures stay isolated under `lib/dev/fixtures/`):
  - `lib/features/qr/application/qr_history_provider.dart` (`EmptyQrHistoryRepository`)
  - `lib/features/backup/application/backup_providers.dart` (`InMemoryBackupRepository`)
  - `lib/features/pdf_tools/domain/pdf_tools_repository.dart` (`InMemoryPdfToolsRepository`)
  - `lib/features/signature/application/signatures_provider.dart` (`EmptySignatureRepository`)
  - `lib/features/annotation/application/annotation_providers.dart` (`PageAnnotationsNotifier` starts empty)
  - `lib/features/settings/application/settings_sub_providers.dart` (`InMemorySavedEmailsRepository`)
  - `lib/features/local_backup/application/local_backup_providers.dart` (`EmptyLocalBackupRepository`)
  - `lib/features/import_export/application/import_export_providers.dart` (`EmptyImportRepository`)
  - `lib/features/ocr/application/ocr_providers.dart` (`OcrResult.empty()` baseline)
  - `lib/features/pdf_tools/application/pdf_viewer_providers.dart` (`pdfViewerDocumentProvider` null -> empty viewer prompt)
  - `lib/features/search/application/search_provider.dart` (`SearchNotifier` empty recents + live library index)
- [ ] **Local Backup Archive Format & Background Scheduler**: Finalize archive format (replacing `.dsbak` placeholder in `local_backup_rules.dart`) and wire `localBackupsProvider` / `localBackupSettingsProvider` to local filesystem & WorkManager background runs.
- [ ] **Native Import Pickers**: Replace `ImportPickerSheet` / `MockImportRepository` & `ImagePickerSheet` mock items with native `file_picker` / `image_picker` (`lib/features/import_export/`).
- [ ] **`StubKind` Audit Cleanup**: Wire or remove remaining `showStubNotice` call sites in `lib/core/stubs/stub_action.dart` as each native capability lands.
- [ ] **Device Storage & Cache Clearing (`F-057` partial / `F-093` DONE)**: Free space (`MethodChannelFreeSpaceSource` Kotlin `StatFs` + `effectiveFreeMbProvider`), OS cache & vault byte totals (`VaultStats` `Isolate.run`), active & trashed DB document/vault totals (`DatabaseLibraryRepository` + `DatabaseTrashRepository`), and `StorageScreen` clear-cache deletion (`VaultMaintenance.clearCache`) are wired. OCR pack and `.dsbak` local-backup totals still read in-memory state until those repositories land.

## 3. Scan, Camera, Class B Simulations & Class C Visual Placeholders
- [ ] **Live Camera & Placeholder Capture (`INV-C01`, `INV-C03`)**: Replace `MockCameraBackground` (`lib/core/widgets/mock/mock_camera_background.dart`) and `ScanSessionNotifier.capturePlaceholderPage()` (`lib/features/scan_review/application/scan_session_provider.dart`) with `camera` plugin capture, hardware flash/grid/lens controls, and multi-mode capture.
- [ ] **Mock Document Page Previews (`INV-C02`)**: Replace `MockDocumentPage` vector artwork (`lib/core/widgets/mock/mock_document_page.dart`) with real rendered page bitmaps / PDF thumbnails once scan/import files exist on disk.
- [ ] **Edge Detection & Filters**: Replace mock corner adjustment and filter previews (`lib/features/scan_review/`) with real quadrilateral edge detection, perspective warp, and image filter pipeline.
- [ ] **Live QR Scanning & Encoding (`INV-B01`..`B16`)**: Connect `QrScanner` mode to live barcode stream (`lib/features/camera/`), replace QR empty-mode `StubKind.nativeFeature` notice, wire OS Wi-Fi/Contact/Dialer/URL intents (`lib/features/qr/`), and encode real QR matrices/PNGs (replacing `QrPlaceholderPainter`).
- [ ] **Timed Simulations to Wire (`Class B` — `INV-B01`..`INV-B16`)**: Replace all simulated timers/controllers in `ExportController`, `ToolJobController`, `BackupController`, `RestoreController`, `LocalBackupListNotifier`, `ImportController`, `OcrLanguagesNotifier` (keep Class D catalog `mock_language_catalog.dart` reset to English-only until ML Kit downloads run), `SignInNotifier`, `MockBiometricAuthenticator`, and `SplashScreen` timing hooks (`docs/DUMMY_DATA_INVENTORY.md` + `docs/LOGIC_STATUS.md`).

## 4. OCR & Language Packs
- [ ] **On-Device OCR Engine**: Replace `mock_ocr_result.dart` (`lib/features/ocr/`) with `google_mlkit_text_recognition`.
- [ ] **Language Pack Downloader**: Replace `MockLanguageCatalog` timer downloads (`lib/features/ocr_languages/application/ocr_language_providers.dart`) with real ML Kit model downloads and deletions.

## 5. Export & PDF Tools
- [ ] **Simulated Job Controllers**: Replace `ExportController` (`lib/features/export/application/export_controller.dart`) and `ToolJobController` (`lib/features/pdf_tools/application/tool_job_controller.dart`) with real PDF/image/Word/TXT/ZIP processing, watermark/signature/annotation flattening, and `share_plus` / `printing`.

## 6. Backup, Account & Support
- [ ] **Google Sign-In & Supabase**: Replace `SignInNotifier` (`lib/features/auth/application/sign_in_provider.dart`) and `drawerUserProvider` (`lib/features/drawer/application/drawer_providers.dart`) with real Google Sign-In OAuth2 + Supabase auth.
- [ ] **Google Drive Backup & Restore**: Replace `BackupController` & `RestoreController` (`lib/features/backup/application/`) with Google Drive REST API (`drive.appdata` folder).
- [x] **Account deletion**: removed by the owner (2026-12-27). There is no server; the user signs out or switches the account.
- [ ] **`FeedbackSender` & `DeviceInfoSource`**: Replace `MockFeedbackSender` and `MockDeviceInfoSource` (`lib/features/support/application/support_providers.dart`) with `url_launcher` (`mailto:`) and `device_info_plus`.

## 7. Billing
- [ ] **Google Play Billing**: Replace `IsPremiumNotifier` / `isPremiumProvider` (`lib/features/export/application/export_options_provider.dart`) and `PremiumScreen` purchase/restore actions (`lib/features/premium/`) with `in_app_purchase` entitlement verification.

## 8. Settings & State Persistence
- [x] **Settings and first run (`F-006`, `F-058`-`F-061`, `F-074`, `F-075`)**: saved in Drift `app_settings` and applied. See [L_W1_06_settings.md](design_specs/L_W1_06_settings.md) and [L_W1_09_home_settings_effects.md](design_specs/L_W1_09_home_settings_effects.md), whose table names the later step for every setting that has no effect yet.
- [ ] **Still in memory**: `savedEmailsProvider`, `savedSignaturesProvider` (`F-039`), `pageAnnotationsProvider`, `watermarkProvider`, `pageNumbersProvider` and `qrHistoryProvider` wait for their own steps.

## 9. Search Index
- [ ] **Full-Text Search**: Replace `search_index.dart` (`lib/features/search/`) with SQLite FTS5 / inverted index while keeping locked-document OCR suppression intact.

## 10. System Services & AppConfig
- [x] **Platform Package Version (`F-003` / `F-081`–`F-085`)**: Wired live version/build via `package_info_plus` (`lib/core/config/app_version_info.dart`), `bootstrap()` (`lib/app/bootstrap.dart`), `productionOverrides` (`lib/app/providers/production_overrides.dart`), redacted `AppLogger`, sealed `AppFailure` + `AppErrorView.fromFailure`, offline bundled Inter `.ttf` assets, and architecture guards (`test/architecture_test.dart`).
- [x] **System Plugins (`F-004` / `F-005`)**: `connectivity_plus` and `permission_handler` are wired behind `ConnectivityService` and `PermissionService` (`lib/features/system_states/`). See [L_W1_07_permissions_connectivity.md](design_specs/L_W1_07_permissions_connectivity.md).
- [x] **Links into the app (`F-007`, without app lock)**: `ExternalLinkController` (`lib/app/links/`) checks, holds and opens `docscanner://` links once. See [L_W1_08_deep_links.md](design_specs/L_W1_08_deep_links.md).
- [ ] **App-lock hook for links (`F-043` / `F-046`)**: `lockedLinkCheckProvider` (`lib/app/links/linked_item_lookup.dart`) refuses every locked document. Replace it with the PIN check; it must return true only after the correct PIN.
- [ ] **AppConfig & Legal Placeholders**: Resolve every placeholder in `lib/core/constants/app_config.dart`, `lib/features/legal/`, and `docs/RELEASE_BLOCKERS.md`, and run `flutter test --dart-define=RELEASE_CHECK=true test/release_blockers_test.dart`.

---

## Wave 1 closed: what Wave 2A (scan engine on image files) can rely on
- **Storing a scan:** write page files through `Vault` first, then commit the rows with `DocumentsDao`/`PagesDao`. `DatabaseLibraryOps` duplicate and merge show the order and the rollback.
- **Paths and ids:** `VaultLayout` builds every path (`docs/<docId>/<pageId>_orig|_proc.jpg|png|webp`, `thumbs/<docId>/<pageId>.jpg`); `IdGenerator` makes the ids. Page rows already hold width, height, size, rotation, filter key, processed path and thumb path.
- **Free space:** writes keep a 50 MB reserve and raise a storage failure instead of a partial file.
- **After a save:** Home, folders, search, details and storage update from database streams. No screen needs to be told.
- **Sizes:** keep `documents.size_bytes` equal to the sum of its pages' `size_bytes`; storage and details depend on it.
- **Settings ready to read:** scan quality, default filter, name format, auto-crop, rotation, grid, flash, capture sound and system camera are saved but not applied.
- **Heavy work:** use an isolate, as `probePageFiles` does. Long jobs use `JobProgressDialog` and `CancellationToken`.
- **Not there yet:** real thumbnails and page pictures (`F-021`; every page is still a drawing), a scheduled clean-up of leftover files (`F-095`), vault layout upgrades (`F-097`), and app lock for links and locked documents (`F-007`, `F-043`, `F-046`).

## Wave 2A: what the camera and saving steps can rely on
- **From photo to page:** `ScanSessionNotifier.addPhoto(id, path)`, then `AdjustScreen`. It stores corners and angle in the session and never writes to the photo.
- **Saving:** `PageRenderer.run(pages, size, onPage, onProgress)` hands over one full-size page at a time. Store it at once and drop it. A page that fails is named; the others go on. `cancel()` keeps what was handed over.
- **Database:** pass `ScanPage.edits`, `filter.key` and `rotationQuarterTurns` to `NewPageInput` / `LibraryPageInput`; change them later with `PagesDao.setEdits`. Duplicate and merge copy them.
- **Decided on the way:** the Adjust screen shows the photo without the filter and the real result in the filter strip and on Review. The Crop button on Review opens Adjust for real photos. Filter strength is stored but has no control, because the app's screens have none.

## Wave 2B, camera (batch 3)
- **Spec:** `design_specs/L_W2B_camera_and_drafts.md`. Take a photo with `LiveCameraNotifier.takePhoto()`; it is on disk before it is in the session.
- **After saving:** call `ScanSessionNotifier.discard()` only when files and rows are complete. Until then the draft is the only copy.
- **Paper tint:** Vivid now keeps the tint of pale paper; Enhance still whitens it. Original changes nothing.
- **Trim:** the cut lies 0.3 percent (two photo pixels at least) inside the corners, so no table shows at the border.
- **Small additions to the screens:** an "Add page" button on Review and a page counter on the camera, both only for real photos. The design had no way to add a page after Review.

## Wave 2B, saving, import, export and modes (batch 4)
- **PDF renderer:** `pdfrx` with PDFium, because the viewer, merge, split and passwords of batch 7 need it too.
- **Own Kotlin instead of five packages** for pickers, sharing, printing and saving: fewer dependencies, no new permission.
- **Imports are pictures:** a PDF becomes one page picture per page. Keeping the original PDF and its text belongs to batch 7.
- **Left out on purpose:** curved book pages (says "coming later"), a question for duplicates (not in the design), ZIP of all documents, Google Drive.
- **Full disk, tried for real (2026-12-27):** the emulator's disk was filled to the last block. Saving gave "Not enough storage", nothing was half saved, and both pages were still there after the app was stopped, Android had restarted and space was free again.
- **Open for the owner:** the switch "Enable System Gallery" has no effect, because Android's photo picker is always used.

## The owner's 12 changes (2026-12-27)
- **Folders in folders (schema 4):** `folders.parent_id` and `folders.deleted_with_folder_id`. A name must be free only among the folders beside it. A folder counts the documents and folders directly in it. A folder cannot go into itself or below itself.
- **Trash:** a folder takes everything inside along and brings back exactly that. A document deleted on its own before stays in the Trash on its own, also when its folder is deleted forever.
- **Personal and its sample page:** added once by `addSampleLibraryOnce`, first in the write queue, one transaction with its marker. Deleting is final; Reset Settings keeps the marker. Libraries from before schema 4 get the marker from the migration and no folder.
- **Guide (card and popup):** rules in `lib/features/guide`. The card shows one feature not used yet and ends with the user's familiarity. The popup comes from the fourth opening on, at least three days apart, by chance, never over other work.
- **After a save or a discard,** `openOnFolderPath` puts Home and the folders beneath, so Back walks up.
- **Own colours** are stored as `own_rrggbb`. `FolderStyleTokens.readablePair` darkens or lightens them until the icon has contrast 4.5.

## Owner decisions
- **Look for new installs (2026-12-26):** follow the phone's light or dark setting.
- **Android backup & device transfer (`allowBackup=false` + `dataExtractionRules`):** Implemented (`android/app/src/main/AndroidManifest.xml` & `res/xml/data_extraction_rules.xml`). App data, vault files, and SQLite databases are excluded from both Android cloud backup and direct device-to-device transfer (`targetSdk 36`). Moving to a new phone requires restoring from **Google Drive** backup.
- **Database recovery screen:** Deferred to the repositories prompts; UX plan is `"Restore from backup"` or `"Start fresh"`, keeping a copy of the damaged file via `DatabaseRecovery.quarantine` and requiring explicit confirmation.
- **Vault maintenance & dangling files (`F-095`–`F-097`):** Startup cleans stale `tmp/*.part` (>24h) 10s after the first frame; periodic orphan sweeping (`sweepOrphans`) is currently manual/dev-only until `LibraryStore` writes real files (`F-095`). Thumbnails under `vault/thumbs/` are regenerable from originals; `vault/exports/` and `vault/backups/` are created lazily on demand; missing vault file placeholders/recovery UI (`F-096`) and layout migrations (`F-097`) follow in repository prompts.
- **Encryption of locked documents (`F-046` / `F-090` / `F-098`):** Deferred to the security wave; all file vault I/O passes solely through `Vault` so at-rest encryption is a single localized change inside `Vault`.
- **Clean-build `sqlite3` cache dependency:** `sqlite3 3.5.2` downloads prebuilt native binaries from GitHub on a fresh machine without a warm `.dart_tool/hooks_runner/shared/sqlite3/build/` cache (`test` & APK builds fail offline without it).
- **Personal data in git history & remote workflow:** The GitHub repository is PUBLIC. Its history contains the original mockup identity (names, email, sample document names) on every remote-tracking ref. A history clean-up prompt is planned before any release. The owner's network sometimes cannot reach GitHub; pushes are deferred; local commits and tags are authoritative.
- **Branching & tagging policy:** Work directly on `main` and create an annotated tag after each reviewed prompt. A feature branch is created only when a prompt explicitly marks work as risky (e.g., scan engine, backup sync, billing).
- **Post-`ui-complete` UI v2 (`ui-v2`, [UI_CHANGES_V2.md](file:///e:/Craftline%20Interactive/doc-scanner/docs/UI_CHANGES_V2.md)):** After `logic-w1-04` landed, Home's launcher search field and top-bar/paywall chrome avatars were removed, page-level filters (`Help`, `PDF Tools Hub`, `App Language`) moved into `ExpandableSearchTitleBar`, and empty Home always renders normal sections (`Folders 0` + `New folder`, compact `HomeEmptyHint`). Existing `ui-complete` and `logic-w1-04` tags stay intact.

## Owner assumptions (unconfirmed)
- Version 1 targets Android only.
- The must-have OCR languages are English, Hindi, and Gujarati.
