# Design Spec: Real Library, Documents, Folders & Pages (`F-008`, `F-010`, `F-016`, partial `F-009`/`F-012`/`F-015`)

> **Scope:** Back `libraryStoreProvider` with SQLite (`AppDatabase` DAOs) and `Vault` via `LibraryRepository` / `DatabaseLibraryRepository`, preserve 100% identical demo & gallery behavior (`InMemoryLibraryRepository`, `lib/dev/fixtures/` untouched), provide honest async progress/cancellation for Duplicate & Merge, real DB storage totals, safe Trash interim, live Drift streams, `/dev/library` (`dead5eed` seed prefix), and `LIBRARY_SELFTEST`. Persistent tags, Trash 30-day purge, thumbnails, image filters, camera capture, import pickers, export, FTS5 search, settings persistence, backup, and encryption remain out of scope.

---

## 1. Current State, Target State & Layer Architecture

### Current State (Verified)
- UI screens (`HomeScreen`, `FolderDetailScreen`, `FavouritesScreen`, `AllDocumentsScreen`, `HomeTagsRow`, `LibraryDocumentDetailsSheet`, `DocumentOptionsSheet`, `MergeDialog`, `MoveToFolderSheet`, `SelectionMoreSheet`, `ManageTagsScreen`, `TagPickerSheet`, `SearchResultsView`, `PageManagerScreen`, `SavedDocumentViewerScreen`) read `libraryStoreProvider` (`LibraryStoreNotifier`), an in-memory `Notifier<LibraryState>` seeded from `homeRepositoryProvider` + `tagsRepositoryProvider`.
- Deleting docs/folders pushes `TrashItem`s directly into in-memory `trashProvider`; restoring pushes them back.
- Date labels format against fixed `ScanDocument.mockToday` (`2026-11-04`). Demo scope injects `demoOverrides()` (`lib/dev/fixtures/`), while production starts empty.

### Target State & File Inventory
- **Domain (`lib/features/home/domain/`):**
  - `library_types.dart`: `LibraryPageInput`, `LibraryPageRecord`, `CancellationToken`, `LibraryMutationOutcome`, `LibraryUndoRecord`, `LibraryFailureException`.
  - `library_repository.dart`: pure `abstract class LibraryRepository` + `bool get runsHeavyOpsAsync`.
- **Utils / Core Models (`lib/core/`):**
  - `utils/clock_provider.dart`: `clockProvider` (`DateTime Function()`, defaults to `DateTime.now`; pinned to `DateTime(2026, 11, 4, 12, 0)` only in `DemoRootScope` when demo is active and in `demoTestScope` / `test_container.dart`).
  - `models/scan_document.dart`: optional nullable `createdAt`, `lastOpenedAt`, `syncedAt`, `sizeBytesExact` + future clock-skew clamp and `<1d` (`Today`) handling.
  - `theme/folder_style_tokens.dart`: `keyForIcon(IconData)` / `iconForKey(String)` serialization helpers.
- **Data (`lib/features/home/data/`, `lib/features/trash/data/`):**
  - `in_memory_library_repository.dart`: `InMemoryLibraryRepository` (`runsHeavyOpsAsync = false`), keeping existing synchronous in-memory, undo, lock-flag, and Trash-link behavior unchanged.
  - `database_library_repository.dart`: `DatabaseLibraryRepository` (`runsHeavyOpsAsync = true`), validating 32-hex IDs (`VaultLayout.isValidHexId`), mapping DAO results to exact `NameValidator` messages, watching Drift streams, maintaining an in-memory session-only tag overlay keyed by `documentId`, and implementing single-retry on SQLite busy/locked (`code 5` / `6`).
  - `database_library_ops.dart`: atomic Duplicate & Merge orchestration with `Vault.copyMany` / per-file cancellable copy + missing-thumbnail tolerance + `perFileDelay` (default `Duration.zero`, dev kill-test only) + rollback.
  - `lib/features/trash/data/database_trash_bridge.dart`: production Trash DB stream/restore bridge.
