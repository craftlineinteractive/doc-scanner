# Doc Scanner — Phase 2 Architecture

## 1. Layer Responsibilities (`lib/`)

Doc Scanner uses a feature-first Clean Architecture enforced by [test/architecture_test.dart](../test/architecture_test.dart):

| Layer | Location | Allowed Dependencies | Responsibility |
|---|---|---|---|
| **Domain** | `lib/features/<f>/domain/` | Pure Dart (`dart:*`, `foundation.dart` for `@immutable`), other domain models | Entities, value objects, validators, state machines, repository interfaces (`abstract class`) |
| **Application** | `lib/features/<f>/application/` | Domain + Riverpod (`flutter_riverpod`) | `Notifier` / `NotifierProvider` state orchestration, dependency consumption via domain interfaces |
| **Data** | `lib/features/<f>/data/` | Domain + OS/Storage/Network packages | Concrete `Drift`/SQLite, file vault, `package_info_plus`, Android MethodChannel implementations |
| **Presentation** | `lib/features/<f>/presentation/` | Domain, Application (`ref.watch`/`ref.read`), `lib/core/widgets/`, `lib/core/theme/` | Screens, bottom sheets, dialogs, custom painters |
| **Core** | `lib/core/` | Flutter, theme tokens, shared utilities | Theme (`AppColors`, `DocColors`, `AppTypography`, `AppSpacing`), `AppConfig`, `AppLogger`, `AppFailure`, reusable widgets |
| **Composition Root** | `lib/app/bootstrap.dart` & `lib/app/providers/production_overrides.dart` | Any layer (specifically `data/` wiring) | Initializes platform bindings, error hooks, logger, font assets, and registers real `data/` implementations |
| **Dev / Fixtures** | `lib/dev/` | Never imported by `lib/main.dart` or `lib/app/app.dart` (enforced by `no_dev_imports_test.dart`) | UI Gallery, visual state inspector, `DemoRootScope` sample data overrides |

Temporary UI-phase exceptions (3 domain UI types, 6 presentation-to-data mocks, and 5 application-to-data mocks) are explicitly allowlisted in [test/architecture_test.dart](../test/architecture_test.dart) with `// remove as logic is built`; CI fails on any new violation or stale entry.

---

## 2. Composition Root & Boot Order (`lib/app/bootstrap.dart`)

`launchWithBootstrap(AppEnvironment env)` initializes the app deterministically and never blocks startup indefinitely:

1. `WidgetsFlutterBinding.ensureInitialized()` runs first.
2. **Global Error Hooks** (`FlutterError.onError`, `PlatformDispatcher.instance.onError`) are installed immediately, chaining prior handlers and keeping `FlutterError.presentError` in debug builds.
3. **Logger Setup** (`AppLogger.instance.configure(isReleaseMode: env == AppEnvironment.prod)`).
4. **Platform Version** (`loadPlatformAppVersion()` via `package_info_plus`), wrapped in a 2-second timeout; falls back to `AppConfig.fallbackVersionName`/`fallbackBuildNumber` with a warning log on failure.
5. **Bundled Inter Fonts** (`_configureBundledFonts`): disables runtime HTTP font fetching (`GoogleFonts.config.allowRuntimeFetching = false`), registers `assets/google_fonts/OFL.txt` once under `'google_fonts'`, and verifies the 4 static Inter `.ttf` files in debug mode only.
6. If startup itself throws before `runApp`, `BootstrapFallbackApp` renders a plain-widget retry screen (`Try again`) with zero provider dependencies.

In `ProviderScope`, `productionOverrides(bootstrapResult)` runs underneath `demoOverrides()` (when `DemoRootScope` enables demo fixtures in debug builds), so demo overrides cleanly sit on top without modifying production behavior.

---

## 3. Recipe: Replacing an `InMemory*` Mock with a Real Implementation

Follow this 4-step workflow in every later Wave 1–6 feature prompt:

1. **Domain interface:** Define (or reuse) an `abstract class <Feature>Repository` (or service interface) in `lib/features/<feature>/domain/`.
2. **Data implementation:** Implement the real SQLite/file/OS class in `lib/features/<feature>/data/`. Keep all heavy I/O and SDK imports out of `domain/`, `application/`, and `presentation/`.
3. **Provider wiring:** Keep the default Riverpod provider in `lib/features/<feature>/application/` pointing at the empty `InMemory*` implementation (or throwing `UnimplementedError` once fixtures move), and remove its stale allowlist line from `test/architecture_test.dart`.
4. **Register once:** Wire `featureRepositoryProvider.overrideWithValue(RealFeatureRepository(...))` **only** inside `lib/app/providers/production_overrides.dart`. Never import `data/` from `presentation/`.

