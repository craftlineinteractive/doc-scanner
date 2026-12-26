import 'package:docscanner/core/constants/app_limits.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/daos/pages_dao.dart';
import 'package:docscanner/core/database/daos/tags_dao.dart';
import 'package:docscanner/core/database/daos/trash_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');
String _orig(int docN, int pageN, [String ext = 'jpg']) =>
    VaultLayout.pageOriginal(_hx(docN), _hx(pageN), ext);
String _proc(int docN, int pageN, [String ext = 'jpg']) =>
    VaultLayout.pageProcessed(_hx(docN), _hx(pageN), ext);
String _thumb(int docN, int pageN) =>
    VaultLayout.pageThumb(_hx(docN), _hx(pageN));

void main() {
  late AppDatabase db;
  late FoldersDao foldersDao;
  late DocumentsDao documentsDao;
  late PagesDao pagesDao;
  late TagsDao tagsDao;
  late TrashDao trashDao;
  int tickMs = 2000000;

  int nextClockMs() {
    tickMs += 1000;
    return tickMs;
  }

  setUp(() {
    tickMs = 2000000;
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    foldersDao = FoldersDao(db, clockMs: nextClockMs);
    documentsDao = DocumentsDao(db, clockMs: nextClockMs);
    pagesDao = PagesDao(db, clockMs: nextClockMs);
    tagsDao = TagsDao(db, clockMs: nextClockMs);
    trashDao = TrashDao(db, clockMs: nextClockMs);
  });

  tearDown(() async {
    await db.close();
  });

  group('PagesDao reorder (CHECK >= 0 safe), deletePage & updates', () {
    test('reorders 5-page document including full reversal and rejects mismatched set', () async {
      final DocumentRow doc = ((await documentsDao.createWithPages(
        title: 'Report',
        pages: <NewPageInput>[
          for (int i = 0; i < 5; i++)
            NewPageInput(originalRelPath: _orig(1, i), sizeBytes: 100 * (i + 1)),
        ],
      )) as DbWriteOk<DocumentRow>).value;

      final List<PageRow> initial = await pagesDao.listForDocument(doc.id);
      expect(initial.map((PageRow p) => p.pageIndex).toList(), <int>[0, 1, 2, 3, 4]);

      // Full reversal of all 5 pages.
      final List<String> reversedIds =
          initial.reversed.map((PageRow p) => p.id).toList();
      await pagesDao.reorder(doc.id, reversedIds);

      final List<PageRow> afterReverse = await pagesDao.listForDocument(doc.id);
      expect(afterReverse.map((PageRow p) => p.id).toList(), reversedIds);
      expect(
        afterReverse.map((PageRow p) => p.pageIndex).toList(),
        <int>[0, 1, 2, 3, 4],
      );

      // Mismatched set (missing/extra/unknown id) throws and preserves existing order.
      await expectLater(
        () => pagesDao.reorder(doc.id, reversedIds.sublist(0, 4)),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        () => pagesDao.reorder(
          doc.id,
          <String>[...reversedIds.sublist(0, 4), 'nonexistent_page'],
        ),
        throwsA(isA<AppException>()),
      );
      final List<PageRow> unchanged = await pagesDao.listForDocument(doc.id);
      expect(unchanged.map((PageRow p) => p.id).toList(), reversedIds);
    });

    test('deletePage closes index gap and insertAll/updateProcessed/rotation/filter update parent', () async {
      final DocumentRow doc = ((await documentsDao.createWithPages(
        title: 'Scan',
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(2, 0), sizeBytes: 200),
          NewPageInput(originalRelPath: _orig(2, 1), sizeBytes: 300),
          NewPageInput(originalRelPath: _orig(2, 2), sizeBytes: 400),
        ],
      )) as DbWriteOk<DocumentRow>).value;

      final List<PageRow> before = await pagesDao.listForDocument(doc.id);
      final bool deleted = await pagesDao.deletePage(doc.id, before[1].id);
      expect(deleted, isTrue);

      final List<PageRow> afterDelete = await pagesDao.listForDocument(doc.id);
      expect(afterDelete.map((PageRow p) => p.pageIndex).toList(), <int>[0, 1]);
      expect(afterDelete.map((PageRow p) => p.originalRelPath).toList(), <String>[
        _orig(2, 0),
        _orig(2, 2),
      ]);

      DocumentRow? parent = await documentsDao.getById(doc.id);
      expect(parent?.pageCount, 2);
      expect(parent?.sizeBytes, 600);

      final List<PageRow> appended = await pagesDao.insertAll(doc.id, <NewPageInput>[
        NewPageInput(originalRelPath: _orig(2, 3), sizeBytes: 500),
      ]);
      expect(appended.single.pageIndex, 2);

      // Invalid paths rejected in both insertAll and updateProcessed.
      await expectLater(
        () => pagesDao.insertAll(doc.id, const <NewPageInput>[
          NewPageInput(originalRelPath: 'thumbs/not_orig.jpg', sizeBytes: 10),
        ]),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is InvalidDataFailure,
          ),
        ),
      );
      await expectLater(
        () => pagesDao.updateProcessed(
          appended.single.id,
          processedRelPath: 'bad/proc.jpg',
          thumbRelPath: _thumb(2, 3),
          widthPx: 10,
          heightPx: 10,
          sizeBytes: 10,
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is InvalidDataFailure,
          ),
        ),
      );
      await expectLater(
        () => pagesDao.updateProcessed(
          appended.single.id,
          processedRelPath: _proc(2, 3),
          thumbRelPath: _proc(2, 3), // must be under thumbs/
          widthPx: 10,
          heightPx: 10,
          sizeBytes: 10,
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is InvalidDataFailure,
          ),
        ),
      );

      await pagesDao.updateProcessed(
        appended.single.id,
        processedRelPath: _proc(2, 3),
        thumbRelPath: _thumb(2, 3),
        widthPx: 1200,
        heightPx: 1600,
        sizeBytes: 900,
      );
      await pagesDao.setRotation(appended.single.id, 2);
      await pagesDao.setFilter(appended.single.id, 'bw');

      final PageRow refreshedPage = (await pagesDao.listForDocument(doc.id)).last;
      expect(refreshedPage.processedRelPath, _proc(2, 3));
      expect(refreshedPage.thumbRelPath, _thumb(2, 3));
      expect(refreshedPage.rotationQuarterTurns, 2);
      expect(refreshedPage.filterKey, 'bw');

      parent = await documentsDao.getById(doc.id);
      expect(parent?.pageCount, 3);
      expect(parent?.sizeBytes, 1500);
    });
  });

  group('TagsDao CRUD, aggregate counts & batch assignments', () {
    test('enforces global unique nameKey, single-query active counts & atomic replace', () async {
      final TagRow tax = ((await tagsDao.create(
        name: 'Tax',
        colorKey: 'amber',
      )) as DbWriteOk<TagRow>).value;
      expect(
        await tagsDao.create(name: '  tax  ', colorKey: 'rose'),
        isA<DbWriteDuplicateName<TagRow>>(),
      );

      final TagRow work = ((await tagsDao.create(
        name: 'Work',
        colorKey: 'indigo',
      )) as DbWriteOk<TagRow>).value;

      expect(
        (await tagsDao.recolor(work.id, 'emerald'))?.colorKey,
        'emerald',
      );
      expect(
        await tagsDao.rename(work.id, 'TAX'),
        isA<DbWriteDuplicateName<TagRow>>(),
      );

      final DocumentRow d1 = ((await documentsDao.createWithPages(title: 'D1'))
              as DbWriteOk<DocumentRow>)
          .value;
      final DocumentRow d2 = ((await documentsDao.createWithPages(title: 'D2'))
              as DbWriteOk<DocumentRow>)
          .value;

      // Idempotent double assign
      await tagsDao.assign(<String>[d1.id, d2.id], tax.id);
      await tagsDao.assign(<String>[d1.id], tax.id);
      await tagsDao.replaceTagsForDocument(d2.id, <String>[tax.id, work.id]);

      // Trash d2 -> listWithCounts must count active documents only.
      await trashDao.softDeleteDocuments(<String>[d2.id]);
      final List<TagWithCount> counts = await tagsDao.listWithCounts();
      expect(
        counts.firstWhere((TagWithCount t) => t.id == tax.id).activeDocumentCount,
        1,
      );
      expect(
        counts.firstWhere((TagWithCount t) => t.id == work.id).activeDocumentCount,
        0,
      );

      final Map<String, List<String>> bulkMap =
          await tagsDao.tagIdsForDocuments(<String>[d1.id, d2.id]);
      expect(bulkMap[d1.id], <String>[tax.id]);
      expect(bulkMap[d2.id], unorderedEquals(<String>[tax.id, work.id]));
      expect(await tagsDao.documentIdsForTag(tax.id), unorderedEquals(<String>[d1.id, d2.id]));

      await tagsDao.unassign(<String>[d1.id], tax.id);
      expect(await tagsDao.documentIdsForTag(tax.id), <String>[d2.id]);
      expect(await tagsDao.deleteTag(tax.id), 1);
    });
  });

  group('TrashDao list, restore, purge boundary & emptyTrash', () {
    test('restoreDocuments detects deleted/missing folder -> root and purgeExpired enforces exact ms boundary', () async {
      final FolderRow folder = ((await foldersDao.create(
        name: 'Receipts',
        colorKey: 'indigo',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;

      final DocumentRow orphanDoc = ((await documentsDao.createWithPages(
        title: 'Receipt 1',
        folderId: folder.id,
        pages: <NewPageInput>[
          NewPageInput(
            originalRelPath: _orig(10, 1),
            processedRelPath: _proc(10, 1),
            thumbRelPath: _thumb(10, 1),
          ),
        ],
      )) as DbWriteOk<DocumentRow>).value;

      final int baseMs = 100000000000;
      const int msPerDay = Duration.millisecondsPerDay;
      final int thirtyDaysMs = AppLimits.trashRetentionDays * msPerDay;

      // Soft-delete doc separately before deleting folder cleanly.
      await trashDao.softDeleteDocuments(<String>[orphanDoc.id], nowMs: baseMs);
      await foldersDao.softDelete(folder.id, nowMs: baseMs + 5000);

      // Trash trap check: allReferencedRelPaths includes trashed document pages.
      expect(
        await pagesDao.allReferencedRelPaths(),
        unorderedEquals(<String>[_orig(10, 1), _proc(10, 1), _thumb(10, 1)]),
      );

      // Trash listing returns newest deleted first.
      final trashed = await trashDao.listTrashed();
      expect(trashed.folders.single.id, folder.id);
      expect(trashed.documents.single.id, orphanDoc.id);

      // Restoring doc while parent folder is trashed moves it to root and reports it.
      final TrashRestoreOutcome restoreOutcome =
          await trashDao.restoreDocuments(<String>[orphanDoc.id]);
      expect(restoreOutcome.restoredIds, <String>[orphanDoc.id]);
      expect(restoreOutcome.restoredToRootIds, <String>[orphanDoc.id]);
      expect((await documentsDao.getById(orphanDoc.id))?.folderId, isNull);

      // Re-trash doc at exact baseMs for purge boundary tests.
      final DocumentRow freshKeep = ((await documentsDao.createWithPages(
        title: 'Keep Me',
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(11, 1)),
        ],
      )) as DbWriteOk<DocumentRow>).value;
      await trashDao.softDeleteDocuments(<String>[orphanDoc.id], nowMs: baseMs);
      await trashDao.softDeleteDocuments(<String>[freshKeep.id], nowMs: baseMs + 10000);

      // One millisecond BEFORE 30 days: neither expires.
      final TrashPurgeOutcome tooEarly =
          await trashDao.purgeExpired(baseMs + thirtyDaysMs - 1);
      expect(tooEarly.deletedDocumentIds, isEmpty);
      expect(tooEarly.deletedFolderIds, isEmpty);

      // At exact 30 days from baseMs: orphanDoc expires, freshKeep (10s newer) stays!
      final TrashPurgeOutcome boundary =
          await trashDao.purgeExpired(baseMs + thirtyDaysMs);
      expect(boundary.deletedDocumentIds, <String>[orphanDoc.id]);
      expect(
        boundary.relativeFilePaths,
        unorderedEquals(<String>[_orig(10, 1), _proc(10, 1), _thumb(10, 1)]),
      );
      expect(await documentsDao.getById(orphanDoc.id), isNull);
      expect(await documentsDao.getById(freshKeep.id), isNotNull);

      // Folder had deletedAtMs = baseMs + 5000 so still remains until +5000.
      expect(boundary.deletedFolderIds, isEmpty);

      // At +5000: folder has no remaining docs and is purged too.
      final TrashPurgeOutcome purgeFolder =
          await trashDao.purgeExpired(baseMs + 5000 + thirtyDaysMs);
      expect(purgeFolder.deletedFolderIds, <String>[folder.id]);

      // Empty trash purges freshKeep and returns its paths.
      final TrashPurgeOutcome emptied = await trashDao.emptyTrash();
      expect(emptied.deletedDocumentIds, <String>[freshKeep.id]);
      expect(emptied.relativeFilePaths, <String>[_orig(11, 1)]);
    });

    test('deletePermanently removes trashed folder together with its trashed documents & returns paths', () async {
      final FolderRow folder = ((await foldersDao.create(
        name: 'Temp Folder',
        colorKey: 'orange',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;
      await documentsDao.createWithPages(
        title: 'Child Doc',
        folderId: folder.id,
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(12, 1), thumbRelPath: _thumb(12, 1)),
        ],
      );
      await foldersDao.softDelete(folder.id, nowMs: 5000);

      final TrashPurgeOutcome purged = await trashDao.deletePermanently(
        folderIds: <String>[folder.id],
      );
      expect(purged.deletedFolderIds, <String>[folder.id]);
      expect(
        purged.relativeFilePaths,
        unorderedEquals(<String>[_orig(12, 1), _thumb(12, 1)]),
      );
    });
  });
}
