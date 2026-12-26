import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');
String _orig(int docN, int pageN, [String ext = 'jpg']) =>
    VaultLayout.pageOriginal(_hx(docN), _hx(pageN), ext);
String _thumb(int docN, int pageN) =>
    VaultLayout.pageThumb(_hx(docN), _hx(pageN));

void main() {
  late AppDatabase db;
  late FoldersDao foldersDao;
  late DocumentsDao documentsDao;
  int tickMs = 1000000;

  int nextClockMs() {
    tickMs += 1000;
    return tickMs;
  }

  setUp(() {
    tickMs = 1000000;
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    foldersDao = FoldersDao(
      db,
      clockMs: nextClockMs,
      idGenerator: IdGenerator(),
    );
    documentsDao = DocumentsDao(
      db,
      clockMs: nextClockMs,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('FoldersDao CRUD, uniqueness, counts, softDelete & restore', () {
    test('enforces case-insensitive trimmed uniqueness among active folders only', () async {
      final DbWriteResult<FolderRow> first = await foldersDao.create(
        name: '  Client Files  ',
        colorKey: 'indigo',
        iconKey: 'folder',
      );
      expect(first, isA<DbWriteOk<FolderRow>>());
      final FolderRow folder = (first as DbWriteOk<FolderRow>).value;
      expect(folder.name, 'Client Files');
      expect(folder.nameKey, 'client files');

      // Duplicate differing only by case/whitespace rejected.
      final DbWriteResult<FolderRow> dup = await foldersDao.create(
        name: 'CLIENT FILES',
        colorKey: 'orange',
        iconKey: 'work',
      );
      expect(dup, isA<DbWriteDuplicateName<FolderRow>>());

      // Rename to own name with different case/whitespace succeeds.
      final DbWriteResult<FolderRow> selfRename = await foldersDao.rename(
        folder.id,
        'client files',
      );
      expect(selfRename, isA<DbWriteOk<FolderRow>>());

      // Trashed folder name does not block creating a new active folder.
      await foldersDao.softDelete(folder.id);
      final DbWriteResult<FolderRow> reuseAfterTrash = await foldersDao.create(
        name: 'Client Files',
        colorKey: 'emerald',
        iconKey: 'folder',
      );
      expect(reuseAfterTrash, isA<DbWriteOk<FolderRow>>());

      // Restoring old folder while active name exists returns FolderRestoreConflict.
      final FolderRestoreOutcome conflict = await foldersDao.restore(folder.id);
      expect(conflict, isA<FolderRestoreConflict>());

      // Delete blocking folder cleanly removes clash; restore succeeds afterwards.
      final String blockingId = (reuseAfterTrash as DbWriteOk<FolderRow>).value.id;
      await foldersDao.softDelete(blockingId);
      final FolderRestoreOutcome restored = await foldersDao.restore(folder.id);
      expect(restored, isA<FolderRestoreOk>());
    });

    test('supports non-Latin scripts, emoji, restyle, itemCounts, and cascade restore', () async {
      final FolderRow gujarati = ((await foldersDao.create(
        name: 'ગુજરાતી દસ્તાવેજો 📂',
        colorKey: 'amber',
        iconKey: 'star',
      )) as DbWriteOk<FolderRow>).value;
      final FolderRow arabic = ((await foldersDao.create(
        name: 'الملفات العربية हिन्दी',
        colorKey: 'sky',
        iconKey: 'book',
      )) as DbWriteOk<FolderRow>).value;

      final FolderRow? restyled = await foldersDao.restyle(
        gujarati.id,
        colorKey: 'rose',
        iconKey: 'lock',
      );
      expect(restyled?.colorKey, 'rose');
      expect(restyled?.iconKey, 'lock');

      await documentsDao.createWithPages(
        title: 'Doc 1',
        folderId: gujarati.id,
        nowMs: 2000,
      );
      final DocumentRow doc2 = ((await documentsDao.createWithPages(
        title: 'Doc 2',
        folderId: gujarati.id,
        nowMs: 3000,
      )) as DbWriteOk<DocumentRow>).value;
      // Manually trash doc2 separately so folder restore must NOT restore it.
      await db.customStatement(
        'UPDATE documents SET deleted_at_ms = ? WHERE id = ?',
        <Object>[4000, doc2.id],
      );

      final Map<String, int> counts = await foldersDao.itemCounts();
      expect(counts[gujarati.id], 1);
      expect(counts.containsKey(arabic.id), isFalse);

      final int trashedCount = await foldersDao.softDelete(gujarati.id);
      expect(trashedCount, 1);
      expect((await foldersDao.listActive()).length, 1);

      final FolderRestoreOutcome outcome = await foldersDao.restore(gujarati.id);
      expect(outcome, isA<FolderRestoreOk>());
      final FolderRestoreOk ok = outcome as FolderRestoreOk;
      expect(ok.restoredDocumentIds.length, 1);
      expect(await documentsDao.countActive(), 1);
    });

    test('accepts names up to 200 chars and rejects >200 or empty', () async {
      final String max200 = 'a' * 200;
      expect(
        await foldersDao.create(name: max200, colorKey: 'indigo', iconKey: 'folder'),
        isA<DbWriteOk<FolderRow>>(),
      );
      expect(
        await foldersDao.create(name: 'a' * 201, colorKey: 'indigo', iconKey: 'folder'),
        isA<DbWriteInvalid<FolderRow>>(),
      );
      expect(
        await foldersDao.create(name: '   ', colorKey: 'indigo', iconKey: 'folder'),
        isA<DbWriteInvalid<FolderRow>>(),
      );
    });
  });

  group('DocumentsDao transactions, sort modes, streams & duplicate', () {
    test('createWithPages rolls back completely when page constraint fails', () async {
      final FolderRow f = ((await foldersDao.create(
        name: 'Work',
        colorKey: 'indigo',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;

      await expectLater(
        () => documentsDao.createWithPages(
          title: 'Broken Doc',
          folderId: f.id,
          pages: <NewPageInput>[
            NewPageInput(originalRelPath: _orig(1, 1), sizeBytes: 100),
            NewPageInput(originalRelPath: _orig(1, 2), sizeBytes: 100),
            const NewPageInput(originalRelPath: '', sizeBytes: 100),
          ],
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is InvalidDataFailure,
          ),
        ),
      );

      // Hostile path traversal / backslash / non-vault paths also rejected.
      await expectLater(
        () => documentsDao.createWithPages(
          title: 'Bad Path Doc',
          folderId: f.id,
          pages: const <NewPageInput>[
            NewPageInput(originalRelPath: '../escape.jpg', sizeBytes: 100),
          ],
        ),
        throwsA(
          predicate<Object>(
            (Object e) => e is AppException && e.failure is InvalidDataFailure,
          ),
        ),
      );

      expect(await documentsDao.countActive(), 0);
      final int pageRows = (await db.select(db.pages).get()).length;
      expect(pageRows, 0);
    });

    test('enforces per-folder uniqueness and reports only clashing ids on move', () async {
      final FolderRow folderA = ((await foldersDao.create(
        name: 'Folder A',
        colorKey: 'indigo',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;
      final FolderRow folderB = ((await foldersDao.create(
        name: 'Folder B',
        colorKey: 'orange',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;

      final DocumentRow aDoc = ((await documentsDao.createWithPages(
        title: 'Invoice',
        folderId: folderA.id,
      )) as DbWriteOk<DocumentRow>).value;
      final DocumentRow aDoc2 = ((await documentsDao.createWithPages(
        title: 'Receipt',
        folderId: folderA.id,
      )) as DbWriteOk<DocumentRow>).value;
      await documentsDao.createWithPages(
        title: 'INVOICE',
        folderId: folderB.id,
      );

      // Move both into Folder B: 'Invoice' clashes with 'INVOICE'; 'Receipt' moves.
      final MoveDocumentsOutcome moved = await documentsDao.move(
        <String>[aDoc.id, aDoc2.id],
        folderB.id,
      );
      expect(moved.movedIds, <String>[aDoc2.id]);
      expect(moved.skippedClashIds, <String>[aDoc.id]);
    });

    test('supports all 6 sort modes, ties, pagination, favourites, tags & watch stream', () async {
      final FolderRow f = ((await foldersDao.create(
        name: 'Vault',
        colorKey: 'indigo',
        iconKey: 'folder',
      )) as DbWriteOk<FolderRow>).value;

      final DocumentRow dBeta = ((await documentsDao.createWithPages(
        title: 'beta',
        isFavorite: true,
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(2, 1), sizeBytes: 500),
          NewPageInput(originalRelPath: _orig(2, 2), sizeBytes: 500),
        ],
        nowMs: 2000,
      )) as DbWriteOk<DocumentRow>).value;
      final DocumentRow dAlpha = ((await documentsDao.createWithPages(
        title: 'Alpha',
        folderId: f.id,
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(3, 1), sizeBytes: 3000),
        ],
        nowMs: 2000, // intentional tie on modifiedAtMs
      )) as DbWriteOk<DocumentRow>).value;
      final DocumentRow dGamma = ((await documentsDao.createWithPages(
        title: 'Gamma',
        pages: <NewPageInput>[
          NewPageInput(originalRelPath: _orig(4, 1), sizeBytes: 100),
          NewPageInput(originalRelPath: _orig(4, 2), sizeBytes: 100),
          NewPageInput(originalRelPath: _orig(4, 3), sizeBytes: 100),
        ],
        nowMs: 5000,
      )) as DbWriteOk<DocumentRow>).value;

      // Equal dates are ordered by name, whatever the ids are.
      final List<DocumentRow> tieCheck = await documentsDao.listActive(
        const DocListQuery(
          sortBy: DocSortColumn.dateModified,
          direction: SortDirection.desc,
        ),
      );
      expect(tieCheck.first.id, dGamma.id);
      final List<String> expectedTieIds = <String>[dAlpha.id, dBeta.id];
      expect(<String>[tieCheck[1].id, tieCheck[2].id], expectedTieIds);

      // dateOldest
      final List<DocumentRow> oldest = await documentsDao.listActive(
        const DocListQuery(
          sortBy: DocSortColumn.dateModified,
          direction: SortDirection.asc,
        ),
      );
      expect(oldest.last.id, dGamma.id);

      // nameAsc (case-insensitive) & nameDesc
      final List<DocumentRow> nameAsc = await documentsDao.listActive(
        const DocListQuery(sortBy: DocSortColumn.title, direction: SortDirection.asc),
      );
      expect(nameAsc.map((DocumentRow d) => d.title).toList(), <String>['Alpha', 'beta', 'Gamma']);
      final List<DocumentRow> nameDesc = await documentsDao.listActive(
        const DocListQuery(sortBy: DocSortColumn.title, direction: SortDirection.desc),
      );
      expect(nameDesc.map((DocumentRow d) => d.title).toList(), <String>['Gamma', 'beta', 'Alpha']);

      // sizeLargest & pagesMost & pagination
      final List<DocumentRow> sizeDesc = await documentsDao.listActive(
        const DocListQuery(
          sortBy: DocSortColumn.sizeBytes,
          direction: SortDirection.desc,
          limit: 1,
          offset: 1,
        ),
      );
      expect(sizeDesc.single.id, dBeta.id);

      final List<DocumentRow> pagesDesc = await documentsDao.listActive(
        const DocListQuery(sortBy: DocSortColumn.pageCount, direction: SortDirection.desc),
      );
      expect(pagesDesc.first.id, dGamma.id);

      // onlyFavourites & folder filters
      expect(
        (await documentsDao.listActive(const DocListQuery(onlyFavourites: true))).single.id,
        dBeta.id,
      );
      expect(
        (await documentsDao.listActive(
          const DocListQuery(folderFilter: DocFolderFilter.rootOnly()),
        )).length,
        2,
      );
      expect(
        (await documentsDao.listActive(
          DocListQuery(folderFilter: DocFolderFilter.inFolder(f.id)),
        )).single.id,
        dAlpha.id,
      );

      // tagId filter
      await db.customStatement(
        "INSERT INTO tags (id, name, name_key, color_key, created_at_ms) VALUES ('tag1', 'Tax', 'tax', 'amber', 100)",
      );
      await db.customStatement(
        'INSERT INTO document_tags (document_id, tag_id) VALUES (?, ?)',
        <Object>[dAlpha.id, 'tag1'],
      );
      expect(
        (await documentsDao.listActive(const DocListQuery(tagId: 'tag1'))).single.id,
        dAlpha.id,
      );

      // markOpened + recent() + watchActive reactive stream
      final Stream<List<DocumentRow>> stream = documentsDao.watchActive(
        const DocListQuery(sortBy: DocSortColumn.dateModified, direction: SortDirection.desc),
      );
      expectLater(
        stream,
        emitsInOrder(<Matcher>[
          hasLength(3),
          anyElement((DocumentRow r) => r.id == dBeta.id && r.lastOpenedAtMs == 9000),
          anyElement((DocumentRow r) => r.id == dAlpha.id && r.isFavorite == true),
        ]),
      );

      await documentsDao.markOpened(dBeta.id, nowMs: 9000);
      expect((await documentsDao.recent(1)).single.id, dBeta.id);
      await documentsDao.setFavourite(<String>[dAlpha.id], true);
    });

    test('planDuplicate + commitDuplicate enforce distinct new paths, uniqueness, and atomic rollback', () async {
      final DocumentRow orig = ((await documentsDao.createWithPages(
        id: _hx(10),
        title: 'Contract',
        pages: <NewPageInput>[
          NewPageInput(
            originalRelPath: _orig(10, 1),
            thumbRelPath: _thumb(10, 1),
            sizeBytes: 400,
          ),
          NewPageInput(
            originalRelPath: _orig(10, 2),
            thumbRelPath: _thumb(10, 2),
            sizeBytes: 600,
          ),
        ],
      )) as DbWriteOk<DocumentRow>).value;

      final DuplicatePlan? plan1 = await documentsDao.planDuplicate(orig.id);
      expect(plan1, isNotNull);
      expect(plan1!.copyTitle, 'Contract (copy)');
      final List<PageRow> srcPages = plan1.sourcePages.cast<PageRow>();

      // Rejects invalid path.
      final DbWriteResult<DocumentRow> badPath = await documentsDao.commitDuplicate(
        plan1,
        _hx(11),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(101),
            originalRelPath: 'not/a/vault/path.jpg',
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(102),
            originalRelPath: _orig(11, 102),
          ),
        ],
      );
      expect(badPath, isA<DbWriteInvalid<DocumentRow>>());
      expect(await documentsDao.countActive(), 1);

      // Rejects source-equal path (even on thumb slot).
      final DbWriteResult<DocumentRow> sameAsSource =
          await documentsDao.commitDuplicate(
        plan1,
        _hx(11),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(101),
            originalRelPath: srcPages[0].originalRelPath,
            thumbRelPath: _thumb(11, 101),
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(102),
            originalRelPath: _orig(11, 102),
            thumbRelPath: _thumb(11, 102),
          ),
        ],
      );
      expect(sameAsSource, isA<DbWriteInvalid<DocumentRow>>());
      expect(await documentsDao.countActive(), 1);

      // Rejects duplicate new path shared between two copied pages.
      final String sharedPath = _orig(11, 101);
      final DbWriteResult<DocumentRow> sharedInside =
          await documentsDao.commitDuplicate(
        plan1,
        _hx(11),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(101),
            originalRelPath: sharedPath,
            thumbRelPath: _thumb(11, 101),
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(102),
            originalRelPath: sharedPath,
            thumbRelPath: _thumb(11, 102),
          ),
        ],
      );
      expect(sharedInside, isA<DbWriteInvalid<DocumentRow>>());
      expect(await documentsDao.countActive(), 1);

      // Valid commitDuplicate creates distinct document and distinct page paths.
      final DbWriteResult<DocumentRow> ok1 = await documentsDao.commitDuplicate(
        plan1,
        _hx(11),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(101),
            originalRelPath: _orig(11, 101),
            thumbRelPath: _thumb(11, 101),
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(102),
            originalRelPath: _orig(11, 102),
            thumbRelPath: _thumb(11, 102),
          ),
        ],
      );
      expect(ok1, isA<DbWriteOk<DocumentRow>>());
      final DocumentRow copy1 = (ok1 as DbWriteOk<DocumentRow>).value;
      expect(copy1.title, 'Contract (copy)');
      expect(copy1.pageCount, 2);
      expect(copy1.sizeBytes, 1000);

      // Second plan picks "(copy 2)", and committing twice with stale plan refuses duplicate title.
      final DuplicatePlan plan2 = (await documentsDao.planDuplicate(orig.id))!;
      expect(plan2.copyTitle, 'Contract (copy 2)');
      final DbWriteResult<DocumentRow> ok2 = await documentsDao.commitDuplicate(
        plan2,
        _hx(12),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(201),
            originalRelPath: _orig(12, 201),
            thumbRelPath: _thumb(12, 201),
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(202),
            originalRelPath: _orig(12, 202),
            thumbRelPath: _thumb(12, 202),
          ),
        ],
      );
      expect(ok2, isA<DbWriteOk<DocumentRow>>());

      // Repeating plan2 fails title uniqueness cleanly inside transaction.
      final DbWriteResult<DocumentRow> raceConflict =
          await documentsDao.commitDuplicate(
        plan2,
        _hx(13),
        <DuplicatePageCopy>[
          DuplicatePageCopy(
            sourcePageId: srcPages[0].id,
            newPageId: _hx(301),
            originalRelPath: _orig(13, 301),
            thumbRelPath: _thumb(13, 301),
          ),
          DuplicatePageCopy(
            sourcePageId: srcPages[1].id,
            newPageId: _hx(302),
            originalRelPath: _orig(13, 302),
            thumbRelPath: _thumb(13, 302),
          ),
        ],
      );
      expect(raceConflict, isA<DbWriteDuplicateName<DocumentRow>>());
      expect(await documentsDao.getById(_hx(13)), isNull);
    });
  });
}
