# Wave 1 Prompt 5 — Verification Report (`logic-w1-05`)

> **Verified Anchor Tag:** `logic-w1-05` on `main` (`a6c3aa7f3ac708aa850200b921e9b0c6dc81cd8f`, descendant of `ui-v2` / `2e00f7e`)  
> **Repository Workflow Note:** The GitHub repository (`craftlineinteractive/doc-scanner`) is PUBLIC and pushing is deferred by the owner; local commits and tags are authoritative.  
> **Baseline at `a6c3aa7` (`Step 0`):**
> - `dart analyze lib test`: `0` issues
> - `flutter test -j 2`: `798 passed, 5 skipped` (`2m09s` runner / `2m23s` task)
> - Release APK size: `70,472,486` bytes (`67.2 MB`)
> - 3-run Release cold starts (`pm clear` + `am start -W`): `1323`, `965`, `829 ms` -> median **`965 ms`** (`WaitTime` `1330`, `972`, `834 ms`)
> - 3-run Debug cold starts (`pm clear` + `am start -W`): `4683`, `3412`, `2815 ms` -> median **`3412 ms`** (`WaitTime` `4687`, `3413`, `2823 ms`)
> - Static counts: `71` verified routes (`tool/audit_navigation.dart`), `318` gallery entries, `48` layout goldens.

---

## 1. Kill-Test Verdict (`b59f921`)

- **Verdict:** **Checker classification problem — NOT a DB-first ordering bug.**
- **Root Cause & Emulator Reproduction Evidence:**
  - Triggered `Seed 20 Tagged Docs` -> `Trash All Seeded Docs` -> `Slow Permanent Delete (3 Seeded Docs)` (`1.2s / file` delay), then `adb shell am force-stop` at `1.8 s` leaving `20` files on disk (`1` file unlinked after SQLite commit; `2` files left unlinked).
  - Unpatched `/dev/library` `Run 13 Invariants Check` printed:
    ```
    Invariants FAIL (2)
    Orphan vault file detected in docs
    Orphan vault file detected in docs
    ```
  - Inspection confirmed **0** `pages` rows referenced missing files; both failures were unreferenced files left inside `vault/docs/`.
- **Fix & Regression Tests (`test/library/library_invariants_and_random_ops_test.dart`):**
  - Updated `runLibraryInvariants` (`lib/dev/library/library_selftest.dart`) and `lib/dev/library/library_dev_screen.dart` so orphan vault files are reported separately as **`warnings`** classified by `kDefaultOrphanGraceMs` (`withinGraceOrphanCount` vs `staleOrphanCount`), while missing files for DB rows remain hard **`violations` (`FAIL`)**.
  - Re-ran the exact kill scenario on `emulator-5554`:
    ```
    Invariants PASS (17 docs, 17 pages), Warnings (2 orphans: 2 recent, 0 stale)
    WARNING: Orphan vault files within grace window (< 60m, expected post-crash): 2
    ```
  - Added `'simulated crash between DB hard-delete commit and file unlink leaves 0 missing-file rows and reports orphan warnings'` and `'missing physical file for an existing DB page row fails runLibraryInvariants'`.

---

## 2. Perf Test Grouping & Default `flutter test` Reliability (`c237756`)

- **Configuration:** Added [dart_test.yaml](../../dart_test.yaml) defining tag `perf` (`skip: ...` so plain `flutter test` skips multi-thousand-file benchmarks automatically without losing CLI selection via `--tags perf --run-skipped -j 1`, since `package:test` unions root `exclude_tags`).
- **Tagged Suites:** `vault_privacy_perf_and_wiring_test.dart` (`500 writes + 5000-file VaultStats + 20k orphans`), `library_3000_watch_perf_test.dart`, `library_streams_wiring_perf_privacy_test.dart` (`3k docs watch-stream perf`), `tags_favourites_trash_wiring_perf_privacy_test.dart` (`3k docs + 9750 links + 200 hard deletes + 100 purges`), and `query_plan_perf_and_privacy_test.dart` (`5000 docs x 4 pages`).
- **Default Runner Reliability (3 Consecutive Plain `flutter test` Runs, no `-j`):**
  - Run 1: `+797 ~10: All tests passed!` (`84.1 s` wall / `01:19` runner)
  - Run 2: `+797 ~10: All tests passed!` (`80.2 s` wall / `01:14` runner)
  - Run 3: `+797 ~10: All tests passed!` (`86.5 s` wall / `01:17` runner)
- **Serial Perf Run (`flutter test --tags perf --run-skipped -j 1`):**
  - `+5: All tests passed!` (`01:03` runner / `1m20s` wall).

---

## 3. W1-5 Verification Gap Answers (`Step 0.5`)

### (a) Stale Tag Assignment Test Names (`<= 10` Tags / Doc Cap)
- `'two stale tag assignments on a 9-tag document cap at 10 and the second fails writing nothing'` (`test/library/tags_favourites_trash_wiring_perf_privacy_test.dart`) — hydrates two synced containers on the same DB at 9 tags and dispatches two stale additions in the same frame; the 1st writes tag #10 cleanly, while the 2nd hits `applyChoicesWithLimit`'s SQLite transaction limit, emits `ValidationFailure`, and writes nothing (`10` tags persisted).
- `'F-011/F-012 stale 10-tag DB rejection rolls back optimistic state & queues ValidationFailure'` (`test/library/tags_favourites_trash_wiring_perf_privacy_test.dart`) — freezes UI stream flushing at 9 tags while SQLite advances to 10, verifying optimistic rollback + queue failure.

### (b) 3,000 Documents & ~10,000 Tag Links Stream Benchmarks (`< 300 ms` / `< 150 ms`)
Measured in `'Perf benchmarks: 3k docs+10k tag links, 200 hard deletes & 100 auto-purges stay under budget'` (`flutter test --tags perf --run-skipped -j 1`, `3,000` docs with `9,750` `document_tags` links):
- **`watchDocuments()` first emission (including populated `tagIds` across all 3,000 docs):** **`37 ms`** (target `< 300 ms` — **PASS**)
- **Re-emission after assigning a tag to 20 documents:** **`35 ms`** (target `< 150 ms` — **PASS**)
- Additional timings from the same run: `list500=19ms`, `watch9750links=12ms`, `hardDelete200=208ms`, `purge100=106ms`.

### (c) Emulator Timings (`emulator-5554`, Debug APK, 3,020 Seeded Docs + 6 Tags)
- **Method:** Seeded `3,000` docs via `Seed 3,000 Docs (Perf Bench)` + `20` tagged docs via `Seed 20 Tagged Docs` (`27,242 ms` + `517 ms`), enabled `Tags` in Settings, and measured wall-clock time from `adb shell input tap` on `Open Home` (from `/dev/library`) and on the `Seed Tag 01` chip until `uiautomator dump` confirmed rendered document cards / active filter banner (note: includes `adb uiautomator dump` + `cat` polling IPC overhead of ~1.5–2.5s per poll).
- **Measured Wall-Clock + Dump Polling:**
  - Open Home with 3,020 docs (initial run without Tags scrolled): **`2,723 ms`** (including first `uiautomator dump`); run with `Tags` enabled: **`4,547 ms`** (including tap + `uiautomator dump` IPC).
  - Active tag filter (`Seed Tag 01` chip -> filtered `Clear` banner + matching docs rendered): **`4,336 ms`** (including tap + `uiautomator dump` IPC).
- In-process frame/stream time on host remained `37 ms` / `35 ms`.
