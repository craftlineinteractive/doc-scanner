import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/tags_dao_helper.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/tags/domain/tag_rules.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

void main() {
  late FakeLogger fakeLogger;
  late AppLogger previousLogger;

  setUp(() {
    previousLogger = AppLogger.instance;
    fakeLogger = FakeLogger();
    AppLogger.instance = fakeLogger;
  });

  tearDown(() {
    AppLogger.instance = previousLogger;
  });

  Future<({AppDatabase db, Vault vault, DatabaseLibraryRepository repo, TempDirScope temp})>
  openRepo({DateTime Function()? clock}) async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'db_lib_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(77));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final DateTime Function() effectiveClock =
        clock ?? () => DateTime(2026, 11, 10, 12, 0);
    final AppDatabase db = AppDatabase(
      NativeDatabase.memory(setup: registerNaturalOrder),
      clock: effectiveClock,
      idGenerator: ids,
    );
    final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      clock: effectiveClock,
      idGenerator: ids,
    );
    return (db: db, vault: vault, repo: repo, temp: temp);
  }

  test('folder CRUD, counts, validation, softDelete & restore conflict', () async {
    final env = await openRepo();
    addTearDown(() async {
      await env.repo.dispose();
      await env.db.close();
      await env.temp.dispose();
    });

    final ScanFolder f = await env.repo.createFolder(
      name: 'Client Files',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    );
    expect(VaultLayout.isValidHexId(f.id), isTrue);
    expect((await env.repo.getFolder(f.id))?.itemCount, 0);

    await expectLater(
      env.repo.createFolder(
        name: ' client files ',
        categoryColorKey: 'teal',
        iconKey: 'folder',
      ),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      env.repo.createFolder(
        id: 'not-32-hex',
        name: 'Bad Id',
        categoryColorKey: 'teal',
        iconKey: 'folder',
      ),
      throwsA(isA<AppException>()),
    );

    await env.repo.updateFolderStyle(
      f.id,
      name: 'Legal Archive',
      categoryColorKey: 'emerald',
      iconKey: 'work',
    );
    expect((await env.repo.getFolder(f.id))?.name, 'Legal Archive');

    await env.repo.createDocumentFromPageFiles(
      title: 'Retainer',
      folderId: f.id,
      pages: const <LibraryPageInput>[],
    );
    expect((await env.repo.getFolder(f.id))?.itemCount, 1);

    expect(await env.repo.softDeleteFolder(f.id), 1);
    expect(await env.repo.getFolder(f.id), isNull);

    // Folder restore clash check
    final ScanFolder clash = await env.repo.createFolder(
      name: 'legal archive',
      categoryColorKey: 'amber',
      iconKey: 'folder',
    );
    final LibraryRestoreResult clashRes = await env.repo.restoreFolder(f.id);
    expect(clashRes.hasConflict, isTrue);
    expect(clashRes.conflictMessage, contains('already exists'));

    await env.repo.softDeleteFolder(clash.id);
    final LibraryRestoreResult okRes = await env.repo.restoreFolder(f.id);
    expect(okRes.hasConflict, isFalse);
    expect((await env.repo.getFolder(f.id))?.itemCount, 1);
  });

  test('createDocumentFromPageFiles verifies files (B4), excludes thumb bytes, sorts & paginates', () async {
    DateTime now = DateTime(2026, 11, 10, 12, 0);
    final env = await openRepo(clock: () => now);
    addTearDown(() async {
      await env.repo.dispose();
      await env.db.close();
      await env.temp.dispose();
    });

    final IdGenerator ids = IdGenerator(Random(99));
    final String docAId = ids.nextId();
    final String pageA1 = ids.nextId();
    final String origRel = VaultLayout.pageOriginal(docAId, pageA1);
    final String procRel = VaultLayout.pageProcessed(docAId, pageA1);
    final String missingThumbRel = VaultLayout.pageThumb(docAId, pageA1);

    await env.vault.writeBytes(origRel, Uint8List(500));
    await env.vault.writeBytes(procRel, Uint8List(300));

    // Missing thumbnail is cleared cleanly rather than throwing.
    final ScanDocument docA = await env.repo.createDocumentFromPageFiles(
      id: docAId,
      title: 'Alpha Contract',
      pages: <LibraryPageInput>[
        LibraryPageInput(
          originalRelPath: origRel,
          processedRelPath: procRel,
          thumbRelPath: missingThumbRel,
          widthPx: 1000,
          heightPx: 1400,
          sizeBytes: 99999, // ignored: DB sums orig + proc (500 + 300 = 800)
        ),
      ],
    );
    expect(docA.sizeBytesExact, 800);
    final List<LibraryPageRecord> aPages = await env.repo.listPages(docA.id);
    expect(aPages.single.sizeBytes, 800);
    expect(aPages.single.thumbRelPath, isNull);

    // Missing original file fails NotFoundFailure.
    final String docMissingId = ids.nextId();
    await expectLater(
      env.repo.createDocumentFromPageFiles(
        id: docMissingId,
        title: 'Broken',
        pages: <LibraryPageInput>[
          LibraryPageInput(
            originalRelPath: VaultLayout.pageOriginal(docMissingId, ids.nextId()),
          ),
        ],
      ),
      throwsA(
        isA<AppException>().having((e) => e.failure, 'failure', isA<NotFoundFailure>()),
      ),
    );

    // Create second doc and test sorts, limits, fav, lock, markOpened
    now = now.add(const Duration(minutes: 10));
    final String docBId = ids.nextId();
    final String bOrig = VaultLayout.pageOriginal(docBId, ids.nextId());
    await env.vault.writeBytes(bOrig, Uint8List(2000));
    final ScanDocument docB = await env.repo.createDocumentFromPageFiles(
      id: docBId,
      title: 'Beta Tax',
      isFavorite: true,
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: bOrig)],
    );

    expect(
      (await env.repo.listDocuments(sortOption: SortOption.sizeLargest))
          .map((d) => d.id)
          .toList(),
      <String>[docB.id, docA.id],
    );
    expect(
      (await env.repo.listDocuments(
        sortOption: SortOption.nameAsc,
        limit: 1,
        offset: 1,
      )).single.id,
      docB.id,
    );
    expect(await env.repo.totalActiveSizeBytes(), 2800);

    await env.repo.setLocked(<String>{docA.id}, true);
    expect((await env.repo.getDocument(docA.id))?.isLocked, isTrue);
    expect(await env.repo.undoLast(), isTrue);
    expect((await env.repo.getDocument(docA.id))?.isLocked, isFalse);

    await env.repo.markOpened(docA.id);
    expect((await env.repo.getDocument(docA.id))?.lastOpenedAt, now);

    // Persistent SQLite tags + privacy log check
    final TagRow workTag =
        (await env.db.tagsDao.createWithLimit(name: 'Work', colorKey: 'indigo')
                as TagWriteOk<TagRow>)
            .value;
    expect(
      await env.repo.assignTagsAsync(<String>{docA.id}, <String, TriChoice>{
        workTag.id: TriChoice.all,
      }),
      isNull,
    );
    expect((await env.repo.getDocument(docA.id))?.tagIds, <String>{workTag.id});
    final String allLogs = fakeLogger.capturedEntries
        .map((e) => '${e.message} ${e.fields}')
        .join('\n');
    expect(allLogs, isNot(contains('Alpha Contract')));
    expect(allLogs, isNot(contains('Beta Tax')));
    expect(allLogs, isNot(contains('Work')));
    expect(allLogs, isNot(contains(origRel)));
  });

  test('streams emit folders, documents, active & trashed byte totals', () async {
    final env = await openRepo();
    addTearDown(() async {
      await env.repo.dispose();
      await env.db.close();
      await env.temp.dispose();
    });

    final List<List<ScanFolder>> foldersLog = <List<ScanFolder>>[];
    final List<List<ScanDocument>> docsLog = <List<ScanDocument>>[];
    final List<int> activeBytesLog = <int>[];
    final List<int> trashedBytesLog = <int>[];

    final subF = env.repo.watchFolders().listen(foldersLog.add);
    final subD = env.repo.watchDocuments().listen(docsLog.add);
    final subAB = env.repo.watchTotalActiveSizeBytes().listen(activeBytesLog.add);
    final subTB = env.repo.watchTotalTrashedSizeBytes().listen(trashedBytesLog.add);
    addTearDown(() async {
      await subF.cancel();
      await subD.cancel();
      await subAB.cancel();
      await subTB.cancel();
    });

    final ScanFolder folder = await env.repo.createFolder(
      name: 'Receipts',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    );
    final String dId = IdGenerator(Random(5)).nextId();
    final String rel = VaultLayout.pageOriginal(dId, IdGenerator(Random(6)).nextId());
    await env.vault.writeBytes(rel, Uint8List(450));
    await env.repo.createDocumentFromPageFiles(
      id: dId,
      title: 'Hotel',
      folderId: folder.id,
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
    );
    await env.repo.softDeleteDocuments(<String>{dId});
    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(foldersLog.any((l) => l.any((f) => f.id == folder.id)), isTrue);
    expect(docsLog.any((l) => l.any((d) => d.id == dId)), isTrue);
    expect(activeBytesLog, containsAll(<int>[450, 0]));
    expect(trashedBytesLog, contains(450));
  });

  test('duplicate copies tags, merge takes deterministic <=10 union, and failure rolls back cleanly', () async {
    final env = await openRepo();
    addTearDown(() async {
      await env.repo.dispose();
      await env.db.close();
      await env.temp.dispose();
    });

    final IdGenerator gen = IdGenerator(Random(91));
    Future<ScanDocument> makeDocWithPage(String title) async {
      final String id = gen.nextId();
      final String rel = VaultLayout.pageOriginal(id, gen.nextId());
      await env.vault.writeBytes(rel, Uint8List(300));
      return env.repo.createDocumentFromPageFiles(
        id: id,
        title: title,
        pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
      );
    }

    final ScanDocument d1 = await makeDocWithPage('Doc1');
    final ScanDocument d2 = await makeDocWithPage('Doc2');
    final List<TagRow> tagRows = <TagRow>[];
    for (int i = 0; i < 12; i++) {
      final TagRow t =
          (await env.db.tagsDao.createWithLimit(
                    name: 'Tag${i.toString().padLeft(2, '0')}',
                    colorKey: 'blue',
                    nowMs: 1000 + i * 10,
                  )
                  as TagWriteOk<TagRow>)
              .value;
      tagRows.add(t);
    }
    await env.repo.assignTagsAsync(<String>{d1.id}, <String, TriChoice>{
      for (int i = 0; i < 6; i++) tagRows[i].id: TriChoice.all,
    });
    await env.repo.assignTagsAsync(<String>{d2.id}, <String, TriChoice>{
      for (int i = 6; i < 12; i++) tagRows[i].id: TriChoice.all,
    });

    // Duplicate copies d1's 6 tags atomically.
    final List<ScanDocument> dups = await env.repo.duplicateDocuments(<String>{d1.id});
    expect(dups.single.tagIds, tagRows.take(6).map((t) => t.id).toSet());

    // Merge unions 12 -> capped deterministically at first 10.
    final ScanDocument? merged = await env.repo.mergeDocuments(
      <String>[d1.id, d2.id],
      name: 'Combined',
      keepOriginals: true,
    );
    expect(merged, isNotNull);
    expect(merged!.tagIds.length, 10);
    expect(merged.tagIds, tagRows.take(10).map((t) => t.id).toSet());

    // Collision name during merge rolls back Vault copies and DB links cleanly.
    final int filesBefore = (await env.vault.listAreaFiles('docs')).length;
    await expectLater(
      env.repo.mergeDocuments(<String>[d1.id, d2.id], name: 'Combined', keepOriginals: true),
      throwsA(isA<AppException>()),
    );
    expect((await env.vault.listAreaFiles('docs')).length, filesBefore);
  });
}
