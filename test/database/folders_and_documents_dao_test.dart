import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/folders_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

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
    db = AppDatabase(NativeDatabase.memory());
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
          pages: const <NewPageInput>[
            NewPageInput(originalRelPath: 'pages/p1.jpg', sizeBytes: 100),
            NewPageInput(originalRelPath: 'pages/p2.jpg', sizeBytes: 100),
            NewPageInput(originalRelPath: '', sizeBytes: 100),
          ],
        ),
        throwsException,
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
        pages: const <NewPageInput>[
          NewPageInput(originalRelPath: 'b1.jpg', sizeBytes: 500),
          NewPageInput(originalRelPath: 'b2.jpg', sizeBytes: 500),
        ],
        nowMs: 2000,
      )) as DbWriteOk<DocumentRow>).value;
      final DocumentRow dAlpha = ((await documentsDao.createWithPages(
        title: 'Alpha',
        folderId: f.id,
        pages: const <NewPageInput>[
          NewPageInput(originalRelPath: 'a1.jpg', sizeBytes: 3000),
        ],
        nowMs: 2000, // intentional tie on modifiedAtMs
      )) as DbWriteOk<DocumentRow>).value;
      final DocumentRow dGamma = ((await documentsDao.createWithPages(
        title: 'Gamma',
        pages: const <NewPageInput>[
          NewPageInput(originalRelPath: 'g1.jpg', sizeBytes: 100),
          NewPageInput(originalRelPath: 'g2.jpg', sizeBytes: 100),
          NewPageInput(originalRelPath: 'g3.jpg', sizeBytes: 100),
        ],
        nowMs: 5000,
      )) as DbWriteOk<DocumentRow>).value;

      // Tie breaking on dateNewest uses id ASC cleanly.
      final List<DocumentRow> tieCheck = await documentsDao.listActive(
        const DocListQuery(
          sortBy: DocSortColumn.dateModified,
          direction: SortDirection.desc,
        ),
      );
      expect(tieCheck.first.id, dGamma.id);
      final List<String> expectedTieIds = <String>[dBeta.id, dAlpha.id]..sort();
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

    test('duplicate creates unique copy title and copies page rows cleanly', () async {
      final DocumentRow orig = ((await documentsDao.createWithPages(
        title: 'Contract',
        pages: const <NewPageInput>[
          NewPageInput(originalRelPath: 'c/p1.jpg', thumbRelPath: 'c/t1.jpg', sizeBytes: 400),
          NewPageInput(originalRelPath: 'c/p2.jpg', thumbRelPath: 'c/t2.jpg', sizeBytes: 600),
        ],
      )) as DbWriteOk<DocumentRow>).value;

      final DocumentRow? copy1 = await documentsDao.duplicate(orig.id);
      expect(copy1?.title, 'Contract (copy)');
      expect(copy1?.pageCount, 2);
      expect(copy1?.sizeBytes, 1000);

      final DocumentRow? copy2 = await documentsDao.duplicate(orig.id);
      expect(copy2?.title, 'Contract (copy 2)');

      final List<PageRow> copiedPages = await (db.select(db.pages)
            ..where(($PagesTable t) => t.documentId.equals(copy1!.id)))
          .get();
      expect(copiedPages.map((PageRow p) => p.originalRelPath).toSet(), <String>{
        'c/p1.jpg',
        'c/p2.jpg',
      });
    });
  });
}
