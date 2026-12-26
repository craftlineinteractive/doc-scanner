# Design Spec: Settings Persistence & First-Run Flags (`F-006`, `F-058`–`F-075`, Schema v2)

> **Scope:** Additive SQLite key-value table `app_settings` (`schemaVersion = 2`, `1 -> 2` migration), `SettingsDao`, pure codec & completeness registry, `SettingsStore` (`InMemorySettingsStore` & `DatabaseSettingsStore`), pre-first-frame boot hydration, shared `SerialWriteQueue` + debounced persistence, three-state First-Run routing (`F-006`), atomic `Reset Settings` (`F-075`), `/dev/database` panel & `SETTINGS_SELFTEST`, and zero UI/layout/colour/copy/demo/fixture changes. All 48 layout goldens stay untouched.

> **As built:** the first-frame read uses the fallback in section 3.4 (one read-only query), because opening Drift before the first frame cost about 20% of cold start. See [ARCHITECTURE.md](../ARCHITECTURE.md) section 9.

---

## 1. Settings & State Catalogue

Every preference, flag, user list, account/security state, session draft, and debug hook in `lib/` is classified below. A catalogue completeness guard test scans all providers in `lib/` so no uncatalogued preference provider can ship silently.

### 1.1 `SETTING` Keys (`43` keys — persisted in `app_settings`, cleared atomically by `Reset Settings`)

