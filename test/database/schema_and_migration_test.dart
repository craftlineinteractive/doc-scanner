import 'dart:io';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/database/database_selftest.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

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
    tempDir = await TempDirScope.create(prefix: 'doc_db_schema_');
  });

  tearDown(() async {
    await tempDir.dispose();
  });

  test('all expected tables and indexes exist in sqlite_master after create', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    addTearDown(db.close);

    final rows = await db
        .customSelect(
          "SELECT type, name FROM sqlite_master WHERE type IN ('table', 'index')",
        )
        .get();
    final Set<String> tables = rows
        .where((r) => r.read<String>('type') == 'table')
        .map((r) => r.read<String>('name'))
        .toSet();
    final Set<String> indexes = rows
        .where((r) => r.read<String>('type') == 'index')
        .map((r) => r.read<String>('name'))
        .toSet();

    for (final String expected in <String>[
      'folders',
      'documents',
      'pages',
      'tags',
      'document_tags',
      'app_settings',
    ]) {
      expect(tables, contains(expected));
    }

    for (final String expected in <String>[
      'idx_folders_active_name',
      'idx_docs_active_folder_mod',
      'idx_docs_active_fav_mod',
      'idx_docs_active_title',
      'idx_docs_active_opened',
      'idx_docs_active_size',
      'idx_docs_active_pages',
      'idx_doc_tags_tag_doc',
    ]) {
      expect(indexes, contains(expected));
    }
  });

  test('file database applies WAL, foreign_keys=ON, synchronous=NORMAL, busy_timeout=5000', () async {
    final File dbFile = tempDir.file('pragmas.sqlite');
    final AppDatabase db = DatabaseOpener.openFileInBackground(dbFile);
    addTearDown(db.close);

    final String journal = (await db.customSelect('PRAGMA journal_mode').getSingle())
        .data
        .values
        .first
        .toString()
        .toLowerCase();
    final int fk = (await db.customSelect('PRAGMA foreign_keys').getSingle())
        .data
        .values
        .first as int;
    final int sync = (await db.customSelect('PRAGMA synchronous').getSingle())
        .data
        .values
        .first as int;
    final int busy = (await db.customSelect('PRAGMA busy_timeout').getSingle())
        .data
        .values
        .first as int;

    expect(journal, 'wal');
    expect(fk, 1);
    expect(sync, 1); // NORMAL
    expect(busy, 5000);
  });

  test('generated v3 schema snapshot matches AppDatabase and passes v3->v3 harness', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    await db.validateDatabaseSchema();
    await db.close();

    final schema = await verifier.schemaAt(3);
    final migratedDb = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(migratedDb, kAppSchemaVersion);
    await migratedDb.close();
  });

  test('file database persists rows across close and reopen and self-test rolls back cleanly', () async {
    final File dbFile = tempDir.file('persist.sqlite');
    final AppDatabase db1 = DatabaseOpener.openFileInBackground(dbFile);
    final FoldersDao f1 = FoldersDao(db1, clockMs: () => 1000);
    final DocumentsDao d1 = DocumentsDao(db1, clockMs: () => 1000);

    final FolderRow folder = ((await f1.create(
      name: 'Saved Folder',
      colorKey: 'indigo',
      iconKey: 'folder',
    )) as DbWriteOk<FolderRow>).value;
    await d1.createWithPages(
      title: 'Saved Doc',
      folderId: folder.id,
      pages: <NewPageInput>[
        NewPageInput(
          originalRelPath: VaultLayout.pageOriginal(
            folder.id,
            '00000000000000000000000000000001',
          ),
          sizeBytes: 512,
        ),
      ],
    );
    await db1.close();

    final AppDatabase db2 = DatabaseOpener.openFileInBackground(dbFile);
    final FoldersDao f2 = FoldersDao(db2, clockMs: () => 2000);
    final DocumentsDao d2 = DocumentsDao(db2, clockMs: () => 2000);

    expect((await f2.listActive()).single.name, 'Saved Folder');
    expect((await d2.listActive()).single.title, 'Saved Doc');

    final DbSelfTestReport selfTest = await runDatabaseSelfTest(db2);
    expect(selfTest.passed, isTrue, reason: 'Failed step: ${selfTest.failedStep}');
    expect((await f2.listActive()).length, 1);
    expect((await d2.listActive()).length, 1);

    await db2.close();
  });
}
