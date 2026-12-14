# M20 Design Spec: Final UI Audit, Dead-End Completion & UI Freeze

## 1. Goals & Reporting Labels
Milestone M20 audits the complete Phase 1 Doc Scanner UI, replaces raw placeholder snackbars with `StubKind`, completes the final dead ends (`LocalBackupScreen`, `DocumentImportExportScreen`), connects every screen via static + runtime navigation audits, verifies back-navigation chains and `PopScope` guards, gates debug-only query parameters in release builds, runs a full visual/accessibility/golden audit, and freezes the UI baseline (`ui-complete`) prior to dummy-data removal (Part B).

Every verification check in Part A/B reports one strict label:
- **`PASS-TOUCH`**: Verified by hand on `emulator-5554` with `adb` taps, swipes, or key events.
- **`PASS-TEST`**: Verified only by automated unit/widget/smoke tests.
- **`FAIL`**: Observed defect or failing check.
- **`NOT CHECKED`**: Not manually exercised or tested.

## 2. Baseline Metrics (Captured at M20 Start)
| Metric | Baseline Value |
|---|---|
| Route constants (`lib/app/routes.dart`) | 66 |
| Gallery entries (`lib/dev/ui_gallery/gallery_entries.dart`) | 302 (338 smoke test cases w/ Dark AMOLED Rose) |
| Total tests (`flutter test`) | 525 passed, 4 skipped (`release_blockers_test.dart`) |
| `pubspec.yaml` packages | 7 runtime (`cupertino_icons`, `flutter_riverpod`, `go_router`, `material_symbols_icons`, `google_fonts`, `flutter_animate`, `shimmer`), 1 dev (`flutter_lints`) |
| Lines of Dart (`lib/`) | 69,059 |
| Lines of Dart (`test/`) | 6,421 |
| Full `flutter test` time | 63.56s |
| `test/gallery_smoke_test.dart` time | 53.55s |

## 3. Acceptance Criteria (Part A Steps)
- **A2 Stub Helper (`lib/core/stubs/stub_action.dart`):** Centralizes `StubKind` + `showStubNotice` preserving `"<label> is coming later"` / `"<label> is not available in the UI preview"`. Guarded by `test/stub_helper_test.dart` (0 raw literals outside `lib/core/stubs` & `lib/dev`).
- **A3 Dead Ends (`LocalBackupScreen`, `DocumentImportExportScreen`, Add Document):** Pure domain rules (`local_backup_rules.dart`, `import_rules.dart`), `LocalBackupRepository`, simulated `JobProgressDialog` + `ToolResultView`, 14 gallery entries under `36_local_backup_import_export`, and full unit + widget coverage.
- **A4 Navigation Audit:** `lib/app/route_registry.dart` + `tool/audit_navigation.dart` + `test/navigation_audit_test.dart` + `docs/NAVIGATION_MAP.md`. Zero unallowed zero-reference routes; first-run ends cleanly at `/home`.
- **A5 Back Navigation:** `docs/BACK_NAVIGATION.md` + `test/back_navigation_test.dart` (>= 40 router chains + PopScope guards + deep-link back-to-Home) + >= 30 emulator `KEYCODE_BACK` chains & 10 deep links.
- **A6 Debug State Gating:** `lib/dev/debug_state_params.dart` (`debugStatesEnabledProvider`) disables all `STATE` query params outside debug/profile; verified by tests.
- **A7 Visual & A11y Audit:** `tool/capture_gallery.dart` captures all gallery entries; visual comparison & accessibility pass logged in `docs/UI_AUDIT.md`. Full test suite remains < 6 minutes.
- **A8 Layout Goldens:** `test/goldens/` covers ~40 light (360x800, 1.0 DPR) + 8 dark key entries using default test font (`< 3 MB` total PNGs).
- **A9 Freeze:** `docs/UI_COMPLETE.md`, updated `progress.md`, `task_plan.md`, `COMING_LATER_INVENTORY.md`, `LOGIC_PHASE_HANDOFF.md`, `RELEASE_BLOCKERS.md`, tags `m20-ui-audit` + `ui-complete`, and branch `archive/ui-complete`.

## 4. A3 Screen Specs: Local Backup & Import/Export
Style anchors: M13 `BackupSyncScreen`, M16 tool screens (`BackTitleBar`, `JobProgressDialog`, `ToolResultView`), Settings `RadioDialog`, `ConfirmDialog`, `LowStorageDialog`.

### 4.1 `LocalBackupScreen` (`/backup/local`)
- **Status Card:** Last backup timestamp or `"No local backups yet"`, subtitle `"On this device · Doc Scanner / Backups"`, `PrimaryButton("Back up now")` (uses `backupFileName(clock)` -> `"DocScanner_2026-11-04_10-42.dsbak"`, `.dsbak` placeholder extension noted for Logic Phase; prunes via `backupsToPrune`, reports `"Removed N older backup(s)"` in `ToolResultScreen`).
- **Settings Card:** `"Auto backup"` (`RadioDialog`: `Off`, `Daily`, `Weekly`, `Monthly`; non-off options display honest note `"Runs only while the app is open until background backup is added"`), `"Keep last"` (`RadioDialog`: `3`, `5`, `10` backups). Reset Settings resets both settings while preserving existing backup list.
- **Backup List / Empty State:** `ListView` items with filename, date, size, document count, and 3-dot menu (`Restore` -> `ConfirmDialog` + `canRestore` low-storage check -> `JobProgressDialog` -> `"Backup restored"`, `Share file` -> `showStubNotice(StubKind.share)`, `Delete` -> destructive `ConfirmDialog`). When empty, renders `EmptyState(showScanHints: false)` `"No local backups yet"`.
- **Warning Banner:** `InfoBanner(isWarning: true)` `"Local backups stay on this device. If you lose or reset the phone they are lost too. Turn on Google Drive backup for protection."` with `"Set up Drive backup"` button -> `/backup`.
- **Storage Sync:** `storageUsageProvider` reads live `localBackupsMb` total from `localBackupsProvider`.

### 4.2 `DocumentImportExportScreen` (`/import-export`)
- **`Import` Section:**
  - `"Import PDFs and images"` -> opens `ImportPickerSheet` (6 mock files: 2 valid, `.zip` unsupported, 250 MB oversized, 1 valid image, 1 duplicate name; multi-select; `"Import (N)"`) -> validation summary dialog (`validateImportBatch` showing accepted & rejected items with reasons) -> `"Continue"` runs `JobProgressDialog` -> `ToolResultScreen` (`"N documents imported"`) and adds documents to `libraryStoreProvider`.
  - `"Import from gallery"` -> opens `ImagePickerSheet` (with `"No images found"` empty state) -> runs same simulated import job & adds documents.
- **`Export` Section:**
  - `"Export all documents as ZIP"` -> opens `ZipExportSheet` scoped to `"All documents (N)"`; disabled with subtitle `"No documents to export"` when library is empty.
  - `"Create a backup file"` -> opens `LocalBackupScreen`.
- **`AddDocumentSheet` Wiring:** `"From Gallery"` -> `ImagePickerSheet` import flow; `"Import Documents"` -> `ImportPickerSheet` flow; `"PDF as Image"` -> `PdfSourcePickerSheet` (with `"No PDFs found"` empty state) -> `ExportSheet` preconfigured to JPG.
