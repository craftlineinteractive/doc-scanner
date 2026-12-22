import 'dart:io';
import 'dart:math';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';

void main() {
  test(
    'close-then-reopen lifecycle serializes SQLite shutdown and preserves persisted data across cycles (A5)',
    () async {
      final TempDirScope temp = await TempDirScope.create(prefix: 'db_reopen_');
      try {
        final File dbFile = temp.file('lib.sqlite');
        final IdGenerator ids = IdGenerator(Random(909));
        late String folderId;

        // Cycle 1: open -> write -> schedule close -> await closeActiveProduction
        final AppDatabase db1 = DatabaseOpener.openFileInBackground(
          dbFile,
        );
        final DbWriteResult<FolderRow> created = await db1.foldersDao.create(
          id: ids.nextId(),
          name: 'Tax 2026',
          colorKey: 'indigo',
          iconKey: 'folder',
          nowMs: 1700000000000,
        );
        expect(created, isA<DbWriteOk<FolderRow>>());
        folderId = (created as DbWriteOk<FolderRow>).value.id;

        DatabaseOpener.scheduleProductionClose(db1);
        expect(DatabaseOpener.hasActiveOrClosingProductionDb, isTrue);
        await DatabaseOpener.closeActiveProduction();
        expect(DatabaseOpener.hasActiveOrClosingProductionDb, isFalse);

        // Cycles 2..4: repeated close & reopen on same WAL file keeps data cleanly
        for (int cycle = 2; cycle <= 4; cycle++) {
          final AppDatabase nextDb = DatabaseOpener.openFileInBackground(
            dbFile,
          );
          final List<FolderRow> folders = await nextDb.foldersDao.watchActive().first;
          expect(folders.map((FolderRow f) => f.id), contains(folderId));
          expect(folders.first.name, 'Tax 2026');

          DatabaseOpener.scheduleProductionClose(nextDb);
          await DatabaseOpener.closeActiveProduction();
        }
      } finally {
        await DatabaseOpener.closeActiveProduction();
        await temp.dispose();
        // Flush Drift StreamQueryStore zero-duration cleanup timer.
        await Future<void>.delayed(Duration.zero);
      }
    },
  );
}
