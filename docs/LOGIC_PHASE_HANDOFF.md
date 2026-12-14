# Logic Phase Handoff Checklist

Every mocked interface, in-memory store, seeded fixture, and placeholder from Phase 1 (M0–M20 Part A) is listed below for Phase 2 native/backend implementation.

## 1. Security & App Lock
- [ ] **`PinVault` -> Salted Slow Hash**: Replace `InMemoryPinVault` (`lib/features/app_lock/application/app_lock_providers.dart`) with Argon2id/PBKDF2 salted hash stored in `flutter_secure_storage`. Never store or log raw PINs.
- [ ] **`BiometricAuthenticator`**: Replace `MockBiometricAuthenticator` (`lib/features/app_lock/application/app_lock_providers.dart`) with `local_auth` fingerprint/face prompt and hardware availability check.
- [ ] **Persistent Lockout & Monotonic Clock**: Persist `failedAttempts` and `lockedUntil` to disk and measure elapsed lockout using a monotonic clock (`SystemClock.elapsedRealtime()`) (`lib/features/app_lock/domain/lockout_policy.dart`, `docs/design_specs/M18_app_lock_and_system_states.md`).
- [ ] **Android Recent Apps `FLAG_SECURE`**: Toggle `WindowManager.LayoutParams.FLAG_SECURE` natively when `hideRecentPreview` is enabled (`lib/features/app_lock/presentation/widgets/privacy_cover.dart`).
- [ ] **`ForgotPinSheet` Fresh Re-Authentication**: Replace cached `drawerUserProvider` check with fresh OAuth re-authentication (`reauthenticateWithCredential`) before clearing PIN (`lib/features/app_lock/presentation/widgets/forgot_pin_sheet.dart`).
- [ ] **`MockPdfPasswordChecker` & `"demo1234"`**: Remove `MockPdfPasswordChecker` and `"demo1234"` test password (`lib/features/pdf_tools/domain/pdf_password_checker.dart`); integrate real PDF encryption/decryption check.
- [ ] **Seeded PIN & Seeded Locked Document**: Remove gallery PIN overrides (`lib/app/app_router.dart`) and default `isLocked: true` seed on `Rent_Agreement_2026` (`lib/features/home/data/mock_home_repository.dart`).

## 2. Storage, Database & Repositories
- [ ] **`resolveDocument` & `kGalleryFixtureDocIds`**: Remove `kGalleryFixtureDocIds` fallback (`lib/features/system_states/domain/document_resolver.dart`) once real local DB queries back viewers.
- [ ] **Local Database & File Repositories**: Replace all `mock_*.dart` repositories with SQLite/Drift + local file storage:
  - `lib/features/home/data/mock_home_repository.dart`
  - `lib/features/trash/data/mock_trash_repository.dart`
  - `lib/features/tags/data/mock_tags_repository.dart`
  - `lib/features/qr/data/mock_qr_history.dart`
  - `lib/features/backup/data/mock_backup_snapshots.dart`
  - `lib/features/pdf_tools/data/mock_pdf_sources.dart`
  - `lib/features/signature/data/mock_signatures.dart`
  - `lib/features/annotation/data/mock_annotations.dart`
  - `lib/features/settings/data/mock_saved_emails.dart`
  - `lib/features/local_backup/data/mock_local_backups.dart`
  - `lib/features/import_export/data/mock_import_candidates.dart`
- [ ] **Local Backup Archive Format & Background Scheduler**: Finalize archive format (replacing `.dsbak` placeholder in `local_backup_rules.dart`) and wire `localBackupsProvider` / `localBackupSettingsProvider` to local filesystem & WorkManager background runs.
- [ ] **Native Import Pickers**: Replace `ImportPickerSheet` / `MockImportRepository` & `ImagePickerSheet` mock items with native `file_picker` / `image_picker` (`lib/features/import_export/`).
- [ ] **`StubKind` Audit Cleanup**: Wire or remove remaining `showStubNotice` call sites in `lib/core/stubs/stub_action.dart` as each native capability lands.
- [ ] **Device Storage & Cache Clearing**: Replace `storageUsageProvider`, `storageControllerProvider`, and `storageFreeMbProvider` (`lib/features/storage/application/storage_providers.dart`, `lib/features/system_states/application/system_state_providers.dart`) with real directory size calculation, OS free-space queries, and real temp cache deletion.