- **Application (`lib/features/home/application/`, `lib/app/providers/`):**
  - `home_providers.dart`: selects `InMemoryLibraryRepository` when `demoDataProvider` is true (or when `productionLibraryRepositoryProvider == null` in bare empty unit tests), and `DatabaseLibraryRepository` in production/empty app without duplicating `ProviderScope` overrides in `DemoRootScope`.
  - `library_store.dart`: retains existing synchronous public signatures for lightweight mutations (validating synchronously with `NameValidator` before enqueuing onto a strict FIFO async queue, reconciling on stream emission, reverting + exposing `libraryFailureProvider` on error); exposes `Future`-returning heavy ops (`duplicateDocumentsAsync`, `mergeDocumentsAsync`) used when `runsHeavyOpsAsync == true`; tracks `LibraryState.isLoading` until both streams emit; coalesces watch bursts via an injectable scheduler; cancels all stream subscriptions and scheduler timers in `ref.onDispose`.
  - `production_overrides.dart`: registers `productionLibraryRepositoryProvider` (`DatabaseLibraryRepository`) and `productionTrashBridgeProvider` (`DatabaseTrashBridge`).
  - Root `MaterialApp` builder (`lib/app/app.dart`): **single** app-level consume-once `ref.listen<AppFailure?>(libraryFailureProvider, ...)` using a root `ScaffoldMessengerKey` so stacked screens (`Home` + `FolderDetailScreen`) never emit duplicate snackbars.
- **Architecture Rule (`test/architecture_test.dart`):**
  - Only explicitly listed `database_*.dart` files under `lib/features/*/data/` (`lib/features/home/data/database_library_repository.dart`, `lib/features/home/data/database_library_ops.dart`, `lib/features/trash/data/database_trash_bridge.dart`) may import DAOs, `AppDatabase`, and `Vault`. Stale entries fail CI. Legacy allowlist size must not grow (`<= 14`).

---

## 2. Operations, Data Flows & Screen Justifications

### Screen Edits Allowed & Justified (Zero Demo Pixel Changes)
1. `lib/app/app.dart`: root `ScaffoldMessengerKey` + single app-level consume-once listener for `libraryFailureProvider` (prevents duplicate snackbars across stacked routes).
2. `lib/features/home/presentation/screens/home_screen.dart` & folder/list empty views (`home_screen.dart`, `folder_detail_screen.dart`, `favourites_screen.dart`, `all_documents_screen.dart`): while `library.isLoading` is true (before first emission of both streams in production), `HomeScreen` renders existing `HomeSkeleton`, and list screens suppress empty states.
3. `lib/features/home/presentation/dialogs/merge_dialog.dart`, `lib/features/home/presentation/sheets/document_options_sheet.dart`, `lib/features/home/presentation/sheets/selection_more_sheet.dart`:
   - When `runsHeavyOpsAsync == true`: `MergeDialog` and Duplicate await `mergeDocumentsAsync` / `duplicateDocumentsAsync`, present the existing `JobProgressDialog` (`"Merging documents..."` / `"Duplicating..."`) with Cancel wired to `CancellationToken`, and show the success snackbar **only after commit** (no success toast on error/cancel).
   - **Lock Flag Honesty (Security Amendment E):** When `runsHeavyOpsAsync == true` (database backed), tapping `"Lock document"` / `"Unlock document"` in `DocumentOptionsSheet` and `"Lock"` / `"Unlock"` in `SelectionMoreSheet` shows `showStubNotice` (`"Document locking is coming later"`) and leaves `isLocked` untouched (because `PinVault` is still in-memory only). `setLocked` remains implemented on `LibraryRepository` and covered by contract tests; Demo mode is unchanged.
4. Date-formatting call sites (Amendment D): `scan_document.dart`, `document_details.dart`, `home_documents_section.dart`, `folder_documents_slivers.dart`, `document_details_sheet.dart`, `search_engine.dart`, `search_empty_hub.dart`, `search_result_card.dart`, `search_providers.dart` pass `ref.watch(clockProvider)()`.

### Data Flows & Rollback
1. **Folders (`create`, `rename`, `restyle`, `softDelete`, `restore`):**
   - Light UI validates via `NameValidator` synchronously -> `createFolder` allocates `32-hex` ID synchronously and updates optimistic `LibraryState`, then enqueues DB insert onto FIFO queue so subsequent same-frame `moveDocuments(..., created.id)` runs sequentially afterward. DB duplicate errors map to `"A folder with this name already exists"`.
   - `softDelete`: calls `FoldersDao.softDelete(folderId)` -> atomically sets `deletedAtMs` on folder + `deletedAtMs` + `deletedWithFolderId` on child docs in 1 txn; files remain referenced in Vault (`PagesDao.allReferencedRelPaths`).
