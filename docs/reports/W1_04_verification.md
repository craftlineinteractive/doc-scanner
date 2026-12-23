# Wave 1 Prompt 4 — Verification Report (`logic-w1-04`)

> **Merge Commit:** `61cca6f` (`Merge W1-4 database-backed library`)  
> **Tag:** `logic-w1-04` on `main`  
> **Baseline Commit (`a74cf43`):** `dart analyze lib test` 0 issues; `flutter test` `749 passed, 5 skipped` (`1m13s`); Release APK `70,079,270` bytes (`66.8 MB`); 3-run cold-start medians: Release `936 ms` (`2333`, `936`, `869 ms`), Debug `3185 ms` (`4625`, `3185`, `3061 ms`).

---

## 1. Release `LIBRARY_SELFTEST=true` Verification (Merged `main`)
- **Command:** `flutter build apk --release --dart-define=LIBRARY_SELFTEST=true` -> installed on `emulator-5554`, `pm clear com.craftlineinteractive.docscanner`, `am start -W`.
- **Observed Logcat Line (`PASS-TOUCH`):**
  ```
  12-22 13:38:12.767 14074 14074 I flutter : LIBRARY_SELFTEST PASS steps=6
  ```
- **Normal Release Confirmation:** Rebuilt and installed normal `flutter build apk --release` (no define), cleared logcat, launched app -> `SELFTEST_MATCH_COUNT=0` (line absent).

---

## 2. 3,000-Document Performance Benchmarks (Real Disk DB, 6,000 Pages)
- **Test File:** `test/library/library_3000_watch_perf_test.dart` (`PASS-TEST`, no real timers, injected clock `2026-11-10 12:00`, `DatabaseOpener.openFileInBackground` on temp disk SQLite, 3,000 generic documents × 2 real `pages` rows = 6,000 `pages` rows).
- **Measured Timings (`PERF_3K`):**
  - Home first-page query (`DocumentsDao.listActive`, `limit: 50`): **`6 ms`** (target `< 300 ms` — **PASS**)
  - First emission of `DatabaseLibraryRepository.watchDocuments()` (all 3,000 docs): **`55 ms`** (target `< 300 ms` — **PASS**)
  - Re-emission of `watchDocuments()` after one `renameDocument()`: **`58 ms`** (target `< 150 ms` — **PASS**)
- **Paging Note:** Full-list watching easily meets `< 150 ms` at 3,000 rows on VM; if libraries scale past 10k+ docs or heavy thumbnails are added, replace the full-list watch with a paginated `DocListQuery(limit, offset)` provider (`L_W1_04_library.md` §5).

---

## 3. Code, Test & Spec Audit Answers

### Shared Contract Suite Counts
- Defined in `test/library/library_repository_contract.dart` (**6** shared tests total: 4 core + 1 live stream + 1 DB restore).
- **`InMemoryLibraryRepository`** (`test/library/in_memory_library_contract_test.dart`): **6 passed** (5 shared contract tests with `supportsDbRestore: false` + 1 FIFO `createFolder -> moveDocuments` store test).
- **`DatabaseLibraryRepository`** (`test/library/database_library_contract_test.dart`): **7 passed** (6 shared contract tests + 1 mid-copy duplicate/merge cancellation rollback test).

### 300-Operation Randomised Invariant Run
- **Test:** `'300-op deterministic random library sequence passes all 6 invariants every 10 ops'` (`test/library/library_invariants_and_random_ops_test.dart`).
- **Seed & Frequency:** `Random(4242)`; `runLibraryInvariants(db, vault)` checks all 6 invariants every 10 operations (30 checkpoints across folders, docs, pages, moves, duplicates, merges, deletes, undo, restores) — **PASS**.

### Failure Snackbar Listener Test
- `'stacked routes show EXACTLY ONE failure snackbar per failure in FIFO order (Answer 2)'` (`test/library/library_streams_wiring_perf_privacy_test.dart`).

### Privacy Test
- `'ScanSessionNotifier capturePlaceholderPage leaves DB and Vault untouched; 3k perf & FakeLogger privacy (H)'` (`test/library/library_streams_wiring_perf_privacy_test.dart`) — asserts zero document names, folder names, seeded titles, or paths enter `FakeLogger`.

### Architecture Allowlist (`test/architecture_test.dart`)
- `_allowedDatabaseDataFiles` (**3** explicit files):
  - `lib/features/home/data/database_library_ops.dart`
  - `lib/features/home/data/database_library_repository.dart`
  - `lib/features/trash/data/database_trash_bridge.dart`
- Legacy UI-phase allowlist (**14** unchanged): `3` domain UI + `6` presentation->data + `5` application->data.

