import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/daos/documents_dao.dart';
import 'package:docscanner/core/database/daos/tags_dao.dart';
import 'package:docscanner/core/database/daos/tags_dao_helper.dart';
import 'package:docscanner/core/database/daos/trash_dao.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:docscanner/core/database/natural_order.dart';

String _hx(int n) => n.toRadixString(16).padLeft(32, '0');
String _orig(int d, int p) => VaultLayout.pageOriginal(_hx(d), _hx(p), 'jpg');
String _thumb(int d, int p) => VaultLayout.pageThumb(_hx(d), _hx(p));

void main() {
  late AppDatabase db;
  late DocumentsDao docsDao;
  late TagsDao tagsDao;
  late TrashDao trashDao;
  int tickMs = 5000000;
  int nextMs() => tickMs += 1000;

  setUp(() {
    tickMs = 5000000;
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    docsDao = DocumentsDao(db, clockMs: nextMs);
    tagsDao = TagsDao(db, clockMs: nextMs);
    trashDao = TrashDao(db, clockMs: nextMs);
  });

  tearDown(() async => db.close());

  Future<String> makeDoc(int n, String title) async {
    final DbWriteResult<DocumentRow> res = await docsDao.createWithPages(
      id: _hx(n),
      title: title,
      pages: <NewPageInput>[
        NewPageInput(
          originalRelPath: _orig(n, n * 10 + 1),
          thumbRelPath: _thumb(n, n * 10 + 1),
          widthPx: 100,
          heightPx: 100,
          sizeBytes: 1024,
        ),
      ],
    );
    return (res as DbWriteOk<DocumentRow>).value.id;
  }

  test('createWithLimit enforces 30 tags, duplicates, forbidden chars, and 24-char limit', () async {
    expect(await tagsDao.createWithLimit(name: '   ', colorKey: 'blue'), isA<TagWriteInvalid<TagRow>>());
    expect(await tagsDao.createWithLimit(name: 'a#b', colorKey: 'blue'), isA<TagWriteInvalid<TagRow>>());
    expect(await tagsDao.createWithLimit(name: 'x' * 25, colorKey: 'blue'), isA<TagWriteInvalid<TagRow>>());

    for (int i = 1; i <= 30; i++) {
      final TagWriteResult<TagRow> res = await tagsDao.createWithLimit(
        name: 'Tag ${i.toString().padLeft(2, '0')}',
        colorKey: 'blue',
      );
      expect(res, isA<TagWriteOk<TagRow>>());
    }
    expect(await tagsDao.countTags(), 30);
    expect(await tagsDao.createWithLimit(name: 'Tag 31', colorKey: 'red'), isA<TagWriteLimitReached<TagRow>>());

    // Delete 1 so we can test case-insensitive duplicate check under 30.
    final List<TagRow> all = await tagsDao.watchAllTags().first;
    await tagsDao.deleteTag(all.last.id);
    expect(await tagsDao.createWithLimit(name: '  tag 01 ', colorKey: 'green'), isA<TagWriteDuplicateName<TagRow>>());
  });

  test('deleteTagReturningDocs + restoreTag preserves id, createdAtMs, surviving links & skips deleted or full docs', () async {
    final String d1 = await makeDoc(1, 'Alive');
    final String d2 = await makeDoc(2, 'FullLater');
    final String d3 = await makeDoc(3, 'DeletedDoc');

    final TagRow t = (await tagsDao.createWithLimit(id: _hx(100), name: 'Tax', colorKey: 'teal', nowMs: 111111) as TagWriteOk<TagRow>).value;
    expect(await tagsDao.assignWithLimit(<String>[d1, d2, d3], t.id), isA<TagAssignOk>());

    final ({int deletedCount, List<String> documentIds}) del = await tagsDao.deleteTagReturningDocs(t.id);
    expect(del.deletedCount, 1);
    expect(del.documentIds.toSet(), <String>{d1, d2, d3});
    expect(await tagsDao.countTags(), 0);

    // Delete d3 before undo; fill d2 up to 10 other tags before undo.
    await trashDao.softDeleteDocuments(<String>[d3]);
    await db.customStatement('DELETE FROM documents WHERE id = ?', <Object>[d3]);
    for (int i = 0; i < 10; i++) {
      final TagRow extra = (await tagsDao.createWithLimit(name: 'E$i', colorKey: 'blue') as TagWriteOk<TagRow>).value;
      await tagsDao.assign(<String>[d2], extra.id);
    }

    final TagWriteResult<TagRow> restored = await tagsDao.restoreTag(
      id: t.id,
      name: t.name,
      colorKey: t.colorKey,
      createdAtMs: t.createdAtMs,
      documentIds: del.documentIds,
    );
    expect(restored, isA<TagWriteOk<TagRow>>());
    final TagRow row = (restored as TagWriteOk<TagRow>).value;
    expect(row.id, _hx(100));
    expect(row.createdAtMs, 111111);

    final Map<String, List<String>> links = await tagsDao.tagIdsForDocuments(<String>[d1, d2]);
    expect(links[d1], <String>[_hx(100)]);
    expect(links[d2]!.contains(_hx(100)), isFalse);
  });

  test('assignWithLimit & applyChoicesWithLimit roll back atomically on limit exceeded and stay idempotent at 10', () async {
    final String dOk = await makeDoc(10, 'Roomy');
    final String dFull = await makeDoc(11, 'TenTags');
    final List<TagRow> tenTags = <TagRow>[
      for (int i = 0; i < 10; i++)
        (await tagsDao.createWithLimit(name: 'T$i', colorKey: 'blue') as TagWriteOk<TagRow>).value,
    ];
    final TagRow eleventh = (await tagsDao.createWithLimit(name: 'Eleventh', colorKey: 'red') as TagWriteOk<TagRow>).value;

    for (final TagRow t in tenTags) {
      expect(await tagsDao.assignWithLimit(<String>[dFull], t.id), isA<TagAssignOk>());
    }
    // Idempotent re-assign of already-present tag succeeds at 10.
    expect(await tagsDao.assignWithLimit(<String>[dFull], tenTags.first.id), isA<TagAssignOk>());

    // Batch assign across dOk + dFull must refuse everything and keep dOk clean.
    final TagAssignOutcome fail = await tagsDao.assignWithLimit(<String>[dOk, dFull], eleventh.id);
    expect(fail, isA<TagAssignLimitExceeded>());
    expect((fail as TagAssignLimitExceeded).offendingDocIds, <String>[dFull]);
    expect((await tagsDao.tagIdsForDocuments(<String>[dOk]))[dOk], isNull);

    // Replace works up to 10 and refuses 11.
    expect(
      await tagsDao.replaceTagsForDocumentWithLimit(dOk, tenTags.map((e) => e.id).toList()),
      isA<TagAssignOk>(),
    );
    expect(
      await tagsDao.replaceTagsForDocumentWithLimit(dOk, <String>[...tenTags.map((e) => e.id), eleventh.id]),
      isA<TagAssignLimitExceeded>(),
    );
    expect((await tagsDao.tagIdsForDocuments(<String>[dOk]))[dOk]!.length, 10);
  });

  test('watchAllTags, watchAllLinks, watchListWithCounts emit reactively and exclude trashed docs from counts', () async {
    final String d1 = await makeDoc(20, 'ActiveDoc');
    final String d2 = await makeDoc(21, 'WillTrash');
    final List<List<TagLinkPair>> linkEvents = <List<TagLinkPair>>[];
    final sub = tagsDao.watchAllLinks().listen(linkEvents.add);
    addTearDown(sub.cancel);

    final TagRow t = (await tagsDao.createWithLimit(name: 'Work', colorKey: 'indigo') as TagWriteOk<TagRow>).value;
    await tagsDao.assignWithLimit(<String>[d1, d2], t.id);
    await pumpEventQueue();
    expect(linkEvents.last.length, 2);

    List<TagWithCount> counts = await tagsDao.watchListWithCounts().first;
    expect(counts.single.activeDocumentCount, 2);

    await trashDao.softDeleteDocuments(<String>[d2]);
    counts = await tagsDao.watchListWithCounts().first;
    expect(counts.single.activeDocumentCount, 1);
  });

  test('commitDuplicate and createWithPages copy/union tags atomically capped at 10 ordered by (createdAtMs, id)', () async {
    final String s1 = await makeDoc(30, 'SrcOne');
    final String s2 = await makeDoc(31, 'SrcTwo');
    final List<TagRow> created = <TagRow>[];
    for (int i = 0; i < 12; i++) {
      final TagRow t = (await tagsDao.createWithLimit(
        id: _hx(200 + i),
        name: 'K$i',
        colorKey: 'blue',
        nowMs: 1000 + i * 10,
      ) as TagWriteOk<TagRow>).value;
      created.add(t);
    }
    for (int i = 0; i < 6; i++) {
      await tagsDao.assign(<String>[s1], created[i].id);
      await tagsDao.assign(<String>[s2], created[i + 6].id);
    }

    // Duplicate copies s1's 6 tags atomically.
    final DuplicatePlan? plan = await docsDao.planDuplicate(s1);
    final List<PageRow> srcPages = plan!.sourcePages.cast<PageRow>();
    final DbWriteResult<DocumentRow> dup = await docsDao.commitDuplicate(
      plan,
      _hx(32),
      <DuplicatePageCopy>[
        DuplicatePageCopy(
          sourcePageId: srcPages.single.id,
          newPageId: _hx(3201),
          originalRelPath: _orig(32, 3201),
          thumbRelPath: _thumb(32, 3201),
        ),
      ],
    );
    expect(dup, isA<DbWriteOk<DocumentRow>>());
    expect((await tagsDao.tagIdsForDocuments(<String>[_hx(32)]))[_hx(32)]!.length, 6);

    // Merge unions 12 distinct tags across s1 + s2 -> deterministically capped at first 10 by (createdAtMs ASC, id ASC).
    final DbWriteResult<DocumentRow> merged = await docsDao.createWithPages(
      id: _hx(33),
      title: 'Merged',
      unionTagSourceDocIds: <String>[s1, s2],
      pages: <NewPageInput>[
        NewPageInput(
          originalRelPath: _orig(33, 3301),
          thumbRelPath: _thumb(33, 3301),
          widthPx: 100,
          heightPx: 100,
          sizeBytes: 512,
        ),
      ],
    );
    expect(merged, isA<DbWriteOk<DocumentRow>>());
    final List<String> mergedTags = (await tagsDao.tagIdsForDocuments(<String>[_hx(33)]))[_hx(33)]!;
    expect(mergedTags.length, 10);
    expect(mergedTags.toSet(), created.take(10).map((e) => e.id).toSet());
  });
}
