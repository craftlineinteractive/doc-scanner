# Design Spec: Persistent Tags, Favourites Verification & Real Trash (`F-011`, `F-012`, `F-013`)

> **Scope:** SQLite-backed tags (`PersistentTagsRepository` -> `DatabaseTagsRepository`), real `document_tags` streaming and transactional duplicate/merge link copying (`DatabaseLibraryRepository` / `DatabaseLibraryOps`), `F-012` Favourites end-to-end verification, shared FIFO `SerialWriteQueue` serialization, real Trash (`PersistentTrashRepository` -> `DatabaseTrashRepository`) with DB-first/Vault-second permanent deletion, 30-day foreground purge (`TrashPurgeScheduler`), extended `/dev/library` & `LIBRARY_SELFTEST`, and dev-only `ageTrashForDev`. Zero schema changes (v1 untouched), zero layout/colour changes (except the production-only folder/multi-select permanent delete confirmation copy), and zero edits to `mockups/` or `lib/dev/fixtures/`.

---

## 1. Current Design vs Target Design

### Current State (End of W1-4 / UI v2)
- **Tags:** `tagsRepositoryProvider` defaults to `InMemoryTagsRepository` (`TagsRepository`), `TagsStoreNotifier` holds tags only in memory with `createTag`/`renameTag`/`recolorTag`/`updateTag`/`deleteTag`/`undoDeleteTag`, and `DatabaseLibraryRepository` stores per-document tag sets in an ephemeral `_sessionDocTags` map (lost on restart; duplicate & merge do not copy tags).
- **Favourites (`F-012`):** `DatabaseLibraryRepository.toggleFavourite` already writes `documents.isFavorite` via `DocumentsDao.setFavourite`, updating `watchDocuments()`, Home strip, `FavouritesScreen`, and `FolderDetailScreen` live; end-to-end production restart & Undo verification remains to be locked down by tests.
- **Trash (`F-013`):** `TrashNotifier` reads `DatabaseTrashBridge` (`trash_bridge.dart`) for live soft-deleted listing & safe restore, while `Delete forever` and `Empty trash` call `showStubNotice` (`isPersistent == true`) and never hard-delete DB rows or unlink Vault files. `TrashDao.deletePermanently` and `emptyTrash` lack active-row refusal, de-duplicated paths, 100-doc purge cap, and `maxKnownTimestampMs()` clock guard.

### Target Design & File Boundaries
- **Demo Fixture Preservation (Amendment a):** `TagsRepository` and `TrashRepository` retain their existing methods untouched so `DemoTagsRepository` and `DemoTrashRepository` inside read-only `lib/dev/fixtures/` compile unchanged. Persistent interfaces **extend** them:
  - `PersistentTagsRepository extends TagsRepository` (`lib/features/tags/domain/persistent_tags_repository.dart`) -> implemented by `InMemoryTagsStoreRepository` & `DatabaseTagsRepository`.
  - `PersistentTrashRepository extends TrashRepository` (`lib/features/trash/domain/trash_repository.dart`, replacing `TrashBridge` & `DatabaseTrashBridge`) -> implemented by `InMemoryPersistentTrashRepository` & `DatabaseTrashRepository`.
- **Single Shared FIFO Queue (Amendment b):** `SerialWriteQueue` (`lib/core/utils/serial_write_queue.dart`) provided once via `libraryWriteQueueProvider` in `productionOverrides` serializes every DB/Vault write across `DatabaseLibraryRepository`, `DatabaseTagsRepository`, `DatabaseTrashRepository`, and each batch of `TrashPurgeScheduler`. Every task enforces an injectable timeout (default `60s`); timeouts or exceptions log once by `op` kind only (`AppLogger`) and never stall subsequent queued tasks.
- **Live Document `tagIds` Stream:** `DatabaseLibraryRepository` removes `_sessionDocTags` completely, combines `_db.documentsDao.watchActive()` with `_db.tagsDao.watchAllLinks()` (rebuilding the grouped `Map<String, Set<String>>` only when links change, coalesced cleanly by `LibraryStoreNotifier`), and hydrates `tagIds` in `listDocuments`/`getDocument`.

---

## 2. Data Flows