## 3. Scan, Camera & Image Processing
- [ ] **Live Camera & Capture**: Replace `MockCameraBackground` and simulated capture (`lib/features/camera/`) with `camera` plugin, hardware flash/grid/lens controls, and multi-mode capture (Document, ID Card, Book, Photo, Signature).
- [ ] **Edge Detection & Filters**: Replace mock corner adjustment and filter previews (`lib/features/scan_review/`) with real quadrilateral edge detection, perspective warp, and image filter pipeline.
- [ ] **Live QR Scanning & Encoding**: Connect `QrScanner` mode to live barcode stream (`lib/features/camera/`), wire OS Wi-Fi/Contact/Dialer/URL intents (`lib/features/qr/`), and encode real QR matrices/PNGs.

## 4. OCR & Language Packs
- [ ] **On-Device OCR Engine**: Replace `mock_ocr_result.dart` (`lib/features/ocr/`) with `google_mlkit_text_recognition`.
- [ ] **Language Pack Downloader**: Replace `MockLanguageCatalog` timer downloads (`lib/features/ocr_languages/application/ocr_language_providers.dart`) with real ML Kit model downloads and deletions.

## 5. Export & PDF Tools
- [ ] **Simulated Job Controllers**: Replace `ExportController` (`lib/features/export/application/export_controller.dart`) and `ToolJobController` (`lib/features/pdf_tools/application/tool_job_controller.dart`) with real PDF/image/Word/TXT/ZIP processing, watermark/signature/annotation flattening, and `share_plus` / `printing`.

## 6. Backup, Account & Support
- [ ] **Google Sign-In & Supabase**: Replace `SignInNotifier` (`lib/features/auth/application/sign_in_provider.dart`) and `drawerUserProvider` (`lib/features/drawer/application/drawer_providers.dart`) with real Google Sign-In OAuth2 + Supabase auth.
- [ ] **Google Drive Backup & Restore**: Replace `BackupController` & `RestoreController` (`lib/features/backup/application/`) with Google Drive REST API (`drive.appdata` folder).
- [ ] **Account Deletion Flow**: Replace `MockAccountRepository` (`lib/features/account/domain/account_rules.dart`) and `DeleteAccountController` (`lib/features/account/application/account_providers.dart`) with fresh OAuth re-authentication, server-side Supabase user/subscription deletion, optional Drive `appdata` purge, and publish external web deletion URL for Play Data safety.
- [ ] **`FeedbackSender` & `DeviceInfoSource`**: Replace `MockFeedbackSender` and `MockDeviceInfoSource` (`lib/features/support/application/support_providers.dart`) with `url_launcher` (`mailto:`) and `device_info_plus`.

## 7. Billing
- [ ] **Google Play Billing**: Replace `IsPremiumNotifier` / `isPremiumProvider` (`lib/features/export/application/export_options_provider.dart`) and `PremiumScreen` purchase/restore actions (`lib/features/premium/`) with `in_app_purchase` entitlement verification.

## 8. Settings & State Persistence
- [ ] **Persist In-Memory Providers**: Back `settingsProvider`, `themeModeProvider`, `accentPresetProvider`, `amoledProvider`, `pdfDefaultsProvider`, `appLanguageProvider`, `tagsStoreProvider`, `savedEmailsProvider`, `savedSignaturesProvider`, `pageAnnotationsProvider`, `watermarkProvider`, `pageNumbersProvider`, `qrHistoryProvider`, and `firstRunProvider` with `SharedPreferences` / Drift.

## 9. Search Index
- [ ] **Full-Text Search**: Replace `search_index.dart` (`lib/features/search/`) with SQLite FTS5 / inverted index while keeping locked-document OCR suppression intact.

## 10. System Services & AppConfig
- [ ] **System Plugins**: Replace mock `connectionStatusProvider` (`connectivity_plus`), `PermissionsNotifier` (`permission_handler`), and `AppConfig.versionName`/`buildNumber` (`package_info_plus`).
- [ ] **AppConfig & Legal Placeholders**: Resolve every placeholder in `lib/core/constants/app_config.dart`, `lib/features/legal/`, and `docs/RELEASE_BLOCKERS.md`, and run `flutter test --dart-define=RELEASE_CHECK=true test/release_blockers_test.dart`.
