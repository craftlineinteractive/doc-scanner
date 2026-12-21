# Design Spec: Private File Vault & Real Storage Measurement (`F-002` & partial `F-057`)

> **Scope:** App-private file vault (`lib/core/storage/`), pure POSIX relative path rules, atomic write/copy/delete engine, orphan detection & safeguarded sweeper, native Android free-space querying (`StatFs`), isolate-based vault telemetry, DAO path validation + two-step duplicate safety, and `STORAGE_SELFTEST` / `/dev/storage`. Library/Trash repositories, thumbnails, image filters, export, backups, and at-rest encryption remain out of scope.

---

## 1. Storage Layout & Relative Path Rules

All persistent files live strictly inside app-private support storage (`getApplicationSupportDirectory()/vault/`), never external storage:

| Relative Path / Area | Purpose | Rules / Constraints |
|---|---|---|
| `vault/.vault-v1` | Layout version marker | Plain text `'1'`; created lazily on first vault initialization |
| `vault/docs/<docId>/<pageId>_orig.<ext>` | Original page image | Immutable capture/import source; DB tracks `original_rel_path` |
| `vault/docs/<docId>/<pageId>_proc.<ext>` | Processed page image | Enhanced/cropped output; DB tracks `processed_rel_path` |
| `vault/thumbs/<docId>/<pageId>.jpg` | Page thumbnail (`.jpg` only) | Regenerable cache derivative; DB tracks `thumb_rel_path` |
| `vault/tmp/<16hex>.part` | In-flight atomic staging files | Short-lived; swept by startup temp cleanup after 24 hours |
| `vault/exports/` | Reserved for export pipeline | Created lazily by later export prompts |
| `vault/backups/` | Reserved for local `.dsbak` bundles | Created lazily by later backup prompts |
| `<app cache directory>/` | OS-clearable scratch & preview cache | `Clear cache` empties contents while preserving directory |

- **Identifiers & Extensions:** `<docId>` and `<pageId>` are strictly 32-character lowercase hex IDs (`IdGenerator`, 128 bits). `<ext>` for page images is allowlisted to `jpg`, `png`, or `webp` (`thumbs/` is strictly `jpg`). Filenames never contain user titles or text.
- **POSIX Relative Paths:** Every DB column (`original_rel_path`, `processed_rel_path`, `thumb_rel_path`) and Vault API stores/accepts POSIX relative strings under `vault/` (e.g., `docs/<docId>/<pageId>_orig.jpg`), including on Windows hosts. Zero backslashes, zero leading slashes, zero drive letters, max 240 chars, max 100 chars per segment.
- **Hostile Input Rejection (`path_validator.dart`):** `validateRelPath` rejects empty strings, `> 240` chars, `\`, leading `/`, Windows drive prefixes (`C:`), `.` or `..` segments, empty (`//`) segments, NUL & ASCII control chars, percent-encoded traversals (`%2e`, `%2f`, `%5c`), Unicode slash/dot lookalikes (`U+FF0F`, `U+FF3C`, `U+2024`, `U+2025`, `U+2044`, `U+2215`, `U+FE52`, `U+FF0E`, `U+3002`), trailing spaces/dots on segments, and segments `> 100` chars.

---

## 2. Vault API Rule & Atomicity Protocol

- **Single Entry Point (Encryption-Ready):** All reads, writes, copies, deletes, and listings for `vault/` go exclusively through `Vault` (enforced by `test/architecture_test.dart`). No feature or database code may construct `vault/` paths via strings, import `path_provider` (except `database_opener.dart`), or call `dart:io` `File` inside the vault. Future encryption (`F-046`) will wrap bytes/streams inside `Vault` without touching callers.
- **Keyed Serialization:** Concurrent writes targeting the same `relPath` are serialized via a pure-Dart per-path async FIFO queue (`VaultPathLocks`). Writes to distinct paths run in parallel.
- **Atomic Write Steps (`writeBytes`, `writeStream`):**
  1. Validate `relPath` via `validateRelPath` and `VaultLayout.parse`; reject invalid paths with `AppFailure.validation`.
  2. Enforce size bounds (`maxBytes`, default **64 MiB**; `expectedBytes` exact match when supplied). Reject oversized/mismatched inputs before finalizing with `AppFailure.validation`.
  3. Query `FreeSpaceSource.freeBytes()` and run `hasEnoughSpace(requiredBytes, freeBytes)` (50 MB reserve); throw `AppException(StorageFullFailure)` if insufficient. Unknown `null` free space permits the write and logs a single warning per run.
  4. Stream chunks into `vault/tmp/<16hex>.part` through `VaultFileOps`, counting bytes against `maxBytes`, then flush file buffers to OS page cache/storage.
  5. Ensure parent directory exists, then atomically `rename` the `.part` file onto the destination path (replacing any existing target on both POSIX and Windows).
  6. **Rollback & Durability:** On any error at steps 4–5, delete the `.part` file if present, leave the existing destination untouched, and map OS errors (`errno 28` / `112` → `StorageFullFailure`) through `failureFromError`. On a sudden power cut *before* `rename`, only an incomplete `.part` file remains in `vault/tmp/` and the prior target file is intact; because flush precedes `rename`, a completed rename exposes full flushed bytes (subject only to underlying filesystem metadata journaling).
- **Bulk Copy (`copyMany`):** Copies each source to a destination via staged temp/flush/rename (atomic per destination). If copying item $k$ fails, previously created destination files from items `0..k-1` are deleted before rethrowing.
- **Deletes (`delete`, `deleteMany`, `deleteDocumentDir`):** DB transactions commit **first**; physical file deletion runs afterward. Missing files count cleanly as `missing` (never errors). Empty parent subdirectories inside `docs/` and `thumbs/` are pruned after deletion, while top-level `vault/`, `docs/`, `thumbs/`, `tmp/`, `exports/`, and `backups/` roots are never removed.

