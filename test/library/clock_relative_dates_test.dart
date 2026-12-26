import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/features/settings/domain/app_date_formatter.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';

void main() {
  test(
    'AppDateFormatter.relativeDate and DatabaseTrashRepository emit exact injected-clock labels',
    () async {
      final DateTime now = DateTime(2026, 11, 10, 12, 0);

      // Document card dates
      final AppDateFormatter dates = AppDateFormatter(
        SettingsDateTimeFormat.format1,
      );
      final ScanDocument docFuture = ScanDocument(
        id: 'a0000000000000000000000000000001',
        title: 'Future Doc',
        modifiedAt: now.add(const Duration(minutes: 10)),
        pageCount: 1,
      );
      final ScanDocument docSameDay = docFuture.copyWith(
        modifiedAt: now.subtract(const Duration(hours: 5)),
      );
      final ScanDocument doc1Day = docFuture.copyWith(
        modifiedAt: now.subtract(const Duration(days: 1)),
      );
      final ScanDocument doc3Days = docFuture.copyWith(
        modifiedAt: now.subtract(const Duration(days: 3)),
      );

      expect(dates.relativeDate(docFuture.modifiedAt, now: now), 'Just now');
      expect(dates.relativeDate(docSameDay.modifiedAt, now: now), 'Today');
      expect(dates.relativeDate(doc1Day.modifiedAt, now: now), 'Yesterday');
      expect(dates.relativeDate(doc3Days.modifiedAt, now: now), '3 days ago');

      // DatabaseTrashRepository deleted label checks
      final AppDatabase db = AppDatabase(
        NativeDatabase.memory(setup: registerNaturalOrder),
        clock: () => now,
        idGenerator: IdGenerator(),
      );
      final DatabaseTrashRepository repo = DatabaseTrashRepository(
        db: db,
        clock: () => now,
      );
      addTearDown(() async {
        await repo.dispose();
        await db.close();
      });

      final int nowMs = now.millisecondsSinceEpoch;
      final List<({String id, String title, int deletedMs})> cases =
          <({String id, String title, int deletedMs})>[
            (
              id: 'b0000000000000000000000000000001',
              title: 'Future Trash',
              deletedMs: nowMs + const Duration(minutes: 5).inMilliseconds,
            ),
            (
              id: 'b0000000000000000000000000000002',
              title: 'Five Min Trash',
              deletedMs: nowMs - const Duration(minutes: 5).inMilliseconds,
            ),
            (
              id: 'b0000000000000000000000000000003',
              title: 'One Day Trash',
              deletedMs: nowMs - const Duration(days: 1).inMilliseconds,
            ),
            (
              id: 'b0000000000000000000000000000004',
              title: 'Three Day Trash',
              deletedMs: nowMs - const Duration(days: 3).inMilliseconds,
            ),
          ];

      for (final c in cases) {
        final res = await db.documentsDao.createWithPages(
          id: c.id,
          title: c.title,
          nowMs: nowMs,
        );
        expect(res, isA<DbWriteOk<DocumentRow>>());
        await db.trashDao.softDeleteDocuments(
          <String>[c.id],
          nowMs: c.deletedMs,
        );
      }

      final List<TrashItem> trashed = await repo.watchTrashedItems().first;
      TrashItem byTitle(String t) =>
          trashed.firstWhere((TrashItem i) => i.title == t);

      expect(byTitle('Future Trash').deletedLabel, 'Deleted just now');
      expect(byTitle('Five Min Trash').deletedLabel, 'Deleted 5m ago');
      expect(byTitle('One Day Trash').deletedLabel, 'Deleted yesterday');
      expect(byTitle('Three Day Trash').deletedLabel, 'Deleted 3 days ago');
    },
  );
}