| # | Key (`[a-z0-9._]{1,64}`) | Type | Default | Valid Values | Owner Provider(s) | Effect Now? | Target Prompt for Full Effect |
|---|---|---|---|---|---|---|---|
| 1 | `app.theme_choice` | `enum` | `'light'` | `system`, `light`, `dark` | `settingsProvider`, `themeModeProvider` | Yes | Effective now |
| 2 | `app.accent_preset` | `enum` | `'graphite'` | `ocean`, `emerald`, `sunset`, `violet`, `rose`, `graphite` (retired: `indigo`, loads as `graphite`) | `accentPresetProvider` | Yes | Effective now |
| 3 | `app.amoled` | `bool` | `false` | `true`, `false` | `amoledProvider` | Yes | Effective now |
| 4 | `app.language` | `string` | `'auto'` | `auto`, `en`, `hi`, `gu`, `mr`, `bn`, `ta`, `te`, `es`, `fr`, `de`, `pt`, `ar`, `ja` | `settingsProvider`, `appLanguageProvider` | Saved only | `F-071` (Wave 6) |
| 5 | `app.analytics_opt_in` | `bool` | `false` | `true`, `false` | `settingsProvider.analytics` | Saved only | `F-072` (Wave 6) |
| 6 | `app.folder_navigation_path` | `bool` | `true` | `true`, `false` | `settingsProvider.folderNavigationPath` | Later | `F-074` (Folder UI refinement) |
| 7 | `home.tools_shortcut` | `bool` | `true` | `true`, `false` | `settingsProvider.toolsShortcut` | Yes | Effective now |
| 8 | `home.show_tags` | `bool` | `false` | `true`, `false` | `settingsProvider.tags` | Yes | Effective now |
| 9 | `home.show_favourites` | `bool` | `false` | `true`, `false` (reads `false` when `home.show_tags == false`) | `settingsProvider.favouriteDocuments` | Yes | Effective now |
| 10 | `home.show_recent` | `bool` | `true` | `true`, `false` | `settingsProvider.recentDocuments` | Yes | Effective now |
| 11 | `home.recent_count` | `int` | `50` | `{10, 25, 50, 100}` | `settingsProvider.recentOnHomeCount` | Yes | Effective now |
| 12 | `home.date_time_format` | `enum` | `'format1'` | `format1`, `format2`, `format3`, `format4` | `settingsProvider.dateTimeFormat` | Later | `F-059` (Global formatter) |
| 13 | `home.view_mode` | `enum` | `'list'` | `list`, `grid` | `homeViewModeProvider` | Yes | Effective now |
| 14 | `home.sort_option` | `enum` | `'date_newest'` | `date_newest`, `date_oldest`, `name_asc`, `name_desc`, `size_largest`, `pages_most` | `homeSortProvider` | Yes | Effective now |
| 15 | `folder.sort_option` | `enum` | `'date_newest'` | `date_newest`, `date_oldest`, `name_asc`, `name_desc`, `size_largest`, `pages_most` | `folderSortProvider` | Yes | Effective now |
| 16 | `document.name_format` | `string` | `'Doc Scanner {date} {time}'` | Trimmed length `1..80` | `settingsProvider.newDocNameFormat` | Later | `F-063` (Wave 2) |
| 17 | `document.scan_quality` | `enum` | `'high'` | `standard`, `high`, `original` (maps `max` in Camera) | **Shared:** `settingsProvider`, `cameraSettingsProvider` | Later | `F-064` (Wave 2) |
| 18 | `document.default_color_filter` | `enum` | `'vivid_light'` | `vivid_light`, `original`, `auto`, `grayscale`, `bw` | **Shared:** `settingsProvider`, `cameraSettingsProvider` | Later | `F-064` (Wave 2) |
| 19 | `document.auto_save_gallery` | `bool` | `false` | `true`, `false` | `settingsProvider.autoSaveToGallery` | Later | `F-065` (Wave 2) |
| 20 | `pdf.page_size` | `enum` | `'a4'` | `a4`, `letter`, `legal`, `original` | `pdfDefaultsProvider` | Yes (Export) | `F-062` (Wave 4 tools) |
| 21 | `pdf.orientation` | `enum` | `'auto'` | `auto`, `portrait`, `landscape` | `pdfDefaultsProvider` | Yes (Export) | `F-062` (Wave 4 tools) |
| 22 | `pdf.margin` | `enum` | `'small'` | `none`, `small`, `large` | `pdfDefaultsProvider` | Yes (Export) | `F-062` (Wave 4 tools) |
| 23 | `pdf.quality` | `enum` | `'high'` | `low`, `medium`, `high` | `pdfDefaultsProvider` | Yes (Export) | `F-062` (Wave 4 tools) |
| 24 | `pdf.searchable_by_default` | `bool` | `false` | `true`, `false` | `pdfDefaultsProvider` | Yes (Export) | `F-062` (Wave 4 tools) |
| 25 | `ocr.default_language` | `string` | `'en'` | Non-empty language code in catalog | `ocrDefaultLanguageProvider` (+ mirror on `settingsProvider`) | Yes (UI label) | `F-026`, `F-066` (Wave 3) |
| 26 | `ocr.wifi_only_downloads` | `bool` | `true` | `true`, `false` | `languageDownloadSettingsProvider` | Yes (Gate UI) | `F-027` (Wave 3) |
| 27 | `camera.system_camera` | `bool` | `false` | `true`, `false` | `settingsProvider.systemCamera` | Later (No-op) | `F-067` (Wave 2) |
| 28 | `camera.camera_as_home` | `bool` | `false` | `true`, `false` | `settingsProvider.cameraAsHome` | Later (No-op) | `F-068` (Wave 2) |
| 29 | `camera.capture_sound` | `bool` | `true` | `true`, `false` | **Shared:** `settingsProvider`, `cameraSettingsProvider` | Yes (UI sync) | `F-069` (Wave 2) |
| 30 | `camera.volume_buttons_capture` | `bool` | `false` | `true`, `false` | `settingsProvider.volumeButtonsCapture` | Later (No-op) | `F-070` (Wave 2) |
| 31 | `camera.enable_system_gallery` | `bool` | `false` | `true`, `false` | `settingsProvider.enableSystemGallery` | Later (No-op) | `F-073` (Wave 2) |
| 32 | `camera.focus_sound` | `bool` | `true` | `true`, `false` | `cameraSettingsProvider.focusSound` | Later | Wave 2 (`camera`) |
| 33 | `camera.auto_crop` | `bool` | `true` | `true`, `false` | `cameraSettingsProvider.autoCrop` | Later | `F-017`, `F-018` (Wave 2) |
| 34 | `camera.image_rotation` | `enum` | `'auto'` | `auto`, `portrait`, `landscape` | `cameraSettingsProvider.imageRotation` | Later | `F-020` (Wave 2) |
| 35 | `camera.spirit_level` | `bool` | `true` | `true`, `false` | `cameraSettingsProvider.spiritLevel` | Yes (Overlay) | Effective now |
| 36 | `camera.auto_capture_seconds` | `int` | `2` | `{0, 1, 2, 3, 5}` | `cameraSettingsProvider.autoCaptureSeconds` | Later | Wave 2 (`camera`) |
| 37 | `camera.grid_enabled` | `bool` | `false` | `true`, `false` | `cameraSettingsProvider.gridEnabled` | Yes (Overlay) | Effective now |
| 38 | `camera.flash_mode` | `enum` | `'off'` | `off`, `on`, `auto` | `flashModeProvider` | Yes (Top bar) | `F-024` (Wave 2) |
| 39 | `backup.wifi_only` | `bool` | `true` | `true`, `false` | `backupSettingsProvider.wifiOnly` | Later | `F-050` (Wave 5) |
| 40 | `backup.frequency` | `enum` | `'weekly'` | `daily`, `weekly`, `monthly`, `manual_only` | `backupSettingsProvider.frequency` | Later | `F-050` (Wave 5) |
| 41 | `backup.cloud_sync_on` | `bool` | `false` | `true`, `false` | `settingsProvider.cloudSyncOn` | Later | `F-050` (Wave 5) |
| 42 | `local_backup.frequency` | `enum` | `'off'` | `off`, `daily`, `weekly`, `monthly` | `localBackupSettingsProvider.autoFrequency` | Later | `F-051` (Wave 5) |
| 43 | `local_backup.keep_count` | `int` | `5` | `{3, 5, 10}` | `localBackupSettingsProvider.keepCount` | Yes (Prune count) | `F-051` (Wave 5) |

