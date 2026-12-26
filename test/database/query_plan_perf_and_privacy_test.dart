import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/daos/tags_dao.dart';
import 'package:docscanner/core/database/daos/trash_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/database_selftest.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_logger.dart';
import 'package:docscanner/core/database/natural_order.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
  });

  tearDown(() async {
    AppLogger.resetInstance();
    await db.close();
  });

  test('EXPLAIN QUERY PLAN uses indexes and avoids full SCAN of documents', () async {
    await db.customSelect('SELECT 1').get();

    final Map<String, ({String sql, String expectedIndex})> plans =
        <String, ({String sql, String expectedIndex})>{
          'root_by_date': (
            sql:
                'EXPLAIN QUERY PLAN SELECT * FROM documents WHERE deleted_at_ms IS NULL AND folder_id IS NULL ORDER BY modified_at_ms DESC, id ASC LIMIT 50',
            expectedIndex: 'idx_docs_active_folder_mod',
          ),
          'favourites': (
            sql:
                'EXPLAIN QUERY PLAN SELECT * FROM documents WHERE deleted_at_ms IS NULL AND is_favorite = 1 ORDER BY modified_at_ms DESC, id ASC',
            expectedIndex: 'idx_docs_active_fav_mod',
          ),
          'by_title': (
            sql:
                'EXPLAIN QUERY PLAN SELECT * FROM documents WHERE deleted_at_ms IS NULL ORDER BY title_key ASC, id ASC',
            expectedIndex: 'idx_docs_active_title',
          ),
          'folder_counts': (
            sql:
                'EXPLAIN QUERY PLAN SELECT folder_id, COUNT(*) FROM documents WHERE deleted_at_ms IS NULL AND folder_id IS NOT NULL GROUP BY folder_id',
            expectedIndex: 'idx_docs_active_folder_mod',
          ),
        };

    for (final MapEntry<String, ({String sql, String expectedIndex})> entry
        in plans.entries) {
      final rows = await db.customSelect(entry.value.sql).get();
      final String detail = rows
          .map((QueryRow r) => r.read<String>('detail'))
          .join(' | ');
      // ignore: avoid_print
      print('EQP [${entry.key}]: $detail');
      expect(
        detail.contains('SCAN documents'),
        isFalse,
        reason: 'Unexpected full table SCAN for ${entry.key}: $detail',
      );
      expect(
        detail,
        contains(entry.value.expectedIndex),
        reason: 'Expected ${entry.value.expectedIndex} in ${entry.key}: $detail',
      );
    }
  });

  test(
    'inserts 5,000 docs x 4 pages in batch and queries first 50 under 300 ms',
    tags: const <String>['perf'],
    () async {
    final IdGenerator ids = IdGenerator();
    final Stopwatch insertWatch = Stopwatch()..start();

    await db.transaction(() async {
      await db.batch((Batch b) {
        for (int i = 0; i < 5000; i++) {
          final String docId = ids.nextId();
          b.insert(
            db.documents,
            DocumentsCompanion.insert(
              id: docId,
              title: 'Doc $i',
              titleKey: 'doc $i',
              pageCount: const Value<int>(4),
              sizeBytes: Value<int>(4000 + i),
              createdAtMs: 1000000 + i,
              modifiedAtMs: 1000000 + i,
            ),
          );
          for (int p = 0; p < 4; p++) {
            b.insert(
              db.pages,
              PagesCompanion.insert(
                id: ids.nextId(),
                documentId: docId,
                pageIndex: p,
                originalRelPath: 'docs/$i/p$p.jpg',
                widthPx: 1200,
                heightPx: 1600,
                sizeBytes: 1000 + p,
                createdAtMs: 1000000 + i,
              ),
            );
          }
        }
      });
    });
    insertWatch.stop();

    final DocumentsDao docsDao = DocumentsDao(db, clockMs: () => 9999999);
    final Stopwatch queryWatch = Stopwatch()..start();
    final List<DocumentRow> firstPage = await docsDao.listActive(
      const DocListQuery(
        folderFilter: DocFolderFilter.rootOnly(),
        sortBy: DocSortColumn.dateModified,
        direction: SortDirection.desc,
        limit: 50,
      ),
    );
    queryWatch.stop();

    // ignore: avoid_print
    print(
      'PERF: inserted 5000 docs + 20000 pages in ${insertWatch.elapsedMilliseconds} ms; '
      'first-50 query took ${queryWatch.elapsedMilliseconds} ms',
    );
    expect(firstPage.length, 50);
    expect(firstPage.first.title, 'Doc 4999');
    expect(queryWatch.elapsedMilliseconds, lessThan(300));
  });

  test('FakeLogger receives zero recognizable folder, doc, or tag names', () async {
    final FakeLogger logger = FakeLogger();
    AppLogger.instance = logger;

    const String secretFolder = 'SECRET_FOLDER_ZZZ_991';
    const String secretDoc = 'SECRET_DOC_QQQ_882';
    const String secretTag = 'SECRET_TAG_WWW_773';

    int clock = 50000;
    int tick() => clock += 1000;

    final FoldersDao folders = FoldersDao(db, clockMs: tick);
    final DocumentsDao docs = DocumentsDao(db, clockMs: tick);
    final TagsDao tags = TagsDao(db, clockMs: tick);
    final TrashDao trash = TrashDao(db, clockMs: tick);

    final FolderRow f = ((await folders.create(
      name: secretFolder,
      colorKey: 'indigo',
      iconKey: 'folder',
    )) as DbWriteOk<FolderRow>).value;
    final DocumentRow d = ((await docs.createWithPages(
      title: secretDoc,
      folderId: f.id,
      pages: <NewPageInput>[
        NewPageInput(
          originalRelPath: VaultLayout.pageOriginal(f.id, '00000000000000000000000000000001'),
          sizeBytes: 100,
        ),
      ],
    )) as DbWriteOk<DocumentRow>).value;
    final TagRow t = ((await tags.create(
      name: secretTag,
      colorKey: 'rose',
    )) as DbWriteOk<TagRow>).value;
    await tags.assign(<String>[d.id], t.id);
    await docs.rename(d.id, '${secretDoc}_RENAMED');
    final DuplicatePlan plan = (await docs.planDuplicate(d.id))!;
    final String copyDocId = '00000000000000000000000000000099';
    final String copyPageId = '00000000000000000000000000000098';
    await docs.commitDuplicate(
      plan,
      copyDocId,
      <DuplicatePageCopy>[
        DuplicatePageCopy(
          sourcePageId: (plan.sourcePages.single as PageRow).id,
          newPageId: copyPageId,
          originalRelPath: VaultLayout.pageOriginal(copyDocId, copyPageId),
        ),
      ],
    );
    await folders.softDelete(f.id);
    await folders.restore(f.id);
    await trash.softDeleteDocuments(<String>[d.id]);
    await trash.emptyTrash();
    await runDatabaseSelfTest(db);

    for (final LogEntry entry in logger.capturedEntries) {
      final String combined = '${entry.message} ${entry.fields}';
      expect(combined, isNot(contains(secretFolder)));
      expect(combined, isNot(contains(secretDoc)));
      expect(combined, isNot(contains(secretTag)));
    }
  });
}