---

## 3. Database Path Validation & Two-Step Duplicate Safety

- **`DocumentsDao.createWithPages`, `PagesDao.insertAll`, `PagesDao.updateProcessed`:** Every non-null `originalRelPath` and `processedRelPath` must validate and parse as `pageOriginal`/`pageProcessed` under `docs/`, and every non-null `thumbRelPath` as `pageThumb` under `thumbs/`. Invalid paths throw `AppException(InvalidDataFailure)`.
- **Closing the Duplicate Path-Sharing Hazard:** `DocumentsDao.duplicate` is removed and replaced with:
  1. `planDuplicate(sourceDocId)` — read-only lookup returning `DuplicatePlan` with unique `" (copy)"` / `" (copy N)"` title and ordered source `PageRow`s.
  2. Caller generates `newDocumentId` and per-page IDs, calls `Vault.copyMany(...)` to copy existing files to new distinct paths, then calls `commitDuplicate(plan, newDocumentId, pageCopies)`.
  3. Inside one transaction, `commitDuplicate` rejects invalid IDs, mismatched page counts, invalid new paths, **any new path matching any source path**, **any two pages sharing a path**, or active title clash—leaving the DB unchanged so the caller rolls back copied files via `Vault.deleteMany`.
- **Future v2 Schema Proposal:** A `v2` migration may optionally add partial `UNIQUE` indexes on `pages(original_rel_path)` / `processed_rel_path` / `thumb_rel_path` once multi-version workflows stabilize; omitted in `v1` to keep the schema untouched.

---

## 4. Orphan Detection, Sweeper Safeguards & Startup Maintenance

- **Trash Trap Protection:** `PagesDao.allReferencedRelPaths()` queries all non-null original, processed, and thumbnail paths across **all** `pages` rows (including documents with `deletedAtMs != null` in Trash). Trashed documents' files remain referenced until `TrashDao` permanently purges them.
- **Orphan & Dangling Rules (`vault_orphans.dart`):**
  - Only files parsed as `pageOriginal`, `pageProcessed`, or `pageThumb` under `docs/` and `thumbs/` are eligible. Symlinks and non-vault files are ignored/skipped.
  - `computeOrphans(onDisk, referenced, nowMs, graceMs = 3,600,000)` marks unreferenced files with `(nowMs - modifiedAtMs) >= 3,600,000` ms (`1` hour). One millisecond younger is preserved to avoid racing an in-flight DB insert.
  - `findDangling(referenced, onDiskPaths)` reports referenced paths missing from disk (detection only; never alters DB here).
- **Sweeper Safeguards (`VaultMaintenance.sweepOrphans`):**
  1. Defaults to `SweepMode.dryRun` (deletes nothing unless `SweepMode.delete` is requested).
  2. **Suspicious guard:** If `referenced` is empty while $\ge 20$ page files exist on disk, aborts with `SweepStatus.suspicious` and deletes nothing.
  3. **Batch cap:** Refuses to delete more than `200` files in a single pass unless `allowLarge: true`.
  4. **Race re-check:** Re-stats each candidate immediately before unlinking; skips if modified within the grace window or newly referenced.
  5. Re-validates each path as a page path via `VaultLayout.parse` and never unlinks a directory containing any referenced file.
- **Temp Cleanup & Startup Hook:** `cleanStaleTemp` deletes `vault/tmp/` entries with age $\ge 24$ hours, logs counts only, and never throws. `DocScannerApp` schedules it **once**, `10` seconds after the first frame via `startupTempCleanupDelayProvider` (set in `productionOverrides`, `null` in demo/widget tests to avoid pending test timers).

---

## 5. Free Space, Telemetry & Owner Decisions

- **Free Space & Kotlin Channel:** `MainActivity` registers `com.craftlineinteractive.docscanner/storage` (`getFreeBytes` → `StatFs(filesDir.absolutePath).availableBytes`). `MethodChannelFreeSpaceSource` maps `MissingPluginException` / `PlatformException` to `null`. `effectiveFreeMbProvider` (`Provider<double?>`) wraps `storageFreeMbProvider` (sentinel `< 0` → `null` in production while keeping existing `Notifier<double>` test subclasses compatible) so `null` unknown space never shows a low-storage banner or dialog.
- **Stats Isolate & Cache Telemetry:** `VaultStats.measure()` walks vault areas (`docs`, `thumbs`, `tmp`, `exports`, `backups`) and cache dir in `Isolate.run` without following symlinks under a `5s` budget (`isPartial` on timeout). `StorageController.clearCache()` invokes `VaultMaintenance.clearCache()` in production and preserves numbers on failure.
- **Owner Decisions Recorded Here:**
  - `android:allowBackup="false"` and `res/xml/data_extraction_rules.xml` (`android:dataExtractionRules`) exclude all app data/DB/vault files from cloud backup and device-to-device transfer (`targetSdk 36`); phone migration uses Google Drive backup.
  - Database recovery UX and locked-document encryption (`F-046`) remain deferred to their respective waves; keeping all vault I/O inside `Vault` prepares cleanly for encryption.
- **Logic Notes for Later Prompts:** Wire `DocumentsDao.planDuplicate` → `Vault.copyMany` → `commitDuplicate` in `LibraryStore`/`DocumentsRepository`; wire `Vault.deleteMany` after Trash purge commits; schedule periodic `sweepOrphans` safely after repository wiring lands; surface dangling-reference recovery UI in a dedicated prompt.