### 2.1 Tags (`TagsDao` + `DatabaseTagsRepository` + `TagsStoreNotifier`)
1. **Create Tag (`createWithLimit`, max 30):** Sync domain `validateTagName` + snapshot check -> optimistic UI + FIFO enqueue -> inside 1 SQLite transaction verifies `COUNT(tags) < 30` and `nameKey` uniqueness (`normalizeNameKey`). Pre-allocated 32-hex ID lets `TagPickerSheet`'s `"Create 'X'"` + immediate `Apply` execute sequentially on `SerialWriteQueue` without foreign-key misses. Stale-snapshot limit violation throws `ValidationFailure('You can create up to 30 tags')`, reverts UI, and surfaces once via `libraryFailureQueueProvider`.
2. **Rename / Recolor / Update:** `validateTagName` -> optimistic UI + FIFO enqueue -> transactional `nameKey` clash check (`duplicateName` -> `'A tag with this name already exists'`).
3. **Delete & Single-Step Undo:** `TagsDao.deleteTagReturningDocs(tagId)` collects linked doc IDs and deletes `tags` row inside 1 transaction (`document_tags` cascades). Clears active `homeTagFilterProvider` if deleted. `undoDeleteTag()` invokes `TagsDao.restoreTag(...)` inside 1 transaction re-inserting the tag with its **original `id`** and original `createdAtMs`, relinking only documents that **still exist** (`documents` query) and hold `< 10` tags.
4. **Assign / Replace (`applyChoicesWithLimit`, max 10):** Sync `applyTagSelection` pre-check returns error immediately if snapshot violates 10-tag cap -> optimistic UI + FIFO enqueue -> inside 1 SQLite transaction reads current links for each target doc, checks adding links never exceeds `10` (counting idempotent already-present tags safely); if ANY doc would exceed `10`, modifies zero rows, throws `ValidationFailure('A document can have up to 10 tags')`, reverts optimistic state, and notifies via app snackbar. Undo applies the previous per-doc tag sets via the same transaction-safe path.
5. **Active Counts:** `TagsDao.listWithCounts()` & `watchListWithCounts()` join `tags -> document_tags -> documents` filtering `documents.deleted_at_ms IS NULL`. Trashed documents retain their links cleanly while excluded from counts.

### 2.2 Duplicate, Merge & Favourites
- **Duplicate:** Inside existing `DocumentsDao.commitDuplicate` transaction (`copyTags: true`), copies up to `10` tag links from `plan.sourceDocId` ordered by `(tags.created_at_ms ASC, tags.id ASC)` directly to `newDocumentId`. Transaction rollback automatically reverts doc, pages, and tag links together.
- **Merge:** Inside existing `DocumentsDao.createWithPages` transaction (`unionTagSourceDocIds`), queries `SELECT DISTINCT t.id ... WHERE dt.document_id IN (...) ORDER BY t.created_at_ms ASC, t.id ASC LIMIT 10` and inserts links in the same transaction.
- **Favourites (`F-012`):** `DocumentsDao.setFavourite` persists `isFavorite` and `modifiedAtMs`; stream updates Home, Home favourites strip, `FavouritesScreen`, and `FolderDetailScreen` live; `FavouritesScreen` snackbar `"Undo"` toggles back cleanly.

### 2.3 Real Trash Permanent Delete & Purge (`TrashDao` + `DatabaseTrashRepository` + `TrashPurgeScheduler`)
1. **Strict Active-Row Refusal (`Answer 2`):** `hardDeleteDocuments(ids)` and `hardDeleteFolders(ids)` check **all** requested IDs inside 1 transaction first. If any requested ID is active (`deletedAtMs IS NULL`) or not in trash, both return `HardDeleteRefused` and modify **0** rows.
2. **DB-First, Vault-Second Order (`Decision 1`, `Amendment g`):**
   - Step A (FIFO-queued transaction): `hardDeleteDocuments`, `hardDeleteFolders` (also hard-deleting soft-deleted docs where `deletedWithFolderId == folderId`), or `emptyTrashAll` deletes DB rows (`pages` and `document_tags` cascade) and collects de-duplicated exact relative file paths (`originalRelPath`, non-null `processedRelPath`, non-null `thumbRelPath`) belonging **only to pages of rows deleted in that call** (never deleting by folder pattern).
   - Step B (post-commit, outside DB txn): deletes only those returned relative paths via `Vault.deleteMany(...)` + `deleteDocumentDir` for removed docs' empty directories. File deletion failures increment counts logged once without retries (`{deletedDocs, deletedFolders, deletedFiles, missingFiles, failedFiles}`) and never raise an error to the user (remaining files become orphans for future cleanup).
3. **Production-Only Confirmation Strings (`Answer 3`, Demo Unchanged):**
   - Single trashed folder (`0` docs): `"This empty folder will be permanently deleted. This can't be undone."`
   - Single trashed folder (`1` doc): `"This folder and its 1 document will be permanently deleted. This can't be undone."`
   - Single trashed folder (`N` docs): `"This folder and its $n documents will be permanently deleted. This can't be undone."`
   - Multi-select (`sum = selectedDocs + selectedFolders + nestedFolderDocs`): `"This item will be permanently deleted. This can't be undone."` (`sum == 1`) or `"These $sum items will be permanently deleted. This can't be undone."` (`sum > 1`).

---

## 3. Purge Safety Rules & Triggers (`Step 3.8`, `Amendments c, d, e`)