---

## 4. Logging, Redaction & Failure Model

- **Logger (`lib/core/logging/app_logger.dart`):** Use `AppLogger.instance` or `ref.read(appLoggerProvider)` (`d`, `i`, `w`, `e`). Debug and info calls are dropped in release builds; warnings and errors enter an in-memory 300-entry ring buffer (`recentEntries`). Logs are never written to disk or sent over the network.
- **Privacy Redaction (`lib/core/logging/redaction.dart`):** Every log message and `String` field value is scrubbed by idempotent `redact()`/`redactFields()` rules (emails -> `[EMAIL]`, digit runs >=6 -> `[NUMBER]`, Windows/Android/`file://` paths to EOL/quote/bracket -> `[PATH]`, bearer/JWT tokens -> `[TOKEN]`, PIN/password key-values -> `$1=[REDACTED]`, quoted segments >40 chars or containing separators -> `"[REDACTED]"`). Numeric and boolean fields pass through untouched. **Never log document names, folder names, tags, saved emails, user emails, PINs, file paths, or OCR text.**
- **Typed Failures (`lib/core/errors/app_failure.dart`):** `sealed class AppFailure` (`storageFull`, `storageUnavailable`, `permissionDenied`, `permissionPermanentlyDenied`, `offline`, `timeout`, `network`, `notFound`, `invalidData`, `validation`, `cancelled`, `unsupported`, `unknown`) maps raw `FileSystemException` (`osError.errorCode` `28`/`112` checked first), `PlatformException`, `SocketException`, `HttpException`, and `TimeoutException` into user-safe messages and `AppErrorView.fromFailure(...)` recovery actions.

---

## 5. Test Support Helpers (`test/support/`)

- `flutter_test_config.dart` + `font_test_helper.dart`: preserves Ahem metrics across all tests so `textScaleFactor: 1.3` overflow smoke checks remain strict and goldens stay untouched; real Inter loading is verified separately in [test/bundled_fonts_opt_in_test.dart](../test/bundled_fonts_opt_in_test.dart).
- `test_container.dart`: `createContainer(withDemo:, fixedNow:, versionInfo:, logger:, overrides:)` builds deterministic Riverpod `ProviderContainer`s.
- `fake_logger.dart`: `FakeLogger` captures all log levels post-redaction without printing to console.
- `temp_dir_scope.dart`: `TempDirScope` provisions isolated `Directory.systemTemp` sandboxes with clean `dispose()` cleanup.

---

## 6. Database (`lib/core/database/`)

Doc Scanner uses Drift (`drift 2.36.0`) with SQLite (`sqlite3 3.5.2`) for relational metadata (schema **v4**; since v4 folders lie in folders, `parent_id`): `folders`, `documents`, `pages`, `tags`, `document_tags`, and the key-value table `app_settings` (see [L_W1_02_database.md](design_specs/L_W1_02_database.md)).

- **Private Location:** Opened via `DatabaseOpener.openProduction()` inside app-private storage (`getApplicationSupportDirectory()/db/doc_scanner.sqlite`). Never placed in external or user-visible directories.
- **Pragmas (`beforeOpen`):** `foreign_keys = ON`, `journal_mode = WAL`, `synchronous = NORMAL`, `busy_timeout = 5000`. In debug/profile builds only, `PRAGMA integrity_check` and `PRAGMA foreign_key_check` run and log summary status/counts via `AppLogger` (never row data or paths).
- **Conventions:**
  - Primary keys: `TEXT` 32 lowercase hex chars (`128` random bits from `Random.secure()` via `lib/core/utils/id_generator.dart`).
  - Timestamps: `INTEGER` UTC milliseconds since epoch (`...AtMs`) from an injected clock (`defaultClockMs()`).
  - Normalization: `nameKey`/`titleKey` use `normalizeNameKey(raw)` (`raw.trim().toLowerCase()`); Unicode canonical normalization (NFC/NFD) and internal whitespace collapsing are deferred.
  - Soft delete: `deletedAtMs IS NULL` means active; Trash is a query state, not a separate table.
  - File paths: store **relative** vault paths only (`originalRelPath`, `processedRelPath`, `thumbRelPath`).
  - Plaintext v1 guardrail (`F-046`): neither OCR text nor decrypted locked-document content may be stored in plaintext tables until encryption is implemented.