2. **Documents (`list`, `watch`, `get`, `rename`, `move`, `favourite`, `lock`, `markOpened`, `softDelete` + `undoLast`, `createDocumentFromPageFiles`):**
   - Active queries use `DocumentsDao.listActive`/`watchActive` with all 6 `SortOption`s and optional `limit`/`offset`.
   - `move`: maps `MoveDocumentsOutcome.skippedClashIds` cleanly without partial failure.
   - `createDocumentFromPageFiles(title, folderId, pageInputs)`: validates existing vault files (if non-empty) + `DbWriteDuplicateName` -> `"A document with this name already exists in this folder"`, inserts document + all pages in one DB transaction (`pageCount`, `sizeBytes` cached = sum of `original + processed` page sizes, excluding regenerable thumbnails).
3. **Duplicate (Two-Step Atomic Copy + Commit):**
   - `planDuplicate(docId)` -> check `originalRelPath` and every non-null `processedRelPath` exist in Vault (if missing, log count only and fail `AppFailure.notFound()`; **missing `thumbRelPath` is ignored -> `thumbRelPath = null` in copy**).
   - Allocate `newDocId` + per-page `newPageId` -> generate distinct `VaultLayout` paths -> copy files incrementally checking `CancellationToken` between files & `50 MB` free-space reserve.
   - On any copy error/cancel/space failure -> `Vault.deleteMany(copiedPaths)` and rethrow typed `AppException`.
   - Commit via `commitDuplicate(plan, newDocId, pageCopies)` (1 SQLite txn, 1 retry on busy). If commit fails -> `Vault.deleteMany(copiedPaths)` and throw typed failure.
4. **Merge (`orderedIds`, `name`, `keepOriginals`, `CancellationToken`):**
   - Validate `name` and active root clash (`"A document with this name already exists in this folder"`), load source docs & ordered pages -> verify every source `originalRelPath` and non-null `processedRelPath` exists on disk (log count only on missing; ignore missing `thumbRelPath` by omitting it on copied page).
   - Allocate `newDocId` and new per-page IDs (`pageIndex = 0..N-1`).
   - Incrementally copy page files (checking `CancellationToken` and optional dev `perFileDelay` between files). On failure/cancel -> `Vault.deleteMany(copiedSoFar)` and write nothing to DB.
   - Commit new doc + pages in 1 DB transaction (`DocumentsDao.createWithPages`, 1 retry on busy). If txn fails -> `Vault.deleteMany(copiedPaths)` and rethrow.
   - If `!keepOriginals`: run 2nd txn `_trashDao.softDeleteDocuments(orderedIds)`. Never permanently deletes originals.
5. **Empty-App Camera Placeholder (`F-022` interim):**
   - When demo data is off, `ScanSessionNotifier.capturePlaceholderPage()` stays strictly in memory and creates zero DB rows and zero Vault files (tracked in `RELEASE_BLOCKERS.md`).

---

## 3. Trash Interim, Storage Totals & Tags Session Overlay

- **Trash Interim (`B1`–`B2`):**
  - Production `TrashNotifier` reads `TrashDao.watchTrashed()` (single source of truth — `LibraryStoreNotifier` never pushes duplicate `TrashItem`s when `runsHeavyOpsAsync == true`).
  - `daysLeft` is `(30 - elapsedDays).clamp(0, 30)`; items `> 30` days show `"0 days left"` and are **never deleted** in this prompt.
  - Safe Restore (`restore`, `restoreAll`, `undoRestore`): folder restore calls `FoldersDao.restore`; if `FolderRestoreConflict`, aborts with message `"A folder with this name already exists. Rename or delete it first."` Document restore maps `TrashRestoreOutcome.restoredToRootIds` to show `"Original folder no longer exists. Restored to Home."`
  - **Delete forever / Empty trash in production:** disabled safely via `showStubNotice(context, StubKind.other, ...)` (`"... is coming later"`); zero DB deletes or file unlinks occur.
