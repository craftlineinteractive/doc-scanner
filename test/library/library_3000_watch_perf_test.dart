import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_opener.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/name_validator.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:drift/drift.dart' show Batch, Value;
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

void main() {
  test(
    '3000 documents (2 pages each) query, initial watch emission, and rename re-emission benchmarks',
    tags: const <String>['perf'],
    timeout: const Timeout(Duration(seconds: 60)),
    () async {
      final TempDirScope temp = await TempDirScope.create(prefix: 'lib_3k_perf_');
      final File dbFile = temp.file('perf3k.sqlite');
      final AppDirectories dirs = AppDirectories.fromRoots(
        supportDir: temp.subDir('support', create: true),
        cacheDir: temp.subDir('cache', create: true),
      );
      await dirs.ensureVaultInitialized();
      final IdGenerator ids = IdGenerator(Random(3000));
      final Vault vault = Vault(
        directories: dirs,
        freeSpaceSource: const _UnlimitedFreeSpaceSource(),
        idGenerator: ids,
      );
      final DateTime fixedClock = DateTime(2026, 11, 10, 12, 0);
      final int baseMs = fixedClock.millisecondsSinceEpoch;
      final AppDatabase db = DatabaseOpener.openFileInBackground(
        dbFile,
      );
      final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
        db: db,
        vault: vault,
        clock: () => fixedClock,
        idGenerator: ids,
      );

      addTearDown(() async {
        await repo.dispose();
        await db.close();
        await temp.dispose();
        await Future<void>.delayed(Duration.zero);
      });

      const int docCount = 3000;
      const int pagesPerDoc = 2;
      late String firstDocId;

      await db.transaction(() async {
        await db.batch((Batch b) {
          for (int i = 0; i < docCount; i++) {
            final String docId = ids.nextId();
            if (i == 0) firstDocId = docId;
            final String title = 'Doc ${i + 1}';
            final int ts = baseMs - (i * 1000);
            b.insert(
              db.documents,
              DocumentsCompanion.insert(
                id: docId,
                title: title,
                titleKey: normalizeNameKey(title),
                pageCount: const Value<int>(pagesPerDoc),
                sizeBytes: const Value<int>(2048),
                createdAtMs: ts,
                modifiedAtMs: ts,
              ),
            );
            for (int p = 0; p < pagesPerDoc; p++) {
              final String pageId = ids.nextId();
              b.insert(
                db.pages,
                PagesCompanion.insert(
                  id: pageId,
                  documentId: docId,
                  pageIndex: p,
                  originalRelPath: VaultLayout.pageOriginal(docId, pageId),
                  widthPx: 800,
                  heightPx: 1100,
                  sizeBytes: 1024,
                  createdAtMs: ts,
                ),
              );
            }
          }
        });
      });

      expect(await db.documentsDao.countActive(), docCount);

      // 1. Home first-page query time (target < 300 ms)
      final Stopwatch swFirstPage = Stopwatch()..start();
      final List<ScanDocument> firstPage = await repo.listDocuments(
        rootOnly: true,
        sortOption: SortOption.dateNewest,
        limit: 50,
      );
      swFirstPage.stop();
      expect(firstPage, hasLength(50));

      // 2. First emission of watchDocuments() across 3,000 docs (target < 300 ms)
      final Completer<List<ScanDocument>> firstEmit =
          Completer<List<ScanDocument>>();
      final Completer<List<ScanDocument>> renameEmit =
          Completer<List<ScanDocument>>();
      final Stopwatch swWatchFirst = Stopwatch()..start();
      final Stopwatch swRename = Stopwatch();

      late final StreamSubscription<List<ScanDocument>> sub;
      sub = repo.watchDocuments().listen((List<ScanDocument> list) {
        if (!firstEmit.isCompleted) {
          swWatchFirst.stop();
          firstEmit.complete(list);
        } else if (!renameEmit.isCompleted &&
            list.any((ScanDocument d) => d.id == firstDocId && d.title == 'Renamed Doc 1')) {
          swRename.stop();
          renameEmit.complete(list);
        }
      });
      addTearDown(sub.cancel);

      final List<ScanDocument> initialDocs = await firstEmit.future;
      expect(initialDocs, hasLength(docCount));

      // 3. Re-emission after one document rename (target < 150 ms)
      swRename.start();
      await repo.renameDocument(firstDocId, 'Renamed Doc 1');
      final List<ScanDocument> afterRename = await renameEmit.future;
      expect(afterRename, hasLength(docCount));

      // ignore: avoid_print
      print(
        'PERF_3K: homeFirstPageMs=${swFirstPage.elapsedMilliseconds}, '
        'watchFirstEmitMs=${swWatchFirst.elapsedMilliseconds}, '
        'watchRenameEmitMs=${swRename.elapsedMilliseconds}',
      );

      expect(swFirstPage.elapsedMilliseconds, lessThan(300));
      expect(swWatchFirst.elapsedMilliseconds, lessThan(300));
      expect(swRename.elapsedMilliseconds, lessThan(150));
    },
  );
}
