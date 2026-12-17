# Design Spec: Local Database Foundation (`F-001`)

> **Scope:** Schema v1, connection/migration tooling, downgrade protection, failure mapping, file quarantine, and atomic transactional DAOs in `lib/core/database/`. Repositories, UI wiring, file vault operations, FTS search, and at-rest encryption are deferred to later prompts.

---

## 1. Core Conventions & Storage Rules

- **Private Location:** Opened inside app-private storage (`getApplicationSupportDirectory()/db/doc_scanner.sqlite` via `path_provider` + `DatabaseOpener`). Never placed in external or user-visible storage.
- **Primary Keys (`id`):** `TEXT` (`32` lowercase hex characters = `128` random bits from `Random.secure()` via `lib/core/utils/id_generator.dart`, injectable `Random` for deterministic tests).
- **Timestamps:** `INTEGER` UTC milliseconds since epoch (`...AtMs`). Domain `DateTime` mapping stays in repositories. DAOs receive `nowMs` from an injected `int Function()` clock (`clockProvider` wrapper), never calling `DateTime.now()`.
- **Names & Normalization (`nameKey` / `titleKey`):** Exposed cleanly via public `normalizeNameKey(String raw)` in `lib/core/utils/name_validator.dart` (`raw.trim().toLowerCase()`), shared by `NameValidator` and DAOs. **Limitation (v1):** Unicode canonical normalization (NFC/NFD composed vs decomposed characters) and internal whitespace collapsing are **not** performed yet. Name sorting uses `titleKey` (`BINARY`); SQLite does not perform locale-aware collation in v1.
- **Soft Delete:** `deletedAtMs IS NULL` means active. Trash is a query state, not a separate table.
- **File Paths:** Only paths **relative** to the file vault root (`originalRelPath`, `processedRelPath`, `thumbRelPath`). Never store absolute filesystem paths in the DB.
- **Pragmas (`beforeOpen`):**
  1. `PRAGMA foreign_keys = ON;`
  2. `PRAGMA journal_mode = WAL;`
  3. `PRAGMA synchronous = NORMAL;`
  4. `PRAGMA busy_timeout = 5000;`
  5. Debug/profile only: `PRAGMA integrity_check;` and `PRAGMA foreign_key_check;`, logging summary counts/status only through `AppLogger` (never row data or file paths).
- **No Encryption in v1 (`F-046` Guardrail):** Locked-document encryption is deferred to `F-046`. Because this database is plaintext in v1, **neither OCR text nor decrypted locked-document content may ever be stored here in plaintext**.
- **Concurrency & Isolates:** Accessed strictly from the main isolate or Drift's dedicated background DB isolate (`NativeDatabase.createBackgroundConnection`). Future scan/image worker isolates must **never** open SQLite directly; they receive/return plain Dart data only.

---

## 2. Schema Version 1 Tables, Keys, Constraints & Delete Rules

### 2.1 `folders`
| Column | Type | Nullable | Constraints / Default |
|---|---|---|---|
| `id` | `TEXT` | N | `PRIMARY KEY` |
| `name` | `TEXT` | N | `CHECK (length(trim(name)) > 0)` |
| `nameKey` | `TEXT` | N | `CHECK (length(name_key) > 0)` |
| `colorKey` | `TEXT` | N | — |
| `iconKey` | `TEXT` | N | — |
| `createdAtMs` | `INTEGER` | N | — |
| `modifiedAtMs` | `INTEGER` | N | — |
| `deletedAtMs` | `INTEGER` | Y | `NULL` = active |

