import 'dart:io';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/database/database_selftest.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated_migrations/schema.dart';
import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

void main() {
  late SchemaVerifier verifier;
  late TempDirScope tempDir;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    verifier = SchemaVerifier(GeneratedHelper());
  });

  setUp(() async {
    tempDir = await TempDirScope.create(prefix: 'doc_db_mig2_');
  });

  tearDown(() async {
    await tempDir.dispose();
  });

  test('(a)-(b) schema v2 snapshot parity & Drift v1 -> v3 SchemaVerifier upgrade', () async {
    final AppDatabase current = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    addTearDown(current.close);
    await current.validateDatabaseSchema();

    final connection = await verifier.startAt(1);
    final AppDatabase upgraded = AppDatabase(connection);
    await verifier.migrateAndValidate(upgraded, kAppSchemaVersion);
    await upgraded.close();
  });

  test('(c)-(d) real v1 SQLite file upgrades cleanly to v3 preserving all data and idempotently reopens', () async {
    final File dbFile = tempDir.file('real_v1.sqlite');

    // Create a genuine schema v1 SQLite file using the v1 snapshot schema DDL.
    final v1Schema = await verifier.schemaAt(1);
    final List<String> v1TablesSql = v1Schema.rawDatabase
        .select(
          "SELECT sql FROM sqlite_master WHERE type IN ('table','index') AND sql IS NOT NULL",
        )
        .map((Row r) => r['sql'] as String)
        .toList();
    v1Schema.close();

    final Database raw = sqlite3.open(dbFile.path);
    raw.execute('PRAGMA foreign_keys = ON;');
    for (final String sql in v1TablesSql) {
      raw.execute(sql);
    }
    raw.execute('PRAGMA user_version = 1;');

    const String fId = 'f0000000000000000000000000000001';
    const String dActiveId = 'd0000000000000000000000000000001';
    const String dTrashedId = 'd0000000000000000000000000000002';
    const String p1Id = 'p0000000000000000000000000000001';
    const String p2Id = 'p0000000000000000000000000000002';
    const String tId = 't0000000000000000000000000000001';

    raw.execute(
      "INSERT INTO folders (id, name, name_key, color_key, icon_key, created_at_ms, modified_at_ms) "
      "VALUES ('$fId', 'Work', 'work', 'indigo', 'folder', 1000, 1000);",
    );
    raw.execute(
      "INSERT INTO documents (id, title, title_key, folder_id, page_count, size_bytes, is_favorite, is_locked, created_at_ms, modified_at_ms) "
      "VALUES ('$dActiveId', 'Contract', 'contract', '$fId', 1, 512, 1, 0, 1000, 2000);",
    );
    raw.execute(
      "INSERT INTO documents (id, title, title_key, folder_id, page_count, size_bytes, is_favorite, is_locked, created_at_ms, modified_at_ms, deleted_at_ms) "
      "VALUES ('$dTrashedId', 'OldNote', 'oldnote', NULL, 1, 256, 0, 0, 1000, 1500, 3000);",
    );
    raw.execute(
      "INSERT INTO pages (id, document_id, page_index, original_rel_path, width_px, height_px, size_bytes, created_at_ms) "
      "VALUES ('$p1Id', '$dActiveId', 0, 'docs/$dActiveId/$p1Id.jpg', 800, 1200, 512, 1000);",
    );
    raw.execute(
      "INSERT INTO pages (id, document_id, page_index, original_rel_path, width_px, height_px, size_bytes, created_at_ms) "
      "VALUES ('$p2Id', '$dTrashedId', 0, 'docs/$dTrashedId/$p2Id.jpg', 600, 800, 256, 1000);",
    );
    raw.execute(
      "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) "
      "VALUES ('$tId', 'Finance', 'finance', 'teal', 1000);",
    );
    raw.execute(
      "INSERT INTO document_tags (document_id, tag_id) VALUES ('$dActiveId', '$tId'), ('$dTrashedId', '$tId');",
    );
    raw.close();

    // (c) Open v1 file through AppDatabase at v2 via real background opener.
    final AppDatabase upgraded = DatabaseOpener.openFileInBackground(dbFile);
    bool upgradedClosed = false;
    addTearDown(() async {
      if (!upgradedClosed) await upgraded.close();
    });
    final DbDiagnosticsSnapshot snap = await inspectDatabase(
      upgraded,
      dbFile: dbFile,
    );
    expect(snap.schemaVersion, kAppSchemaVersion);
    expect(snap.integrityCheck.toLowerCase(), 'ok');
    expect(snap.rowCounts['folders'], 1);
    expect(snap.rowCounts['documents'], 2);
    expect(snap.rowCounts['pages'], 2);
    expect(snap.rowCounts['tags'], 1);
    expect(snap.rowCounts['document_tags'], 2);
    // Only the marks that an upgraded library is not a new one.
    expect(snap.rowCounts['app_settings'], kNewInstallMarkers.length);

    final activeDoc = (await upgraded.documentsDao.getById(dActiveId))!;
    expect(activeDoc.title, 'Contract');
    expect(activeDoc.isFavorite, isTrue);
    final trashedDoc = (await upgraded.documentsDao.getById(dTrashedId))!;
    expect(trashedDoc.deletedAtMs, 3000);
    upgradedClosed = true;
    await upgraded.close();

    // (d) Opening the upgraded v2 file a second time is a no-op and preserves everything.
    final AppDatabase reopened = DatabaseOpener.openFileInBackground(dbFile);
    bool reopenedClosed = false;
    addTearDown(() async {
      if (!reopenedClosed) await reopened.close();
    });
    final DbDiagnosticsSnapshot snap2 = await inspectDatabase(
      reopened,
      dbFile: dbFile,
    );
    expect(snap2.schemaVersion, kAppSchemaVersion);
    expect(snap2.rowCounts, snap.rowCounts);
    final DbSelfTestReport st = await runDatabaseSelfTest(reopened);
    expect(st.passed, isTrue, reason: st.failedStep);
    expect(st.schemaVersion, kAppSchemaVersion);
    reopenedClosed = true;
    await reopened.close();
  });

  test('(e)-(f) v2 opener refuses v99 without modifying bytes; v1-expecting opener refuses v2 file cleanly', () async {
    // (e) v99 refusal without byte changes
    final File v99File = tempDir.file('future99.sqlite');
    final File v99Wal = File('${v99File.path}-wal');
    final Database raw99 = sqlite3.open(v99File.path);
    raw99.execute('PRAGMA journal_mode = WAL;');
    raw99.execute('CREATE TABLE t (id INTEGER PRIMARY KEY);');
    raw99.execute('PRAGMA user_version = 99;');
    raw99.close();

    final List<int> before99 = v99File.readAsBytesSync();
    final List<int> before99Wal = v99Wal.existsSync()
        ? v99Wal.readAsBytesSync()
        : const <int>[];
    final AppDatabase v99Db = DatabaseOpener.openFileInBackground(v99File);
    Object? err99;
    try {
      await v99Db.customSelect('SELECT 1').get();
    } catch (e) {
      err99 = e;
    } finally {
      await v99Db.close();
    }
    expect(err99, isNotNull);
    expect(failureFromError(err99!), isA<UnsupportedFailure>());
    expect(v99File.readAsBytesSync(), before99);
    expect(
      v99Wal.existsSync() ? v99Wal.readAsBytesSync() : const <int>[],
      before99Wal,
    );

    // (f) Real v2 file opened by code expecting v1 is refused without modifying bytes.
    final File v2File = tempDir.file('real_v2.sqlite');
    final AppDatabase created = DatabaseOpener.openFileInBackground(v2File);
    await created.customSelect('SELECT 1').get();
    await created.close();
    final List<int> beforeV2 = v2File.readAsBytesSync();

    await expectLater(
      DatabaseOpener.verifyVersionCompatibleReadOnly(v2File, expectedVersion: 1),
      throwsA(
        predicate(
          (Object e) => e is AppException && e.failure is UnsupportedFailure,
        ),
      ),
    );
    expect(v2File.readAsBytesSync(), beforeV2);
  });
}