- **Boundary (`Rule d`):** `nowMs - deletedAtMs >= retentionDays * 86,400,000` (with `retentionDays = 30`); `1 ms` less does not expire. Expired items not yet purged display `"0 days left"`.
- **Future `deletedAtMs` (`Rule c`):** Any row with `deletedAtMs > nowMs` never satisfies `deletedAtMs <= cutoffMs` and is never purged.
- **Backward Clock Guard (`Rule b`, `Amendment e`):** Before running any batch, `TrashPurgeScheduler` reads `TrashDao.maxKnownTimestampMs()` (max over `createdAtMs`, `modifiedAtMs`, `deletedAtMs`, `lastOpenedAtMs` on docs/folders and `createdAtMs` on pages/tags; `0` if empty). If `nowMs < maxKnownTimestampMs()`, it logs **one** warning per run (`reason: clock_behind`, zero PII) and skips without deleting anything. **Safe direction:** skipping protects user trash against transient clock resets; protecting against malicious/accidental *forward* clock jumps requires the monotonic uptime clock (`F-042`, tracked in `RELEASE_BLOCKERS.md`).
- **Batch Cap & Queue Yield (`Rules a, e, f, g`):** Capped at `100` documents per purge run, executing in batches of `25` through `SerialWriteQueue` with `await Future<void>.delayed(Duration.zero)` between batches so waiting user actions (`Restore`, `Merge`, `Duplicate`, `AssignTags`) run next in FIFO order. Remaining expired count is logged (`remaining`). Expired empty folders (`deletedAtMs <= cutoffMs` with zero referencing `documents`) purge only after their docs are gone. Idempotent and kill-safe at any step.
- **Triggers & Deduplication (`Amendment c, d`):**
  1. Startup ~`10s` after first frame (`DocScannerApp`, reusing `disableStartupMaintenanceProvider` & `startupTempCleanupDelayProvider` — disabled in demo & widget tests).
  2. Foreground resume (`AppLifecycleListener(onResume: ...)` owned and disposed in `DocScannerAppState.dispose()`): triggers only if last run was `> 6 hours` ago (in-memory clock).
  3. Opening `TrashScreen` (`initState` post-frame when persistent).
  - **De-duplication:** Skips if a purge run is already in progress OR `nowMs - lastStartedAtMs < 60,000` (`60s`, injectable clock). Demo mode never schedules or executes purges.

---

## 4. Invariants (`13`) & Failure/Rollback Table

### All 13 Checked Invariants (`runLibraryInvariants` + 400-Op Random Suite)
1–6. Original library & vault invariants (no outside-grace orphans, no dangling `pages` files, `pageCount`/`sizeBytes` parity, folder `itemCount` parity, folder cascade trash integrity, scoped active name uniqueness).
7. Referential integrity: every `document_tags` row references an existing `tags` row and existing `documents` row.
8. Per-document tag limit: every document holds `<= 10` tags.
9. Library tag limit: total `tags` rows `<= 30`.
10. Active tag counts: every tag's aggregate count equals active (`deletedAtMs IS NULL`) documents carrying that tag.
11. Trash byte parity: Trash MB equals `SUM(sizeBytes) / (1024 * 1024)` over trashed documents.
12. Complete trashed files: every trashed document has its `originalRelPath` and non-null `processedRelPath` on disk.
13. Hard-delete cleanup: zero files remain in Vault outside grace window for hard-deleted documents.

### Failure & Rollback Matrix
| Failure Case | Response & Guarantee |
|---|---|
| Stale snapshot exceeds 30 tags or 10 tags/doc | Transaction rejects with typed failure (`'You can create up to 30 tags'` / `'A document can have up to 10 tags'`), DB unchanged, UI reverts optimistic update, app snackbar displays message |
| `hardDeleteDocuments` / `hardDeleteFolders` receives active or missing ID | Returns `HardDeleteRefused`, 0 rows deleted, 0 files touched |
| Post-commit `Vault.deleteMany` file unlink error | DB remains cleanly deleted, count-only warning logged, 0 retries, UI succeeds (orphan swept later) |
| App force-stopped between DB commit and file unlink | Zero DB rows without files; leftover files become orphans detected by `sweepOrphans` dry run |
| `TrashPurgeScheduler` clock behind `maxKnownTimestampMs` | 1 warning logged, 0 rows deleted, 0 files deleted |
| Queued task throws or hits `60s` timeout | Error/timeout surfaced to caller + logged by op kind; queue advances cleanly to next task (`0` blockage) |

---

## 5. Owner Decisions (`Step 0.5`) & Deferred Logic Notes

- Recorded in `docs/LOGIC_PHASE_HANDOFF.md`: (1) DB first, Vault second; (2) deleting a trashed folder forever deletes its `deletedWithFolderId` documents; (3) foreground/startup/open purge triggers (`WorkManager` background scheduling deferred); (4) purge safety rules above; (5) duplicate copies tags & merge takes deterministic `<= 10` union; (6) orphan sweeper stays unscheduled until scan save flow exists; (7) deleting a locked document will require PIN verification once locking is real; (8) forward clock jumps can expire trash early until monotonic clock (`F-042`, release blocker).
- Dev tooling (`lib/core/database/daos/trash_dev_aging.dart`, `lib/dev/library/`): `ageTrashForDev` is import-guarded in `test/architecture_test.dart` (`lib/dev/` & `test/` only) and asserts `!kReleaseMode`.