### 2.2 `documents`
| Column | Type | Nullable | Constraints / Default |
|---|---|---|---|
| `id` | `TEXT` | N | `PRIMARY KEY` |
| `title` | `TEXT` | N | `CHECK (length(trim(title)) > 0)` |
| `titleKey` | `TEXT` | N | `CHECK (length(title_key) > 0)` |
| `folderId` | `TEXT` | Y | `REFERENCES folders(id) ON DELETE SET NULL` |
| `pageCount` | `INTEGER` | N | `DEFAULT 0 CHECK (page_count >= 0)` |
| `sizeBytes` | `INTEGER` | N | `DEFAULT 0 CHECK (size_bytes >= 0)` |
| `isFavorite` | `BOOLEAN` (`INTEGER`) | N | `DEFAULT 0` |
| `isLocked` | `BOOLEAN` (`INTEGER`) | N | `DEFAULT 0` |
| `syncedAtMs` | `INTEGER` | Y | `NULL` = not synced |
| `createdAtMs` | `INTEGER` | N | — |
| `modifiedAtMs` | `INTEGER` | N | — |
| `lastOpenedAtMs` | `INTEGER` | Y | — |
| `deletedAtMs` | `INTEGER` | Y | `NULL` = active |
| `deletedWithFolderId` | `TEXT` | Y | Set when trashed via parent folder delete |

### 2.3 `pages`
| Column | Type | Nullable | Constraints / Default |
|---|---|---|---|
| `id` | `TEXT` | N | `PRIMARY KEY` |
| `documentId` | `TEXT` | N | `REFERENCES documents(id) ON DELETE CASCADE` |
| `pageIndex` | `INTEGER` | N | `CHECK (page_index >= 0)` |
| `originalRelPath` | `TEXT` | N | `CHECK (length(original_rel_path) > 0)` |
| `processedRelPath` | `TEXT` | Y | — |
| `thumbRelPath` | `TEXT` | Y | — |
| `widthPx` | `INTEGER` | N | `CHECK (width_px >= 0)` |
| `heightPx` | `INTEGER` | N | `CHECK (height_px >= 0)` |
| `sizeBytes` | `INTEGER` | N | `CHECK (size_bytes >= 0)` |
| `rotationQuarterTurns` | `INTEGER` | N | `DEFAULT 0 CHECK (rotation_quarter_turns BETWEEN 0 AND 3)` |
| `filterKey` | `TEXT` | N | `DEFAULT 'original'` |
| `createdAtMs` | `INTEGER` | N | — |

Table constraint: `UNIQUE (document_id, page_index)`.

### 2.4 `tags` & `document_tags`
- `tags`: `id` (`PK`), `name` (`CHECK length(trim(name)) > 0`), `nameKey` (`UNIQUE`, `CHECK length(name_key) > 0`), `colorKey`, `createdAtMs`.
- `document_tags`: `documentId` (`REFERENCES documents(id) ON DELETE CASCADE`), `tagId` (`REFERENCES tags(id) ON DELETE CASCADE`), composite `PRIMARY KEY (document_id, tag_id)`.

---

## 3. Indexes & Query Justifications

| Index | Columns | Query Justification |
|---|---|---|
| `idx_docs_active_folder_mod` | `documents(deleted_at_ms, folder_id, modified_at_ms)` | Home root (`folderId IS NULL`), folder detail, Trash recency (`deleted_at_ms IS NOT NULL`), & Trash purge scan |
| `idx_docs_active_fav_mod` | `documents(deleted_at_ms, is_favorite, modified_at_ms)` | Home Favourites strip & `/favourites` sorted newest-first |
| `idx_docs_active_title` | `documents(deleted_at_ms, title_key)` | Alphabetical document sorting (`nameAsc`/`nameDesc`) & active duplicate lookup |
| `idx_docs_active_opened` | `documents(deleted_at_ms, last_opened_at_ms)` | Recent / last-opened document lists |
| `idx_docs_active_size` | `documents(deleted_at_ms, size_bytes)` | Largest-first document sort |
| `idx_docs_active_pages` | `documents(deleted_at_ms, page_count)` | Page-count document sort |
| `idx_folders_active_name` | `folders(deleted_at_ms, name_key)` | Active folder listing, Trash deleted-folder lookup, & active duplicate check |
| `pages` `UNIQUE(document_id, page_index)` | `pages(document_id, page_index)` | Document page listing (`page_index ASC`), page reorder/delete, unique index protection |
| `idx_doc_tags_tag_doc` | `document_tags(tag_id, document_id)` | Filtering documents by `tagId` & single-query `tags.listWithCounts()` |