- **Downgrade & Recovery:** `DatabaseOpener` opens existing files read-only (`OpenMode.readOnly`) and checks `PRAGMA user_version` (so WAL state counts without mutating bytes), backed by a `beforeOpen` guard on `details.versionBefore`. `DatabaseRecovery.quarantine(file)` renames the DB plus `-wal`/`-shm` companions to `.corrupt-<timestamp>`; it is never called automatically.
- **DAO → Repository Boundary & Isolate Rule:** Enforced by Rule D in [test/architecture_test.dart](../test/architecture_test.dart). Only `lib/core/database/`, `lib/app/providers/`, and `lib/dev/` may import Drift/DAOs/`sqlite3` (except `lib/core/errors/app_failure.dart` for `SqliteException` and `DriftRemoteException` unwrapping). Feature repositories live in `lib/features/<f>/data/` and are wired in `production_overrides.dart`. Access SQLite only via the main isolate or Drift's dedicated background isolate (`NativeDatabase.createBackgroundConnection`); worker isolates never open SQLite directly.
- **Generated Code Policy:** Generated `*.g.dart` files and `test/generated_migrations/**` are committed, marked `linguist-generated=true` in `.gitattributes`, excluded from `dart analyze` in `analysis_options.yaml`, and exempt from the 200-line guideline. Regenerate with:
  ```sh
  dart run build_runner build
  ```
  *(Note: `build_runner 2.15.1` ignores `--delete-conflicting-outputs` with a deprecation warning.)*
- **Migration Guide (v1 → vN):**
  1. Edit table definitions in `lib/core/database/tables/` and bump literal `schemaVersion` in `app_database.dart`.
  2. Regenerate code: `dart run build_runner build`.
  3. Dump the new schema snapshot: `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`.
  4. Generate step-by-step migration helpers: `dart run drift_dev schema steps drift_schemas/ lib/core/database/schema_versions.dart`.
  5. Wire `stepByStep(...)` in `AppDatabase.migration.onUpgrade`.
  6. Generate migration test helpers: `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`.
  7. Add `SchemaVerifier` upgrade tests (`v1 → vN`) in `test/database/schema_and_migration_test.dart` and run `flutter test`.

---

## 7. Private File Vault & Storage (`lib/core/storage/`)

Scanned pages, thumbnails, exports, local backups, and scratch staging live in private app-support storage (`getApplicationSupportDirectory()/vault/`, layout **v1** marked by `.vault-v1`), completely separated from user-visible external storage (see [L_W1_03_vault.md](design_specs/L_W1_03_vault.md)).