### 1.2 `FIRST_RUN` Flags (`3` keys — persisted in `app_settings`, preserved on Reset)

| # | Key | Type | Default | Owner | Preserved on Reset? | Three-State Read Behavior (`F-006`) |
|---|---|---|---|---|---|---|
| 44 | `first_run.onboarding_done` | `bool` | `false` | `firstRunProvider` | **Yes** | Missing -> `false` (show Onboarding); Present -> stored value; Store read error -> log failure kind only and route `SplashScreen -> Home` via `firstRunReadFailedProvider` |
| 45 | `first_run.permissions_handled` | `bool` | `false` | `firstRunProvider` | **Yes** | Persisted across restarts |
| 46 | `first_run.sign_in_handled` | `bool` | `false` | `firstRunProvider` | **Yes** | Persisted across restarts |

*(Zero extra first-run keys e.g. no `firstRunCompletedAtMs`.)*

### 1.3 Excluded Classifications (Untouched by W1-6 & Reset Settings)

| Classification | Providers / Items | Planned Future Prompt |
|---|---|---|
| **`DATA`** | `savedEmailsProvider` (`List<SavedEmail>`), `savedSignaturesProvider`, `qrHistoryProvider`, `searchProvider.recentSearches`, `watermarkProvider`, `pageNumbersProvider`, `pageAnnotationsProvider`, `ocrLanguagesProvider` pack status, `localBackupsProvider` archive list, `ocrProvider` (`OcrResult`), `photoSizeProvider` custom presets | `F-053` (`saved_emails`), `F-039` (`signatures`), `F-048` (`qr_history`), `F-014` (`recent_searches`), `F-040`, `F-038`, `F-027`, `F-051`, `F-026`/`F-028`, `F-023` |
| **`ACCOUNT` / `SECURITY`** | `drawerUserProvider`, `signInProvider`, `accountUserProvider`, `isPremiumProvider`, `premiumPlanProvider`, `pinVaultProvider`, `appLockSettingsProvider` (`enabled`, `biometricEnabled`, `timeout`, `hideRecentPreview`), `lockStateProvider`, `sessionUnlockedDocumentsProvider`, `permissionsProvider` | `F-049` (Wave 5), `F-054` (Wave 6), `F-041`–`F-046` (Secure Storage / `local_auth`, Wave 5), `F-005` |
| **`SESSION`** | `selectionProvider`, `trashProvider` selection state, `homeTagFilterProvider`, `searchProvider.query`/`response`, `scanSessionProvider`, `reviewUiProvider`, `currentPageIndexProvider`, `viewerToolTierProvider`, `ocrPanelOpenProvider`, `savedDocumentsProvider`, `pdfViewerProvider`, `unlockedPdfIdsProvider`, `exportOptionsProvider`, `exportControllerProvider`, `toolJobControllerProvider`, `annotationEditorProvider`, `backupControllerProvider`, `restoreControllerProvider`, `deleteAccountControllerProvider`, `feedbackDraftProvider`, `pinSetupProvider`, `onboardingPageProvider`, `cameraModeProvider`, `idScanSidesProvider`, `bookScanTypeProvider`, `helpSearchProvider`, `connectionStatusProvider`, `offlineBannerDismissedProvider`, `storageTelemetryProvider`, `libraryFailureQueueProvider` | Ephemeral UI session state (never persisted) |
| **`DEBUG`** | `demoDataProvider`, `libraryUseDemoModeProvider`, `*PerFileDelayProvider`, `homeLoadingProvider`, `isMobileDataProvider`, `storageUseFixedDemoValuesProvider`, `storageInitialCacheMbProvider`, `disableStartupMaintenanceProvider`, `startupTempCleanupDelayProvider`, `initialLocationOverrideProvider`, `debugStatesEnabledProvider`, `searchDemo*`, `documentFixtureIdsProvider`, `qrScannerPayloadsProvider`, `textToPdfSampleProvider`, `*StepDurationProvider`, `deleteFailAtStepProvider` | Dev / UI Gallery / test overrides only |

