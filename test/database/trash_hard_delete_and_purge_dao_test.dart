import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/daos/tags_dao.dart';
import 'package:docscanner/core/database/daos/trash_dao.dart';
import 'package:docscanner/core/database/daos/trash_dao_helper.dart';
import 'package:docscanner/core/database/daos/trash_dev_aging.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');
String _orig(int d, int p) => VaultLayout.pageOriginal(_hx(d), _hx(p), 'jpg');
String _proc(int d, int p) => VaultLayout.pageProcessed(_hx(d), _hx(p), 'jpg');
String _thumb(int d, int p) => VaultLayout.pageThumb(_hx(d), _hx(p));

void main() {
  late AppDatabase db;
  late FoldersDao foldersDao;
  late DocumentsDao docsDao;
  late TagsDao tagsDao;
  late TrashDao trashDao;
  int tickMs = 1000000;
  int nextMs() => tickMs += 1000;

  setUp(() {
    tickMs = 1000000;
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    foldersDao = FoldersDao(db, clockMs: nextMs);
    docsDao = DocumentsDao(db, clockMs: nextMs);
    tagsDao = TagsDao(db, clockMs: nextMs);
    trashDao = TrashDao(db, clockMs: nextMs);
  });

  tearDown(() async => db.close());

  Future<String> makeDoc(int n, {String? folderId, int size = 2048, int pages = 1, int? ts}) async {
    final DbWriteResult<DocumentRow> res = await docsDao.createWithPages(
      id: _hx(n),
      title: 'Doc $n',
      folderId: folderId,
      nowMs: ts,
      pages: <NewPageInput>[
        for (int i = 0; i < pages; i++)
          NewPageInput(
            originalRelPath: _orig(n, n * 100 + i),
            processedRelPath: _proc(n, n * 100 + i),
            thumbRelPath: _thumb(n, n * 100 + i),
            widthPx: 200,
            heightPx: 300,
            sizeBytes: size,
          ),
      ],
    );
    return (res as DbWriteOk<DocumentRow>).value.id;
  }

  test('hardDeleteDocuments is all-or-nothing, deduplicates paths, and removes DB rows', () async {
    final String activeId = await makeDoc(1);
    final String trashA = await makeDoc(2);
    final String trashB = await makeDoc(3, pages: 2);
    await trashDao.softDeleteDocuments(<String>[trashA, trashB], nowMs: 2000000);

    // Mixed active + trashed refuses all and changes nothing.
    expect(
      await trashDao.hardDeleteDocuments(<String>[trashA, activeId]),
      isA<HardDeleteRefused>(),
    );
    // Missing id refuses all and changes nothing.
    expect(
      await trashDao.hardDeleteDocuments(<String>[trashA, _hx(9999)]),
      isA<HardDeleteRefused>(),
    );
    expect((await trashDao.countsAndBytes()).documentCount, 2);

    // Valid trashed delete removes both & returns 9 distinct relative paths (3 + 6).
    final HardDeleteResult ok = await trashDao.hardDeleteDocuments(<String>[trashA, trashB]);
    expect(ok, isA<HardDeleteOk>());
    final HardDeleteOk done = ok as HardDeleteOk;
    expect(done.deletedDocumentIds.toSet(), <String>{trashA, trashB});
    expect(done.relativePathsToDelete.length, 9);
    expect(done.relativePathsToDelete.toSet().length, 9);
    expect((await trashDao.countsAndBytes()).documentCount, 0);
    expect(await docsDao.getById(activeId), isNotNull);
  });

  test('hardDeleteFolders cascades deletedWithFolderId docs & refuses active folder or missing folder', () async {
    final FolderRow activeFolder = (await foldersDao.create(name: 'Active', colorKey: 'blue', iconKey: 'folder') as DbWriteOk<FolderRow>).value;
    final FolderRow trashedFolder = (await foldersDao.create(id: _hx(50), name: 'Old', colorKey: 'blue', iconKey: 'folder') as DbWriteOk<FolderRow>).value;
    final String c1 = await makeDoc(51, folderId: trashedFolder.id);
    final String c2 = await makeDoc(52, folderId: trashedFolder.id);

    await foldersDao.softDelete(trashedFolder.id, nowMs: 3000000);

    // Active folder refused, nothing touched.
    expect(await trashDao.hardDeleteFolders(<String>[activeFolder.id, trashedFolder.id]), isA<HardDeleteRefused>());
    expect(await trashDao.hardDeleteFolders(<String>[_hx(9998)]), isA<HardDeleteRefused>());
    expect((await trashDao.countsAndBytes()).folderCount, 1);

    final HardDeleteOk done = await trashDao.hardDeleteFolders(<String>[trashedFolder.id]) as HardDeleteOk;
    expect(done.deletedFolderIds, <String>[trashedFolder.id]);
    expect(done.deletedDocumentIds.toSet(), <String>{c1, c2});
    expect(done.relativePathsToDelete.length, 6);
    expect((await trashDao.countsAndBytes()).folderCount, 0);
    expect((await trashDao.countsAndBytes()).documentCount, 0);
  });

  test('emptyTrashAll deletes all trashed folders & docs while leaving active docs intact', () async {
    final String activeId = await makeDoc(60);
    final String d1 = await makeDoc(61);
    await trashDao.softDeleteDocuments(<String>[d1], nowMs: 4000000);
    final FolderRow f1 = (await foldersDao.create(name: 'EmptyTrashFolder', colorKey: 'blue', iconKey: 'folder') as DbWriteOk<FolderRow>).value;
    await foldersDao.softDelete(f1.id, nowMs: 4000000);

    final HardDeleteOk res = await trashDao.emptyTrashAll();
    expect(res.deletedDocumentIds, <String>[d1]);
    expect(res.deletedFolderIds, <String>[f1.id]);
    expect(await docsDao.getById(activeId), isNotNull);
    final TrashCountsSnapshot after = await trashDao.countsAndBytes();
    expect(after.documentCount, 0);
    expect(after.folderCount, 0);
  });

  test('purgeExpiredBatch respects 30d - 1ms vs exact 30d, FIFO cap 100, future immunity, and empty folder order', () async {
    const int baseMs = 10 * Duration.millisecondsPerDay;
    const int thirtyDaysMs = 30 * Duration.millisecondsPerDay;

    // 105 docs all deleted at baseMs.
    final List<String> allIds = <String>[
      for (int i = 1; i <= 105; i++) await makeDoc(100 + i, ts: baseMs - 1000),
    ];
    await trashDao.softDeleteDocuments(allIds, nowMs: baseMs);

    // 1 future-deleted doc (deletedAtMs > purge nowMs) must stay untouched.
    final String futureDoc = await makeDoc(300, ts: baseMs);
    await trashDao.softDeleteDocuments(<String>[futureDoc], nowMs: baseMs + thirtyDaysMs + 60000);

    // Empty trashed folder deleted at baseMs.
    final FolderRow expFolder = (await foldersDao.create(id: _hx(400), name: 'ExpEmpty', colorKey: 'blue', iconKey: 'folder', nowMs: baseMs) as DbWriteOk<FolderRow>).value;
    await foldersDao.softDelete(expFolder.id, nowMs: baseMs);

    // 1 ms before 30 days: 0 expired!
    expect(await trashDao.countExpired(baseMs + thirtyDaysMs - 1), 0);
    final TrashPurgeBatchResult tooEarly = await trashDao.purgeExpiredBatch(baseMs + thirtyDaysMs - 1);
    expect(tooEarly.deletedDocuments, 0);
    expect(tooEarly.deletedFolders, 0);

    // Exact 30 days: 105 docs eligible -> batch 1 deletes 100 (smallest id first when equal deletedAtMs), 5 remain.
    expect(await trashDao.countExpired(baseMs + thirtyDaysMs), 105);
    final TrashPurgeBatchResult batch1 = await trashDao.purgeExpiredBatch(baseMs + thirtyDaysMs);
    expect(batch1.deletedDocuments, 100);
    expect(batch1.remainingExpired, 5);
    expect(batch1.deletedFolders, 1);

    // Batch 2 finishes the remaining 5; future doc stays alive in Trash!
    final TrashPurgeBatchResult batch2 = await trashDao.purgeExpiredBatch(baseMs + thirtyDaysMs);
    expect(batch2.deletedDocuments, 5);
    expect(batch2.remainingExpired, 0);
    expect((await trashDao.countsAndBytes()).documentCount, 1);
  });

  test('maxKnownTimestampMs returns 0 when empty and tracks max across documents, folders, tags; DevTrashAging shifts deletedAtMs', () async {
    expect(await trashDao.maxKnownTimestampMs(), 0);
    await tagsDao.createWithLimit(name: 'Peak', colorKey: 'blue', nowMs: 900000000);
    expect(await trashDao.maxKnownTimestampMs(), 900000000);

    final String d1 = await makeDoc(500, ts: 500000000);
    await trashDao.softDeleteDocuments(<String>[d1], nowMs: 1000000000);
    expect(await trashDao.maxKnownTimestampMs(), 1000000000);

    await DevTrashAging.ageTrashForDev(db, days: 5);
    final ({List<FolderRow> folders, List<DocumentRow> documents}) state = await trashDao.listTrashed();
    expect(state.documents.single.deletedAtMs, 1000000000 - 5 * Duration.millisecondsPerDay);
  });
}