### Presentation / Screen Files Changed in W1-4 (`17` files)
1. `lib/app/app.dart` — root `ScaffoldMessengerKey` & single consume-once `libraryFailureQueueProvider` listener.
2. `lib/features/home/presentation/screens/home_screen.dart` — show `HomeSkeleton` during `library.isLoading`.
3. `lib/features/folders/presentation/screens/folder_detail_screen.dart` — loading spinner before initial DB emission.
4. `lib/features/folders/presentation/widgets/folder_documents_slivers.dart` — pass `libraryClockProvider()` to `relativeDateText`.
5. `lib/features/home/presentation/dialogs/merge_dialog.dart` — run heavy merge async with `JobProgressDialog` & cancel token.
6. `lib/features/home/presentation/sheets/document_options_sheet.dart` — stub Lock/Unlock in prod; async Duplicate with `JobProgressDialog`.
7. `lib/features/home/presentation/sheets/selection_more_sheet.dart` — stub multi Lock/Unlock in prod; async multi Duplicate.
8. `lib/features/home/presentation/widgets/async_library_op_runner.dart` — shared `JobProgressDialog` + cancel + post-commit toast helper.
9. `lib/features/home/presentation/widgets/home_documents_section.dart` — pass `libraryClockProvider()` to `relativeDateText`.
10. `lib/features/library/presentation/screens/all_documents_screen.dart` — spinner while `library.isLoading`.
11. `lib/features/library/presentation/screens/favourites_screen.dart` — spinner while `library.isLoading`.
12. `lib/features/library/presentation/sheets/document_details_sheet.dart` — pass `libraryClockProvider()` to `buildDocumentDetails`.
13. `lib/features/search/presentation/screens/search_screen.dart` — pass `libraryClockProvider()` for search date display.
14. `lib/features/search/presentation/widgets/search_empty_hub.dart` — thread `referenceDate` into recent doc tiles.
15. `lib/features/search/presentation/widgets/search_result_card.dart` — format search result dates via `referenceDate`.
16. `lib/features/search/presentation/widgets/search_results_view.dart` — pass `libraryClockProvider()` into search cards.
17. `lib/features/trash/presentation/screens/trash_screen.dart` — `isLoading` spinner, stub `Delete forever`/`Empty trash` in prod, async restore outcome messages.

### Date Formatting Sites (`clockProvider` / `libraryClockProvider`) & Exact Strings
- **Call sites:** `ScanDocument.relativeDateText` (used across Home, Folder Detail, Search, Search Empty Hub, Search Result Card); `buildDocumentDetails` (`DocumentDetailsSheet`); `DatabaseLibraryRepository` timestamps; `DatabaseTrashBridge._formatDeletedLabels`; `LibraryStoreNotifier`; `AppLockNotifier`/`LockScreen`; `LocalBackupListNotifier`.
- **Exact outputs (verified by existing injected-clock tests + direct formatter code inspection):**
  - **Future timestamp (clock skew):** `'Just now'` (`ScanDocument.relativeDateText` asserted in `library_repository_contract.dart`; `buildDocumentDetails`) and `'Deleted just now'` / `'Just now'` (`DatabaseTrashBridge`, asserted in `library_streams_wiring_perf_privacy_test.dart`).
  - **Just now (`0–59s`):** `'Today'` (`ScanDocument`, `buildDocumentDetails`), `'Deleted just now'` / `'Just now'` (`DatabaseTrashBridge`).
  - **Under 1 day (`1m–<24h`):** `'Today'` (`ScanDocument` asserted in `library_repository_contract.dart`; `buildDocumentDetails`), `'Deleted <m>m ago'` / `'Deleted <h>h ago'` (`DatabaseTrashBridge._formatDeletedLabels`, by code).
  - **1 day:** `'Yesterday'` (`buildDocumentDetails` asserted in `m17_library_and_settings_test.dart`; `ScanDocument` by code), `'Deleted yesterday'` / `'Yesterday'` (`DatabaseTrashBridge._formatDeletedLabels`, by code).
  - **3 days:** `'3 days ago'` (`ScanDocument.relativeDateText`, by code), `'D MMM YYYY'` (`_formatDetailDate`, by code), `'Deleted 3 days ago'` / `'3d ago'` (`DatabaseTrashBridge._formatDeletedLabels`, by code; no dedicated 3-day test case yet).

### Storage Numbers Rule (`B3`)
- Active docs MB = `SUM(documents.size_bytes)` where `deleted_at_ms IS NULL`; Trash MB = `SUM(documents.size_bytes)` where `deleted_at_ms IS NOT NULL` (`size_bytes` = original + processed bytes, excluding regenerable thumbnails).
- Seeded example (`DatabaseTrashBridge` test in `library_streams_wiring_perf_privacy_test.dart`): creating one `512 KB` (`524,288` B) doc and soft-deleting it transitions `storageUsageProvider` to `documentsMb == 0.0` and `trashMb ≈ 0.5`.