---

## 2. Database Schema v2 & Additive Migration (`1 -> 2`)

- **New Table (`lib/core/database/tables/settings_table.dart`):**
  - SQLite table name: `app_settings`
  - `key`: `TEXT PRIMARY KEY`, `CHECK (length(key) BETWEEN 1 AND 64)` (plus `^[a-z0-9._]{1,64}$` key format validated strictly in `SettingsDao`, catalogue registry, and `NOT GLOB '*[^a-z0-9._]*'` in table CHECK if `drift_dev SchemaVerifier` exports & validates identically — otherwise dropped from DDL CHECK and enforced strictly in `SettingsDao` & catalogue per Amendment d).
  - `value`: `TEXT NOT NULL`, `CHECK (length(value) BETWEEN 0 AND 4096)`.
  - `updated_at_ms`: `INTEGER NOT NULL`.
- **Schema Bump & Migration Steps (`lib/core/database/app_database.dart`):**
  - `kAppSchemaVersion = 2`, `AppDatabase.schemaVersion => 2`.
  - `onUpgrade`: generated `stepByStep(from1To2: (Migrator m, Schema2 schema) async { await m.createTable(schema.appSettingsTable); })`. Never modifies or drops v1 tables (`folders`, `documents`, `pages`, `tags`, `document_tags`).
  - Tool commands: `dart run build_runner build`, `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`, `dart run drift_dev schema steps drift_schemas/ lib/core/database/schema_versions.dart`, `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`.
- **Downgrade & Rollback:** `DatabaseOpener._verifyVersionCompatibleReadOnly` checks `PRAGMA user_version > kAppSchemaVersion` (`2`). Note: once a user upgrades to a v2 build, an older v1 APK refuses to open the v2 database (`UnsupportedFailure`).

---

## 3. Architecture, Codec, Debounce & First-Frame Strategy

1. **`SettingsDao` (`lib/core/database/daos/settings_dao.dart`, `<= 200` lines):**
   - Methods: `get(key)`, `getMany(keys)`, `getAll()`, `watchAll()`, `set(key, value, nowMs)`, `setMany(changes, nowMs)` (single SQLite transaction), `remove(key)`, `removeMany(keys)` (single transaction), `removeAllExcept(preserveKeys)` (atomic Reset Settings).
   - Validates every key against `^[a-z0-9._]{1,64}$` and every value length `<= 4096`, throwing `AppException(AppFailure.invalidData(...))`. Zero string-built SQL. **Never logs setting values** (key names & counts only).
2. **`SettingsStore` (`lib/features/settings/domain/settings_store.dart`) & Implementations:**
   - Pure interface: `loadAll()`, `write(Map<String, String?> changes)`, `watch()`, plus `resetExcept(Set<String> preserveKeys)`.
   - `InMemorySettingsStore`: default in `settingsStoreProvider` so Demo mode (`libraryUseDemoModeProvider == true`) and un-overridden tests run 100% identically in memory.
   - `DatabaseSettingsStore` (`lib/features/settings/data/database_settings_store.dart`): shares `libraryWriteQueueProvider` (`SerialWriteQueue`), wraps `SettingsDao`, registered solely in `productionOverrides` and added to `_allowedDatabaseDataFiles` in `test/architecture_test.dart` (legacy allowlist remains `14`).
3. **Pure Codec & Catalogue Registry (`settings_keys.dart`, `settings_codec.dart`):**
   - Stable key-value enum maps next to each enum (`themeChoice`, `accentPreset`, `dateTimeFormat`, `scanQuality`, `colorFilter`, `pdfPageSize`, `pdfOrientation`, `pdfMargin`, `pdfQuality`, `imageRotation`, `flashMode`, `autoBackupFrequency`, `localAutoBackupFrequency`, `homeViewMode`, `sortOption`). Unknown/out-of-range/corrupt values silently fall back to typed defaults without throwing.
   - `home.show_favourites` reads as `false` whenever `home.show_tags` is `false` **without rewriting stored `home.show_favourites`** (Amendment g).