- **Layout & Pure Validation (`path_validator.dart`, `vault_layout.dart`):** Fixed areas `docs/<docId>/...`, `thumbs/<docId>/...`, `tmp/<uuid>.part`, `exports/` (lazy on demand), `backups/` (lazy on demand). Relative paths are POSIX-normalized (`package:path`), must stay single-level or fixed-depth, reject `\`, `..`, `%`, drive letters, control characters, and symlinks (`followLinks: false`).
- **Atomic File Writes & Duplicate Safety (`vault.dart`, `vault_file_ops.dart`, `vault_locks.dart`):** Every byte/stream/file copy stages into `vault/tmp/<uuid>.part`, verifies pre-write free space (requiring `needed + 50 MB` reserve; unknown free space `null` never blocks), closes `RandomAccessFile` handles cleanly on failure, removes `.part` on error, and atomically renames into `docs/`/`thumbs/`. Per-target in-process locks serialize concurrent writes/deletes. `DocumentsDao.planDuplicate` + `commitDuplicate` + `Vault.copyMany` guarantee duplicated documents own independent vault files rather than sharing page paths.
- **Safeguarded Orphan Cleanup & Telemetry (`vault_orphans.dart`, `vault_maintenance.dart`, `vault_stats.dart`):**
  - Startup schedules `VaultMaintenance.cleanupStaleTmp()` 10 seconds after the first frame (reclaimed only for files older than 24h; disabled in demo/widget tests via `disableStartupMaintenanceProvider`).
  - `sweepOrphans` enforces an initialized `.vault-v1` marker, an active reference-set sanity guard (`>= 20` on-disk files with empty `dbRefs`), 1h age cutoff, symlink skipping, never deletes a directory containing a referenced file, and enforces a 200-file cap per pass unless `allowLarge: true` (currently manual/dev-triggered; periodic scheduling tracked in `F-095`).
  - `VaultStats.measure(dirs)` walks the vault and OS cache in `Isolate.run` (`followLinks: false`, 5s time budget) feeding `storageTelemetryProvider` and `effectiveFreeMbProvider` (Kotlin `StatFs` over `MethodChannel('com.craftlineinteractive.docscanner/storage')`; `null` when unknown).
- **Android Backup Exclusion:** `android/app/src/main/AndroidManifest.xml` and `res/xml/data_extraction_rules.xml` disable both Android cloud backup (`android:allowBackup="false"`) and device-to-device transfer so unencrypted SQLite DB and vault files never leave the device silently. Moving phones uses Google Drive backup.
- **Vault Boundary Guard:** Enforced by [test/architecture_test.dart](../test/architecture_test.dart) — only `lib/core/storage/`, `lib/app/`, and `lib/dev/` may construct/call `Vault`, `VaultMaintenance`, or `MethodChannelFreeSpaceSource`; only `VaultLayout` / `path_validator` may be imported by pure `database/` helpers; all screens/controllers read `effectiveFreeMbProvider` rather than `storageFreeMbProvider` directly.

---

## 8. Library Repository, Persistent Tags & Real Trash Purge

- **Domain Interface & Split Contract (`lib/features/home/domain/library_repository.dart`, `lib/features/tags/domain/`, `lib/features/trash/domain/`):**
  - `LibraryRepository` exposes `bool get runsHeavyOpsAsync` (`false` in `InMemoryLibraryRepository`, `true` in `DatabaseLibraryRepository`), folder/document/page watch streams, optimistic lightweight mutations, duplicate/merge ops (`duplicateAsync` / `mergeDocumentsAsync` with cooperative `CancellationToken` & progress callback), and single-step session undo.
  - `SyncLibraryRepository` preserves synchronous snapshot reads for the in-memory/demo repository without touching async loading paths.
  - `PersistentTagsRepository extends TagsRepository` (`lib/features/tags/domain/persistent_tags_repository.dart`) and `PersistentTrashRepository extends TrashRepository` (`lib/features/trash/domain/trash_repository.dart`) preserve unchanged in-memory/demo signatures while exposing transactional persistence, hard-delete validation (`HardDeleteRefused`), and purge operations.
- **Concrete Persistence & Boundaries (`lib/features/home/data/database_library_*.dart`, `lib/features/tags/data/database_tags_repository.dart`, `lib/features/trash/data/database_trash_repository.dart`):**
  - Enforced by `test/architecture_test.dart`: only explicitly listed `database_*.dart` files inside `lib/features/*/data/` (`_allowedDatabaseDataFiles`, currently `4`: `database_library_ops.dart`, `database_library_repository.dart`, `database_tags_repository.dart`, `database_trash_repository.dart`) may import `core/database/` DAOs/`AppDatabase` or `Vault`. Legacy UI-phase allowlist sizes remain `3` domain + `6` presentation + `5` application (`14` total). `lib/core/database/daos/trash_dev_aging.dart` (`DevTrashAging.ageTrashForDev`) is importable only from `lib/dev/` and `test/` and asserts `!kReleaseMode` (`StateError` in release).
  - Feature code reads `libraryUseDemoModeProvider` (`lib/features/home/application/home_providers.dart`) and `libraryClockProvider` (`lib/core/utils/clock_provider.dart`) rather than importing `lib/dev/`.
  - `DatabaseLibraryOps` performs atomic file staging/copy (`Vault.copyMany`) BEFORE DB commit, retries transient `TimeoutFailure` once after 30 ms, and rolls back copied vault files on cancellation or failure. Missing `original`/`processed` page files raise `NotFoundFailure`; missing `thumb` degrades to `null` instead of crashing. Both `duplicate` and `merge` propagate unioned `document_tags` links inside their DB transactions (`copyTagsToDocumentTx` / `unionTagsIntoDocumentTx`).
- **Shared SerialWriteQueue, Persistent Tags & Failure Handling (`lib/core/utils/serial_write_queue.dart`, `lib/features/tags/`, `lib/features/home/application/library_store.dart`, `lib/app/app.dart`):**
  - `LibraryStoreNotifier`, `DatabaseTagsRepository`, `DatabaseTrashRepository`, and `TrashPurgeScheduler` serialize writes on the shared `SerialWriteQueue` (`libraryWriteQueueProvider`). Every queued task runs under an injectable per-task timeout (default `60 s`); a throwing or timed-out task is logged once by kind only and never blocks subsequent tasks.
  - Lightweight mutations validate synchronously against the current snapshot via `NameValidator` before enqueuing on the shared queue, apply optimistically, reconcile from Drift watch streams via `WatchCoalesceScheduler` (`ref.onDispose` cancels subscriptions & timers), and revert + enqueue `AppFailure` into `libraryFailureQueueProvider` on DB error.
  - `DatabaseTagsRepository` enforces `max 30` tags and `max 10` tags per document (`nameKey` unique, case-insensitive), keeps Undo restoration atomic (original tag `id` + all surviving links including trashed documents), and streams `watchTags()` / `watchAllLinks()` live into `DatabaseLibraryRepository` (`Rx`-free `StreamController` combine) so Home tags & Favourites never depend on session-only overlays.
  - One app-level consume-once FIFO listener on `libraryFailureQueueProvider` displays floating snackbars through `rootScaffoldMessengerKey` in `DocScannerApp`, avoiding duplicate snackbars across stacked routes.
  - Production `DatabaseOpener.openProduction()` / `scheduleProductionClose()` / `closeActiveProduction()` serialize SQLite close-before-reopen across `DemoRootScope` toggles (`A5`) so persisted data survives without `SQLITE_BUSY` or multi-DB warnings.
- **Real Trash, Permanent Delete & 30-Day Purge (`lib/features/trash/data/database_trash_repository.dart`, `lib/features/trash/application/trash_purge_scheduler.dart`, `lib/features/storage/`):**
  - `DatabaseTrashRepository` computes `daysLeft` (`(30 - ageDays).clamp(0, 30)`), resolves original-folder missing or title conflicts back to Root cleanly on restore, and executes DB-first / Vault-second `hardDeleteDocuments`, `hardDeleteFolders`, and `emptyTrash`. Any non-trashed or missing target fails atomically with `HardDeleteRefused` and modifies nothing; only vault paths for rows deleted in that transaction are unlinked.
  - `TrashPurgeScheduler` evaluates `PurgePolicy` (`ageMs >= 30 * 86,400,000 ms`, future-dated immunity, `maxKnownTimestampMs()` backward-clock guard logging one warning and skipping safely until `F-042` monotonic clock lands), purges up to `100` expired documents per run in batches of `25` on `SerialWriteQueue`, and triggers at startup (`+10 s`), on app resume (`AppLifecycleListener` with `6 h` cooldown, disposed in `DocScannerAppState.dispose()`), and on Trash open (in-flight + `60 s` dedup). Active and trashed document byte totals flow directly from Drift into `storageUsageProvider`.

## 9. Settings Persistence & First Run

Design: [L_W1_06_settings.md](design_specs/L_W1_06_settings.md). Where they differ, this section is current.

- **Catalogue (`lib/features/settings/domain/settings_keys.dart`):** every stored key, its type, default and owner. A test scans all notifier providers in `lib/`, so a new one must be catalogued or listed as deliberately not saved. Stored enum strings (`settings_codec.dart`, `settings_ui_codec.dart`) are pinned by a test: never rename one without a migration.
- **`SettingsCoordinator` (`application/settings_coordinator.dart`):** the only writer. Notifiers build from its snapshot and call `scheduleWrite`. Toggles wait 100 ms, text and sliders 400 ms, first-run flags 0 ms; app pause and disposal flush. A failed write restores the last saved value, unless the user has edited that key again, and queues the shared failure snackbar.
- **Shared keys:** colour filter, scan quality and capture sound have one key each for Settings and the camera panel.
- **Stores:** demo mode and plain tests use `InMemorySettingsStore`. Production uses `DatabaseSettingsStore` on the shared `SerialWriteQueue`.
- **Before the first frame:** `loadProductionBootSettings` runs one read-only SQLite query for `SettingKeys.firstFrameKeys`, limited to 1 s. It does not open Drift: doing so slowed cold start by about 20%. The single `AppDatabase` handle opens lazily and then loads all keys.
- **First run:** missing key -> onboarding; failed read -> Home, logging only the failure kind; saved key -> its value.
- **Reset:** `resetExcept(preservedFirstRunKeys)` in one transaction. Pending edits are dropped and providers rebuild at once.
- **Debug:** debug builds always start in demo mode, so there is nothing to read at launch. Switching to real data closes the old handle, runs the same boot read, then mounts the app.
- **Self-test:** build with `--dart-define=SETTINGS_SELFTEST=true`. Startup self-tests share the app's handle, because a second one can race schema creation.
- **Privacy:** logs and `/dev/database` show key names and counts, never values.

---

## 10. Permissions & Connectivity

Design: [L_W1_07_permissions_connectivity.md](design_specs/L_W1_07_permissions_connectivity.md).

- **Services (`lib/features/system_states/`):** `PermissionService` and `ConnectivityService` are domain interfaces. The real ones live in `data/` and are registered only in `productionOverrides`; demo mode and plain tests get the in-memory ones, so nothing reaches the phone.
- **Permissions:** ask when the feature is used, through `permissionsProvider`. Never save a grant. Never use the camera unless `isCameraGranted` is true now.
- **Network:** `networkStateProvider` is `null` until the phone has answered. Online means a network is available, not that the internet was reached.
- **Wi-Fi only:** every large transfer must call `decideNetworkUse`. Do not check connection types anywhere else.
- **Resume:** `DocScannerApp` re-reads both, but only if a screen already created them, so cold start is unaffected.
- **Tests that mount real data mode** must fake the `dev.fluttercommunity.plus/connectivity_status` channel (see `settings_boot_test.dart`).

## 11. Links from other apps (`F-007`)

- `lib/app/links/` owns every `docscanner://` link in release. `ExternalLinkController` is registered before the router, so a link never reaches it unchecked.
- Every route in `kAllAppRoutes` needs a decision in `kExternalLinkPolicies`. Default is deny, and a test fails when one is missing.
- New screens that can hold unsaved work belong in `kLinkWorkRoutes`.
- Links never carry instructions: only a checked id and page number get through. Logs hold the kind and the outcome.
- Debug and profile builds keep the router's own link handling for developer routes.

## 12. App icon and launch screen

- `assets/images/app_logo.png` is the only source. Replace it, then run `python tool/generate_app_icons.py` (needs Pillow). Never edit the generated sizes.
- `AppLogo` is the one logo widget. `bootstrap` decodes it before the first frame.
- The launch screen shows the logo at 96 dp in the middle of the window, and `SplashScreen` puts it in the same place. Change both together.
- `launch_canvas` in `values/colors.xml` and `values-night/colors.xml` must match `AppColors.canvas` and `AppColors.darkCanvas`.

## 13. Home, dates and document details

Design: [L_W1_09_home_settings_effects.md](design_specs/L_W1_09_home_settings_effects.md).

- **Dates:** screens never format a date. They read `appDateFormatterProvider` and pass the time from `libraryClockProvider`. `date_format_guard_test.dart` enforces it.
- **Home list:** `LibraryRepository.watchHomeDocuments(query)` returns the limited rows and the full count from SQLite. Build the query in the widget with its own `ref`, because route-scoped overrides (demo gallery) are not visible to root providers.
- **Order:** `compareNatural` in Dart and the `NATURAL_ORDER` collation in SQLite are the same function. Every connection registers it in its setup (`registerNaturalOrder`), tests included. Never use it in the schema or an index.
- **Page files:** `probePageFiles` reads size and image dimensions in an isolate without decoding the image. It reports missing and damaged files by count and never logs a path.
- **Sizes:** show `formatFileSize` or `documentSizeText`; an unknown value is left out.
- **Theme:** the default follows the phone, so any screen can change while open. Read colours in `build`; `theme_live_switch_test.dart` covers every gallery entry.

## 14. Scan engine (`lib/core/scan_engine/`)

Design: [L_W2A_scan_engine_plan.md](design_specs/L_W2A_scan_engine_plan.md).

- **Border:** only `scan_engine/data/` may import OpenCV (`package:dartcv4`). `domain/` is plain Dart. The engine takes files and bytes; it knows no camera, no feature and no database. `architecture_test.dart` checks this.
- **Worker:** `scanEngineProvider` starts one long-lived isolate with the first job. Visible work goes first, `latestKey` drops outdated jobs, and a job that crashes or takes too long gets a new worker. Every failure is a `ScanFailure`.
- **Page edges** (`domain/edges/`, spec [L_W2A_02_edges.md](design_specs/L_W2A_02_edges.md)): `ScanEngine.findEdges` always returns four corners as fractions of the upright photo. Use them without asking only when `isSure`; otherwise show them, or the default frame, for the user to adjust. The search is plain Dart and runs on the PC. `quad_weights.dart` is written by `tool/fit_edge_weights.py`, never by hand. After a change run `flutter test test/scan_engine/edge_benchmark_test.dart --run-skipped`; it fails when a group gets worse than `tool/edge_baseline_v3.json`.
- **Crop** (`domain/crop/`, `data/page_flattener.dart`, spec [L_W2A_03_crop.md](design_specs/L_W2A_03_crop.md)): `ScanEngine.flatten` makes the flat page from corners, shape, small angle, mirroring and quarter turns, with one resampling. `degrees: null` lets it straighten the print; store the angle it returns and pass it next time, so the saved page equals the one on screen.
- **Filters** (`domain/look/`, spec [L_W2A_04_look.md](design_specs/L_W2A_04_look.md)): `PageLook` (filter and strength) is a field of `LoadRequest` and `FlattenRequest`. The paper is worked out from a 640-pixel copy at every size, so preview and full page match. Always start from the page without a filter.
- **Edit settings:** a page is its untouched photo plus settings (`ScanPage.edits`, `PageEdits`, columns of `pages` since schema 3: `crop_corners`, `crop_shape_key`, `content_degrees`, `is_flipped`, `filter_strength`, besides `rotation_quarter_turns` and `filter_key`). The session keeps only a screen-size flat page. `PageRenderer` makes full-size pages for saving, one at a time.
- **Native memory:** create every `Mat` through `NativeScope.keep`; the scope frees it on every path. `LiveImagesJob` must report 0 when idle.
- **Files:** write pages only through `PageImageStore`. An original is written once and never replaced.
- **Card pictures:** use `DocumentThumbnail` with the drawn page as placeholder. Check for a locked document before using it.
- **Tests:** plain `flutter test` has no OpenCV. Run `tool/engine_tests.sh` on an emulator before committing engine changes.
- **Scan Lab** (`/dev/scan-lab`, from the gallery's Developer tools) is for debug and profile builds. Test pages are generated, so the app ships no sample photos.

## 15. Camera and unfinished scans
- **Camera:** `ScanCamera` (domain) is the only door; `NativeScanCamera` talks to `ScanCamera.kt` (CameraX). `LiveCameraNotifier` holds the state; `OutlineTracker` is plain Dart with the rules for showing the outline and taking a photo by itself.
- **Order of a photo:** file in the draft, flushed and renamed, then the page in `scanSessionProvider`. Never show a page before its file is safe.
- **Two workers:** `outlineEngineProvider` for the live outline, `scanEngineProvider` for everything else.
- **Draft:** `ScanDraftStore` is the only code that touches `draft/`. It lies outside the vault, so vault clean-up never sees it.

## 16. Saving, import and export
- **Saving a scan** (`DatabaseScanSaver`): the document id is stored in the draft first. Then files, then all rows in one transaction, then the draft goes. The next start calls `settle`: rows there means finished, no rows means the files are removed and the scan is offered again.
- **Adding pages:** `/camera?add=<id>` or `addPicturesToDocument`. The first new page file carries the request id and marks the work as finished. If the document is gone, a new one is made.
- **Saved pages** (`StoredPages`): `change` makes the page again from its untouched original, with new file names; `move` changes the order. Changes run one after the other.
- **Phone files** (`DeviceFiles`, `DeviceFiles.kt`): the only door to pickers, share sheet, print, Downloads, gallery and the phone's camera app. No permission besides CAMERA. A Kotlin function without a result must send null, never `Unit`.
- **PDF:** reading and drawing with `pdfrx` (PDFium, permissive licences), one page at a time. It is loaded from GitHub during the build without a checksum. On Windows it reports a damaged file as password-protected.
- **Export** (`FileDocumentExporter`): one page in memory at a time; files lie in `cache/share` and are cleared at the next start. Pictures carry no camera data.
- **Capture modes** (`CaptureModes`): each one turns plain photos into pages or a file; the card outline is chosen by its known shape.