> **Query Plan Note:** SQLite `EXPLAIN QUERY PLAN` may show `USE TEMP B-TREE FOR ORDER BY` when filtering across non-prefix sort criteria (e.g., all active docs sorted by `modified_at_ms` when `folder_id` is unconstrained) or when tie-breaking. Automated tests assert that queries use an index (`SEARCH` / `INDEX`) and **never** perform a full table `SCAN documents`.

---

## 4. Sort Mapping, Reorder & Atomic Rules

### 4.1 Sort Mapping (`SortOption` -> `DocSortColumn` + `SortDirection`)
| UI `SortOption` | `DocSortColumn` | Direction | Tie-Break |
|---|---|---|---|
| `dateNewest` | `dateModified` | `desc` | `id ASC` |
| `dateOldest` | `dateModified` | `asc` | `id ASC` |
| `nameAsc` | `title` | `asc` (`titleKey`) | `id ASC` |
| `nameDesc` | `title` | `desc` (`titleKey`) | `id ASC` |
| `sizeLargest` | `sizeBytes` | `desc` | `id ASC` |
| `pagesMost` | `pageCount` | `desc` | `id ASC` |

### 4.2 Open Decisions & Mechanisms
- **Uniqueness enforcement:** Active folder `nameKey` and active document `(folderScope, titleKey)` uniqueness are enforced inside DAO write transactions (returning typed conflict/duplicate results), while `tags.nameKey` uses a hard `UNIQUE` index. Partial unique indexes with `WHERE deleted_at_ms IS NULL` are avoided so generated `drift_schemas` JSON snapshots stay 100% Drift-native and tool-identical.
- **Page Reorder Two-Pass Offset (`CHECK page_index >= 0` safe):** Updating `page_index` directly on existing rows can hit `UNIQUE(document_id, page_index)` mid-statement. Inside a single transaction, pass 1 shifts all document rows to `finalIndex + 1000000` (satisfying `>= 0` and guaranteeing zero collisions with `0..N-1`), and pass 2 assigns final `0..N-1` values.
- **Downgrade & Error Handling:** `DatabaseOpener` opens existing files read-only via `sqlite3.open(..., mode: OpenMode.readOnly)` to run `PRAGMA user_version` (counting WAL state) without mutating any byte; if `user_version > schemaVersion`, it closes and throws `AppException(UnsupportedFailure())`. A guard in `beforeOpen` using `details.versionBeforeOpen` provides defense-in-depth. `failureFromError` unwraps `DriftRemoteException.remoteCause`, `DriftWrappedException.cause`, and `CouldNotRollBackException.cause` recursively before inspecting `SqliteException.extendedResultCode`, primary code (`& 0xFF`), or message fallback.
- **Explicit Quarantine:** `DatabaseRecovery.quarantine(file)` renames the DB file plus `-wal` and `-shm` companions to `.corrupt-<timestamp>`; it is never called automatically inside `open`.

---

## 5. Logic Notes for Later Prompts

1. **Unicode & Whitespace Normalization (`name_validator.dart` / Repositories):** Future work needing canonically equivalent composed/decomposed Unicode folding (`NFC`) or internal whitespace collapsing must update both `normalizeNameKey` and any stored `*Key` columns via a schema migration step.
2. **Duplicate & File Copy (`F-002`, `F-008`):** `DocumentsDao.duplicate(id)` copies `pages` rows with identical vault relative paths; once the File Vault prompt lands, `DocumentsRepository.duplicate` must copy physical files first and insert new relative paths atomically.
3. **Locked Document Security (`F-046`):** Locked documents must keep page/thumbnail files encrypted on disk and exclude OCR text from plaintext FTS5 tables (`F-014`).
4. **Cloud Backup (`allowBackup`) Decision:** `android:allowBackup` and `dataExtractionRules` must be explicitly configured before release so unencrypted local SQLite databases are never silently uploaded to Android Auto Backup.