4. **First-Frame Load (`bootstrap.dart` -> `productionOverrides`):**
   - Before `runApp`, `bootstrap(AppEnvironment.prod)` opens the single production `AppDatabase` handle with a **1-second timeout**, reads only the 8 first-frame keys (`app.theme_choice`, `app.accent_preset`, `app.amoled`, `camera.camera_as_home`, `app.language`, `first_run.*`), and passes both the open DB handle (reused once by `appDatabaseProvider`, never opening a second DB) and initial settings map into `productionOverrides`.
   - If the timeout or open fails, logs failure kind only via `AppLogger.instance.w`, sets `firstRunReadFailed = true` (`SplashScreen` routes to Home, never trapping user in onboarding), and leaves DB opening lazily afterward. Cold-start overhead budget: `<= +15%` vs baseline `965 ms` (else falls back to lightweight read-only direct query of the 8 keys before lazy Drift open).
5. **Debounce, Flush & Error Rollback (`settings_coordinator.dart`):**
   - Toggle writes debounce `100 ms`; slider/text/frequency writes debounce `400 ms` via injectable scheduler. `AppLifecycleListener(onPause: ...)` in `DocScannerAppState` and container `onDispose` flush pending writes immediately. `Reset Settings` cancels pending debounced writes before calling `removeAllExcept(firstRunKeys)`. Failed writes revert in-memory provider state and enqueue `AppFailure` onto `libraryFailureQueueProvider`.

---

## 4. Invariants & Failure Matrix

| Scenario | Behavior & Guarantee |
|---|---|
| Missing `first_run.onboarding_done` | Treated as fresh install (`onboardingDone = false`) -> `SplashScreen -> Onboarding -> Permissions -> Sign-In -> Home` |
| Present `first_run.onboarding_done == true` | Subsequent launches -> `SplashScreen -> Home` |
| DB read error / 1s timeout at boot | `firstRunReadFailed = true`, failure kind logged once -> `SplashScreen -> Home` (never trapped in onboarding) |
| Unknown / corrupt / out-of-range stored value | Codec falls back cleanly to typed default; never crashes |
| Invalid key (`> 64`, uppercase, bad char) or value `> 4096` in `setMany` | `AppException(InvalidDataFailure)`, entire transaction rolls back, 0 keys mutated |
| Persistent write fails on `SerialWriteQueue` | Reverts setting state in-memory, logs failure code/count only, surfaces snackbar via `libraryFailureQueueProvider` |
| `Reset Settings` tapped | Cancels pending debounced writes, deletes all `SETTING` keys in 1 txn while preserving `first_run.*`, docs, folders, tags, trash, PIN/app-lock, and `DATA` (`savedEmails`, etc.), and resets providers live (theme switches back to `Light` immediately) |
| App force-stopped inside 100ms/400ms debounce window | Last un-flushed edit may be lost (documented handoff behavior; pause/dispose flushes before normal exit) |

---

## 5. Owner Decisions & Logic Notes for Later Prompts

1. **Key-value DB table (`app_settings`, v2):** Settings stored in Drift schema v2 without adding `shared_preferences`.
2. **Pre-first-frame theme/accent load (`1 s` timeout):** Dark/Ocean/AMOLED apply on frame 0 without Light-to-Dark flicker.
3. **Atomic Reset Settings scope:** Removes all `SETTING` keys only; never touches library tables, `first_run.*`, future `PIN`/app-lock, sign-in, premium, or `DATA`.
4. **Deferred behaviors:** `app.language` & `app.analytics_opt_in` are saved/restored cleanly with no side effects yet; `camera.system_camera` (`F-067`), `camera.camera_as_home` (`F-068`, **no-op on cold start in W1-6**), `document.auto_save_gallery` (`F-065`), `camera.enable_system_gallery` (`F-073`), `camera.volume_buttons_capture` (`F-070`), `home.date_time_format` (`F-059`), `document.name_format` (`F-063`), `document.scan_quality` & `document.default_color_filter` (`F-064`), `pdf.*` tools effect (`F-062`), and `backup.*`/`local_backup.*` (`F-050`/`F-051`) persist cleanly here and take effect in their target prompts.
5. **Corrupt values non-fatal + `camera.flash_mode` persistence note:** Unknown values fall back to defaults; `camera.flash_mode` persists `'off'|'on'|'auto'` across restarts (flagged for owner confirmation on whether Torch `'on'` should auto-reset vs persist).
6. **`ThemeChoice.light` default:** Fresh production installs and Reset default to `ThemeChoice.light` (`ThemeMode.light`) matching `SettingsScreen`'s `'Light'` label; Demo/un-overridden scopes follow Answer 1.
