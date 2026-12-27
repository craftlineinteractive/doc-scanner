import 'dart:io';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/trash_dao_helper.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../generated_migrations/schema.dart';
import '../support/temp_dir_scope.dart';

String _id(int n) => n.toRadixString(16).padLeft(32, '0');

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('versions 1 to 3 upgrade to 4', () async {
    final SchemaVerifier verifier = SchemaVerifier(GeneratedHelper());
    for (final int from in <int>[1, 2, 3]) {
      final AppDatabase db = AppDatabase(await verifier.startAt(from));
      await verifier.migrateAndValidate(db, 4);
      await db.close();
    }
  });

  test('a real version 3 library stays as it is and is no new one', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'mig4_');
    addTearDown(temp.dispose);
    final File file = temp.file('v3.sqlite');
    final v3 = await SchemaVerifier(GeneratedHelper()).schemaAt(3);
    final List<String> ddl = v3.rawDatabase
        .select('SELECT sql FROM sqlite_master WHERE sql IS NOT NULL')
        .map((Row r) => r['sql'] as String)
        .toList();
    v3.close();
    final Database raw = sqlite3.open(file.path);
    ddl.forEach(raw.execute);
    raw
      ..execute('PRAGMA user_version = 3')
      ..execute(
        'INSERT INTO folders VALUES '
        "('f1','Work','work','indigo','work',1,2,NULL),"
        "('f2','Old','old','rose','folder',1,2,3)",
      )
      ..execute(
        'INSERT INTO documents (id,title,title_key,folder_id,page_count,'
        'size_bytes,is_favorite,is_locked,created_at_ms,modified_at_ms,'
        'deleted_at_ms,deleted_with_folder_id) VALUES '
        "('d1','A','a','f1',0,0,0,0,1,1,NULL,NULL),"
        "('d2','B','b','f2',0,0,0,0,1,1,3,'f2')",
      )
      ..execute("INSERT INTO app_settings VALUES ('app.theme_choice','dark',1)")
      ..close();

    final AppDatabase db = DatabaseOpener.openFileInBackground(file);
    addTearDown(db.close);
    final FolderRow f1 = (await db.foldersDao.listActive()).single;
    expect((f1.id, f1.parentId, f1.colorKey), ('f1', null, 'indigo'));
    expect((await db.documentsDao.getById('d1'))!.folderId, 'f1');
    expect(await db.foldersDao.restore('f2'), isA<FolderRestoreOk>());
    expect((await db.documentsDao.getById('d2'))!.deletedAtMs, isNull);
    expect(await db.settingsDao.getAll(), <String, String>{
      'app.theme_choice': 'dark',
      for (final String key in kNewInstallMarkers) key: 'true',
    });
  });

  group('Trash', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      Future<void> folder(int id, String name, [int? parent]) =>
          db.foldersDao.create(
            id: _id(id),
            name: name,
            colorKey: 'indigo',
            iconKey: 'folder',
            parentId: parent == null ? null : _id(parent),
          );
      Future<void> document(int id, int folder) => db.documentsDao
          .createWithPages(
            id: _id(id),
            title: 'Doc $id',
            folderId: _id(folder),
            pages: <NewPageInput>[
              NewPageInput(
                originalRelPath: VaultLayout.pageOriginal(
                  _id(id),
                  _id(id + 100),
                ),
              ),
            ],
          );
      await folder(1, 'Top');
      await folder(2, 'Middle', 1);
      await folder(3, 'Deep', 2);
      await folder(4, 'Beside', 1);
      await document(11, 1);
      await document(12, 2);
      await document(13, 3);
      await document(14, 3);
    });
    tearDown(() => db.close());

    Future<Set<String>> folders() async => <String>{
      for (final FolderRow f in await db.foldersDao.listActive()) f.name,
    };
    Future<bool> isThere(int doc) async =>
        (await db.documentsDao.getById(_id(doc)))?.deletedAtMs == null &&
        await db.documentsDao.getById(_id(doc)) != null;

    test('what was deleted before stays deleted when the rest returns', () async {
      await db.trashDao.softDeleteDocuments(<String>[_id(14)], nowMs: 5);
      await db.foldersDao.softDelete(_id(4), nowMs: 6);
      expect(await db.foldersDao.softDelete(_id(1), nowMs: 7), 3);
      expect(await folders(), isEmpty);
      expect((await db.trashDao.countsAndBytes()).folderCount, 2);

      await db.foldersDao.restore(_id(1));
      expect(await folders(), <String>{'Top', 'Middle', 'Deep'});
      expect(await isThere(13), isTrue);
      expect(await isThere(14), isFalse);
      expect((await db.foldersDao.getById(_id(3)))!.parentId, _id(2));
    });

    test('a folder without its old place returns at the top', () async {
      await db.foldersDao.softDelete(_id(2), nowMs: 5);
      await db.foldersDao.softDelete(_id(1), nowMs: 6);
      await db.foldersDao.restore(_id(2));
      expect(await folders(), <String>{'Middle', 'Deep'});
      expect((await db.foldersDao.getById(_id(2)))!.parentId, isNull);
      expect(await isThere(13), isTrue);
      expect(await isThere(11), isFalse);
    });

    test('deleting forever takes what went along, nothing else', () async {
      await db.trashDao.softDeleteDocuments(<String>[_id(14)], nowMs: 5);
      await db.foldersDao.softDelete(_id(2), nowMs: 6);
      final HardDeleteOk done =
          await db.trashDao.hardDeleteFolders(<String>[_id(2)]) as HardDeleteOk;
      expect(done.deletedFolderIds.toSet(), <String>{_id(2), _id(3)});
      expect(done.deletedDocumentIds.toSet(), <String>{_id(12), _id(13)});
      expect(done.relativePathsToDelete, hasLength(2));
      expect(await folders(), <String>{'Top', 'Beside'});
      // Deleted on its own, so it is still in the Trash on its own.
      expect((await db.documentsDao.getById(_id(14)))!.deletedAtMs, 5);
      await db.trashDao.restoreDocuments(<String>[_id(14)]);
      expect((await db.documentsDao.getById(_id(14)))!.folderId, isNull);
    });

    test('a purge in small parts keeps the listed folder to the end', () async {
      const int day = Duration.millisecondsPerDay;
      await db.foldersDao.softDelete(_id(1), nowMs: day);
      int rounds = 0;
      while ((await db.trashDao.purgeExpiredBatch(
            day * 60,
            maxDocuments: 1,
          )).remainingExpired >
          0) {
        rounds++;
        final FolderRow? top = await db.foldersDao.getById(_id(1));
        expect(top, isNotNull, reason: 'round $rounds');
      }
      expect(rounds, 3);
      expect(await db.foldersDao.getById(_id(1)), isNull);
      expect(await db.foldersDao.getById(_id(3)), isNull);
    });
  });
}
