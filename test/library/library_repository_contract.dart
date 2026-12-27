import 'dart:async';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/features/home/domain/library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/library/domain/document_details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/features/settings/domain/app_date_formatter.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';

typedef LibraryRepoFactory =
    Future<LibraryRepository> Function({DateTime Function()? clock});
typedef PageInputSeeder =
    Future<List<LibraryPageInput>> Function(String docId, int pageCount);

/// Shared contract suite executed identically against [InMemoryLibraryRepository]
/// and [DatabaseLibraryRepository].
void defineLibraryRepositoryContractSuite({
  required String suiteName,
  required LibraryRepoFactory createRepository,
  PageInputSeeder? seedPages,
  bool supportsDbRestore = false,
  bool supportsLiveStreamsOnSubscribe = true,
}) {
  Future<List<LibraryPageInput>> makePages(String docId, int count) async {
    if (seedPages != null) return seedPages(docId, count);
    return <LibraryPageInput>[
      for (int i = 0; i < count; i++)
        LibraryPageInput(
          originalRelPath: 'docs/$docId/orig_$i.jpg',
          processedRelPath: 'docs/$docId/proc_$i.jpg',
          thumbRelPath: 'docs/$docId/thumb_$i.jpg',
          widthPx: 1200,
          heightPx: 1600,
          sizeBytes: 1024 * (i + 1),
        ),
    ];
  }

  group(suiteName, () {
    test('folders in folders: names, counts, moving, three levels', () async {
      final LibraryRepository repo = await createRepository();
      addTearDown(repo.dispose);
      Future<ScanFolder> make(String name, [String? parentId]) =>
          repo.createFolder(
            name: name,
            categoryColorKey: 'indigo',
            iconKey: 'folder',
            parentId: parentId,
          );
      final ScanFolder work = await make('Work');
      final ScanFolder bills = await make('Bills', work.id);
      final ScanFolder year = await make('2026', bills.id);
      // The same name is free in another place, taken in the same one.
      final ScanFolder other = await make('bills');
      await expectLater(
        make('BILLS', work.id),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        repo.renameFolder(other.id, 'Work'),
        throwsA(isA<AppException>()),
      );
      final ScanDocument doc = await repo.createDocumentFromPageFiles(
        id: '0000000000000000000000000000a001',
        title: 'Power',
        folderId: year.id,
        pages: await makePages('0000000000000000000000000000a001', 1),
      );
      expect(doc.folderId, year.id);
      expect((await repo.getFolder(work.id))!.itemCount, 1);
      expect((await repo.getFolder(year.id))!.itemCount, 1);
      expect((await repo.getFolder(year.id))!.parentId, bills.id);

      for (final String into in <String>[work.id, bills.id, year.id]) {
        await expectLater(
          repo.moveFolder(work.id, into),
          throwsA(isA<AppException>()),
        );
      }
      await expectLater(
        repo.moveFolder(bills.id, null),
        throwsA(isA<AppException>()),
        reason: 'the name is taken at the top',
      );
      await repo.moveFolder(year.id, other.id);
      expect((await repo.getFolder(year.id))!.parentId, other.id);
      expect((await repo.getFolder(bills.id))!.itemCount, 0);
      expect(await repo.undoLast(), isTrue);
      expect((await repo.getFolder(year.id))!.parentId, bills.id);

      expect(await repo.softDeleteFolder(work.id), 1);
      expect((await repo.listFolders()).single.id, other.id);
      expect(await repo.getDocument(doc.id), isNull);
      expect(await repo.undoLast(), isTrue);
      expect((await repo.listFolders()).length, 4);
      expect((await repo.getFolder(year.id))!.parentId, bills.id);
      expect((await repo.getDocument(doc.id))!.folderId, year.id);
    });

    test('folder CRUD, validation, restyle, itemCount, and softDelete', () async {
      final LibraryRepository repo = await createRepository();
      addTearDown(repo.dispose);

      final ScanFolder f1 = await repo.createFolder(
        name: 'Work Docs',
        categoryColorKey: 'indigo',
        iconKey: 'folder',
      );
      expect(f1.name, 'Work Docs');
      expect(f1.itemCount, 0);

      await expectLater(
        repo.createFolder(
          name: '  work docs ',
          categoryColorKey: 'teal',
          iconKey: 'folder',
        ),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        repo.createFolder(
          name: 'bad/name',
          categoryColorKey: 'teal',
          iconKey: 'folder',
        ),
        throwsA(isA<AppException>()),
      );

      await repo.renameFolder(f1.id, 'Client Work');
      final ScanFolder? reloaded = await repo.getFolder(f1.id);
      expect(reloaded?.name, 'Client Work');

      await repo.updateFolderStyle(
        f1.id,
        name: 'Client Archive',
        categoryColorKey: 'emerald',
        iconKey: 'work',
      );
      final ScanFolder? restyled = await repo.getFolder(f1.id);
      expect(restyled?.name, 'Client Archive');
      expect(restyled?.categoryColorKey, 'emerald');

      final List<LibraryPageInput> pages = await makePages('seed_f1', 2);
      final ScanDocument fDoc = await repo.createDocumentFromPageFiles(
        title: 'Invoice 1',
        folderId: f1.id,
        pages: pages,
      );
      expect((await repo.getFolder(f1.id))?.itemCount, 1);

      final int removedDocs = await repo.softDeleteFolder(f1.id);
      expect(removedDocs, 1);
      expect(await repo.getFolder(f1.id), isNull);
      expect(await repo.listFolders(), isEmpty);
      expect(await repo.getDocument(fDoc.id), isNull);
    });

    test('createDocumentFromPageFiles, rename uniqueness, and move clash reporting', () async {
      final LibraryRepository repo = await createRepository();
      addTearDown(repo.dispose);

      final ScanFolder f = await repo.createFolder(
        name: 'Taxes',
        categoryColorKey: 'amber',
        iconKey: 'receipt',
      );

      final ScanDocument rootDoc = await repo.createDocumentFromPageFiles(
        title: 'Receipt',
        pages: await makePages('seed_a', 2),
      );
      final ScanDocument inFolderDoc = await repo.createDocumentFromPageFiles(
        title: 'Receipt', // Same name allowed in distinct folder
        folderId: f.id,
        pages: await makePages('seed_b', 1),
      );
      final ScanDocument extraRoot = await repo.createDocumentFromPageFiles(
        title: 'W2 Form',
        pages: await makePages('seed_c', 1),
      );

      final List<LibraryPageRecord> loadedPages = await repo.listPages(
        rootDoc.id,
      );
      expect(loadedPages, hasLength(2));
      expect(loadedPages[0].pageIndex, 0);
      expect(loadedPages[1].pageIndex, 1);

      await expectLater(
        repo.renameDocument(rootDoc.id, 'w2 form'),
        throwsA(isA<AppException>()),
      );
      await repo.renameDocument(inFolderDoc.id, 'Receipt'); // same name own id ok

      final LibraryMoveResult moveRes = await repo.moveDocuments(
        <String>{rootDoc.id, extraRoot.id},
        f.id,
      );
      expect(moveRes.movedIds, <String>[extraRoot.id]);
      expect(moveRes.skippedClashIds, <String>[rootDoc.id]);
      expect((await repo.getDocument(extraRoot.id))?.folderId, f.id);
      expect((await repo.getDocument(rootDoc.id))?.folderId, isNull);
    });

    test('all 6 SortOptions, pagination, favourites, lock, markOpened & details', () async {
      DateTime now = DateTime(2026, 11, 10, 12, 0);
      final LibraryRepository repo = await createRepository(clock: () => now);
      addTearDown(repo.dispose);

      final ScanDocument alpha = await repo.createDocumentFromPageFiles(
        title: 'Alpha',
        pages: await makePages('seed_alpha', 1),
      );
      now = now.add(const Duration(minutes: 5));
      final ScanDocument zeta = await repo.createDocumentFromPageFiles(
        title: 'Zeta',
        pages: await makePages('seed_zeta', 5),
        isFavorite: true,
      );
      now = now.add(const Duration(minutes: 5));
      final ScanDocument beta = await repo.createDocumentFromPageFiles(
        title: 'Beta',
        pages: await makePages('seed_beta', 3),
      );

      final List<ScanDocument> newest = await repo.listDocuments(
        sortOption: SortOption.dateNewest,
      );
      expect(newest.map((d) => d.id), <String>[
        beta.id,
        zeta.id,
        alpha.id,
      ]);

      final List<ScanDocument> oldest = await repo.listDocuments(
        sortOption: SortOption.dateOldest,
      );
      expect(oldest.map((d) => d.id), <String>[
        alpha.id,
        zeta.id,
        beta.id,
      ]);

      final List<ScanDocument> asc = await repo.listDocuments(
        sortOption: SortOption.nameAsc,
      );
      expect(asc.map((d) => d.title), <String>['Alpha', 'Beta', 'Zeta']);

      final List<ScanDocument> desc = await repo.listDocuments(
        sortOption: SortOption.nameDesc,
      );
      expect(desc.map((d) => d.title), <String>['Zeta', 'Beta', 'Alpha']);

      final List<ScanDocument> byPages = await repo.listDocuments(
        sortOption: SortOption.pagesMost,
      );
      expect(byPages.map((d) => d.id), <String>[
        zeta.id,
        beta.id,
        alpha.id,
      ]);

      final List<ScanDocument> bySize = await repo.listDocuments(
        sortOption: SortOption.sizeLargest,
      );
      expect(bySize.map((d) => d.id), <String>[
        zeta.id,
        beta.id,
        alpha.id,
      ]);

      final List<ScanDocument> paged = await repo.listDocuments(
        sortOption: SortOption.nameAsc,
        limit: 1,
        offset: 1,
      );
      expect(paged.map((d) => d.id), <String>[beta.id]);

      final List<ScanDocument> favs = await repo.listDocuments(
        onlyFavourites: true,
      );
      expect(favs.map((d) => d.id), <String>[zeta.id]);

      final bool toggled = await repo.toggleFavourite(<String>{alpha.id});
      expect(toggled, isTrue);
      expect((await repo.getDocument(alpha.id))?.isFavorite, isTrue);

      await repo.setLocked(<String>{alpha.id}, true);
      expect((await repo.getDocument(alpha.id))?.isLocked, isTrue);

      final ScanDocument beforeOpen = (await repo.getDocument(alpha.id))!;
      final AppDateFormatter dates = AppDateFormatter(
        SettingsDateTimeFormat.format1,
      );
      final List<DocumentDetailsGroup> detailsBefore = buildDocumentDetails(
        document: beforeOpen,
        folderName: null,
        tags: const [],
        dates: dates,
        now: now,
      );
      expect(
        detailsBefore[1].rows.map((r) => '${r.label}:${r.value}'),
        contains('Last opened:Never'),
      );

      // Clock skew check: document newer than clock renders 'Just now'.
      expect(
        dates.relativeDate(
          beforeOpen.modifiedAt,
          now: beforeOpen.modifiedAt.subtract(const Duration(hours: 2)),
        ),
        'Just now',
      );
      // Same-day delta <1d renders 'Today'.
      expect(
        dates.relativeDate(beforeOpen.modifiedAt, now: now),
        'Today',
      );

      now = now.add(const Duration(minutes: 10));
      await repo.markOpened(alpha.id);
      final ScanDocument afterOpen = (await repo.getDocument(alpha.id))!;
      expect(afterOpen.lastOpenedAt, isNotNull);
    });

    test('softDeleteDocuments, undoLast, duplicate, and merge keep/delete', () async {
      final LibraryRepository repo = await createRepository();
      addTearDown(repo.dispose);

      final ScanDocument doc1 = await repo.createDocumentFromPageFiles(
        title: 'Scan One',
        pages: await makePages('seed_1', 2),
      );
      final ScanDocument doc2 = await repo.createDocumentFromPageFiles(
        title: 'Scan Two',
        pages: await makePages('seed_2', 3),
      );
      final int initialTotal = await repo.totalActiveSizeBytes();
      expect(initialTotal, greaterThan(0));

      final List<ScanDocument> dupes = await repo.duplicateDocuments(<String>{
        doc1.id,
      });
      expect(dupes, hasLength(1));
      expect(dupes.first.title, 'Scan One (copy)');
      expect(dupes.first.pageCount, 2);
      expect(await repo.listPages(dupes.first.id), hasLength(2));
      expect(
        await repo.totalActiveSizeBytes(),
        greaterThan(initialTotal),
      );

      final List<ScanDocument> dupes2 = await repo.duplicateDocuments(<String>{
        doc1.id,
      });
      expect(dupes2.first.title, 'Scan One (copy 2)');

      final int deletedCount = await repo.softDeleteDocuments(<String>{
        dupes.first.id,
        dupes2.first.id,
      });
      expect(deletedCount, 2);
      expect(await repo.getDocument(dupes.first.id), isNull);

      final bool undoneDelete = await repo.undoLast();
      expect(undoneDelete, isTrue);
      expect(await repo.getDocument(dupes.first.id), isNotNull);
      expect(await repo.getDocument(dupes2.first.id), isNotNull);

      final ScanDocument? mergedKeep = await repo.mergeDocuments(
        <String>[doc1.id, doc2.id],
        name: 'Combined Keep',
        keepOriginals: true,
      );
      expect(mergedKeep, isNotNull);
      expect(mergedKeep!.pageCount, 5);
      expect(await repo.listPages(mergedKeep.id), hasLength(5));
      expect(await repo.getDocument(doc1.id), isNotNull);
      expect(await repo.getDocument(doc2.id), isNotNull);

      final ScanDocument? mergedDrop = await repo.mergeDocuments(
        <String>[doc1.id, doc2.id],
        name: 'Combined Drop',
        keepOriginals: false,
      );
      expect(mergedDrop, isNotNull);
      expect(mergedDrop!.pageCount, 5);
      expect(await repo.getDocument(doc1.id), isNull);
      expect(await repo.getDocument(doc2.id), isNull);

      final bool undoneMerge = await repo.undoLast();
      expect(undoneMerge, isTrue);
      expect(await repo.getDocument(mergedDrop.id), isNull);
      expect(await repo.getDocument(doc1.id), isNotNull);
      expect(await repo.getDocument(doc2.id), isNotNull);

      // Duplicate merged root title fails validation.
      await expectLater(
        repo.mergeDocuments(
          <String>[doc1.id, doc2.id],
          name: 'combined keep',
          keepOriginals: true,
        ),
        throwsA(isA<AppException>()),
      );
    });

    if (supportsLiveStreamsOnSubscribe) {
      test('watchFolders and watchDocuments emit updates on mutations', () async {
        final LibraryRepository repo = await createRepository();
        addTearDown(repo.dispose);

        final List<List<ScanFolder>> folderEvents = <List<ScanFolder>>[];
        final List<List<ScanDocument>> docEvents = <List<ScanDocument>>[];
        final StreamSubscription<List<ScanFolder>> fSub =
            repo.watchFolders().listen(folderEvents.add);
        final StreamSubscription<List<ScanDocument>> dSub =
            repo.watchDocuments().listen(docEvents.add);
        addTearDown(() async {
          await fSub.cancel();
          await dSub.cancel();
        });

        final ScanFolder folder = await repo.createFolder(
          name: 'Live Folder',
          categoryColorKey: 'indigo',
          iconKey: 'folder',
        );
        final ScanDocument liveDoc = await repo.createDocumentFromPageFiles(
          title: 'Live Doc',
          folderId: folder.id,
          pages: await makePages('seed_live', 1),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          folderEvents.any(
            (list) => list.any((f) => f.id == folder.id && f.itemCount == 1),
          ),
          isTrue,
        );
        expect(
          docEvents.any((list) => list.any((d) => d.id == liveDoc.id)),
          isTrue,
        );
      });
    }

    if (supportsDbRestore) {
      test('restoreFolder and restoreDocuments recover trashed items with clash/missing handling', () async {
        final LibraryRepository repo = await createRepository();
        addTearDown(repo.dispose);

        final ScanFolder f = await repo.createFolder(
          name: 'Shared Name',
          categoryColorKey: 'teal',
          iconKey: 'folder',
        );
        final ScanDocument rDoc = await repo.createDocumentFromPageFiles(
          title: 'Doc 1',
          folderId: f.id,
          pages: await makePages('seed_r1', 1),
        );
        await repo.softDeleteFolder(f.id);
        expect(await repo.totalTrashedSizeBytes(), greaterThan(0));

        // Recreate folder with same name so restore hits clash.
        final ScanFolder clash = await repo.createFolder(
          name: 'shared name',
          categoryColorKey: 'indigo',
          iconKey: 'folder',
        );
        final LibraryRestoreResult clashRes = await repo.restoreFolder(f.id);
        expect(clashRes.hasConflict, isTrue);
        expect(clashRes.conflictMessage, contains('already exists'));

        // Delete clashing folder and retry folder restore.
        await repo.softDeleteFolder(clash.id);
        final LibraryRestoreResult okRes = await repo.restoreFolder(f.id);
        expect(okRes.hasConflict, isFalse);
        expect((await repo.getFolder(f.id))?.name, 'Shared Name');
        expect((await repo.getDocument(rDoc.id))?.folderId, f.id);

        // Missing original folder restores document to root.
        await repo.softDeleteDocuments(<String>{rDoc.id});
        await repo.softDeleteFolder(f.id);
        final LibraryRestoreResult orphanRes = await repo.restoreDocuments(
          <String>{rDoc.id},
        );
        expect(orphanRes.restoredToRootIds, contains(rDoc.id));
        expect((await repo.getDocument(rDoc.id))?.folderId, isNull);
      });
    }
  });
}