### W1-3 Checks `(b)–(h)`
- **(b) Page-size/byte/hash bounds:** `maps osError 28 (ENOSPC) and 112 (ERROR_DISK_FULL) to StorageFullFailure`, `enforces maxBytes on write/read and expectedBytes exact match` (`test/storage/vault_atomic_ops_test.dart`).
- **(c) Atomic write/concurrent lock:** `20 concurrent writes to same path serialize cleanly with no mixed bytes`, `200 concurrent writes to distinct paths succeed atomically`, `atomic overwrite replaces existing target even on Windows host` (`test/storage/vault_atomic_ops_test.dart`).
- **(d) Trash trap/dangling:** `dryRun preserves orphans, delete preserves TRASHED DB files and reports dangling`, `enforces 1h exact ms boundary, page-file filter & dangling detection` (`test/storage/orphans_and_maintenance_test.dart`).
- **(e) Free-space unknown (`null`) safety:** `core and legacy re-export agree across known and null free space` (`test/storage/vault_layout_and_paths_test.dart`), `null free space never triggers LowStorageDialog in Export, Restore, or PDF tool jobs` (`test/storage/vault_privacy_perf_and_wiring_test.dart`).
- **(f) Hostile paths & symlinks:** `rejects all <N> hostile strings in validator and parser` (`test/storage/vault_layout_and_paths_test.dart`), `skips symlinks cleanly without deleting symlink target` (`test/storage/orphans_and_maintenance_test.dart`).
- **(g) Telemetry & privacy:** `measures areas and cache off main isolate, skipping symlinks & enforcing budget`, `FakeLogger contains zero temp paths, filenames, or hex IDs across all operations` (`test/storage/vault_stats_and_telemetry_test.dart`, `test/storage/vault_privacy_perf_and_wiring_test.dart`).
- **(h) Emulator `StatFs` vs `adb shell df /data` (`PASS-TOUCH`):**
  - `StorageScreen` rendered: **`3.5 GB free on this device`** (`MethodChannelFreeSpaceSource` -> Kotlin `StatFs(filesDir.absolutePath).availableBytes`).
  - `adb shell df /data`: `/dev/block/dm-55  1K-blocks: 6082144  Used: 2243516  Available: 3696416  Use%: 38%  /data/user/0` (`3,696,416 KiB` = `3.525 GiB`).

### Spec Decisions `A–H` & New User-Visible Strings
- `A1` Async Duplicate/Merge (`JobProgressDialog` + cancel); `A2` Sync `NameValidator` pre-check + FIFO queue; `A3` `isLoading` + `HomeSkeleton`; `A4` Coalesced broadcast streams + `ref.onDispose` cleanup; `A5` Serialized DB close-before-reopen across Demo toggles; `B1` Single DB Trash source + stubbed permanent delete/empty; `B2` Missing-folder restore to Root + folder name-clash message; `B3` Real active/trashed DB byte sums; `B4` Missing `orig`/`proc` fails `NotFoundFailure`, missing `thumb` becomes `null`; `C` Unchanged W1-3 200-cap orphan sweeper; `D1` `clockProvider`/`libraryClockProvider`; `D2` Future skew clamp (`Just now` / `Deleted just now`) & `daysLeft` clamped `0..30`; `E` Production Lock/Unlock stubbed; `F` Session-only tag overlay; `G1–G4` `dead5eed` prefix, `LIBRARY_SELFTEST`, `Slow Merge Delay`, `<= 100` batch; `H` 3k watch perf validated, paging noted for 10k+.
- **New user-visible strings:** `'Document duplicated'`, `'Documents merged'`, `'A folder with this name already exists. Rename or delete it first.'`, `'Original folder no longer exists. Restored to Home.'`, `'Lock document is coming later'`, `'Delete forever is coming later'`, `'Empty trash is coming later'`, `'Slow Merge Delay (1.2s / page)'`, `'Seed 50 Docs (dead5eed prefix)'`, `'Seed 3,000 Docs (Perf Bench)'`, `'Wipe Seeded Data (dead5eed only)'`, `'Run 6 Invariants Check'`, `'Run Isolated Self-Test (Temp Cache)'`.

### Specific Regression Test Names
- Lock actions stubbed in production: `'Production Lock option calls stub notice (E); MergeDialog shows progress dialog & Cancel works (A1)'` (`test/library/library_streams_wiring_perf_privacy_test.dart`).
- Trash folder restore name clash: `'DatabaseTrashBridge single entry, 0..30 clamp, future skew, restore clash, missing folder & exact Storage MB (B1-B3, D2)'` (`test/library/library_streams_wiring_perf_privacy_test.dart`).
- Missing thumbnail allowed on Duplicate/Merge: `'missing original fails NotFoundFailure and unlinks partial copies; missing thumb ignored (B4)'` (`test/library/database_library_failure_and_rollback_test.dart`).
- Home loading skeleton before first emission: `'delayed streams hold isLoading true & suppress EmptyState across Home, Folder, Favourites'` (`test/library/library_streams_wiring_perf_privacy_test.dart`).

---

## 4. Production Date Check on Emulator (`PASS-TOUCH`)
- Cleared app data, switched to Production mode via `/dev/library`, seeded `50` `dead5eed` docs at current device time (`22 Dec`), opened Home -> card showed **`1 page · Today`** (and folders showed **`22 Dec`**).