- **Storage Totals (`B3`):**
  - In production (`!storageUseFixedDemoValuesProvider`):
    - `Documents` MB = `SUM(size_bytes)` of active documents (`deletedAtMs IS NULL`) via DB stream.
    - `Trash` MB = `SUM(size_bytes)` of trashed documents (`deletedAtMs IS NOT NULL`) via DB stream (replacing the mock `pageCount * 0.35` formula).
  - Byte definition: `pages.sizeBytes` and `documents.sizeBytes` = bytes of `original + processed` page files (thumbnails excluded as regenerable).
- **Tags Session Overlay (`F`):**
  - Tag assignments on DB-backed docs live only in an in-memory `Map<String, Set<String>>` inside `DatabaseLibraryRepository` (lost on restart; deleted doc cleanup prunes its entry so tag counts never break).

---

## 4. Invariants & Failure Table

### Invariants Checked in Tests & `/dev/library`
1. **No post-op orphan files:** Every Vault file outside 1h grace window matches an existing `pages` row after any completed operation.
2. **No dangling page rows:** Every `pages` row's `originalRelPath` and non-null `processedRelPath` exists on disk.
3. **Cached total parity:** For every doc, `documents.pageCount == pages.count` and `documents.sizeBytes == SUM(pages.sizeBytes)` (`original + processed` file lengths, thumbnails excluded).
4. **Folder count parity:** For every active folder, listed `itemCount == COUNT(active docs in folder)`.
5. **Cascade soft-delete integrity:** Deleting a folder keeps child docs in `documents` with non-null `deletedAtMs` and `deletedWithFolderId == folderId`.
6. **Scoped name uniqueness:** Active folder `nameKey`s are unique; active doc `titleKey`s are unique per `(folderId)` scope (including `NULL` root).

### Failure & Rollback Matrix
| Failure | Trigger Point | Rollback & State Guarantee | Mapped `AppFailure` |
|---|---|---|---|
| Disk full (`StorageFullFailure`) | `Vault.copyFile` / `writeBytes` | Prior copies in batch deleted; DB untouched | `storageFull` |
| Missing original / processed source file | Pre-copy validation on Dup/Merge | Zero copies created; DB untouched; count-only log | `notFound` |
| Missing thumbnail file | Pre-copy validation on Dup/Merge | **Ignored cleanly** (`thumbRelPath = null` on copy) | None (succeeds) |
| Duplicate name conflict | Pre-check or DB constraint | Sync error on UI (`NameValidator`) or copy rollback | `validation` |
| Cancelled mid-copy | `CancellationToken` between files | Prior copies deleted; DB untouched | `cancelled` |
| DB commit failure | `commitDuplicate` / `createWithPages` | All new Vault copies unlinked; DB rolled back | `failureFromError` |
| App killed mid-copy | OS `force-stop` during copy loop | DB untouched; leftover files only orphans after 1h | N/A |
| Locked DB (`SQLITE_BUSY`/`LOCKED`) | Transient write contention | Retries once after `40 ms`; fails typed if still busy | `storageUnavailable` / `unknown` |

---

## 5. Dev Tools (`G1`–`G4`) & Logic Notes (`H`)

- **`/dev/library` (`LibraryDevScreen`) & `LIBRARY_SELFTEST`:**
  - Seeded IDs start with fixed 8-char prefix `dead5eed` + 24 random hex chars (`VaultLayout.isValidHexId == true`), generated through injectable `IdGenerator`. `"Wipe seeded data"` hard-deletes ONLY rows whose `id LIKE 'dead5eed%'` and unlinks their files via `Vault.deleteMany`. Seeding batches at most `100` docs per DB transaction and prints elapsed ms.
  - `"Start slow 3-doc merge (kill-test)"` uses `perFileDelay` (dev constructor parameter, default `Duration.zero`).
  - `LIBRARY_SELFTEST` runs against a temporary SQLite file and temporary vault dir under the cache directory, then deletes both cleanly after printing `LIBRARY_SELFTEST PASS docs=<n>`.
- **Logic Notes for Later Prompts:**
  - **Full-list streams vs Paging (`H`):** Watching the full active list scales cleanly up to a few thousand documents; paginated query providers (`DocListQuery(limit, offset)`) should replace full-list watches when document volume grows.
  - **Next milestones:** Wire `F-041` PIN persistence + `F-046` encryption before re-enabling lock flags on DB docs; persist `tags` (`F-011`) and `Trash` purge/permanent deletion (`F-013`); replace camera placeholder (`capturePlaceholderPage`) with real scan/thumbnail pipeline (`F-017`–`F-022`).
