import 'dart:async';
import 'dart:math';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/name_validator.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/sort_providers.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/data/in_memory_home_repository.dart';
import 'package:docscanner/features/home/data/in_memory_library_repository.dart';
import 'package:docscanner/features/home/domain/home_documents.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/home/presentation/widgets/home_documents_section.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/tags/domain/tag.dart';
import 'package:drift/drift.dart' show Batch, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final int _baseMs = DateTime(2026, 11, 4, 12).millisecondsSinceEpoch;

class _Library {
  _Library() {
    addTearDown(() async {
      await repo.dispose();
      await db.close();
    });
  }

  final AppDatabase db = AppDatabase(
    NativeDatabase.memory(setup: registerNaturalOrder),
  );
  late final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
    db: db,
    vaultResolver: () async => throw StateError('no files here') as Vault,
    clock: () => DateTime(2026, 11, 4, 12),
  );
  final IdGenerator ids = IdGenerator(Random(5));

  Future<List<String>> add(
    List<({String title, int age, int pages, int bytes, String? folder})> docs,
  ) async {
    final List<String> added = <String>[];
    await db.batch((Batch b) {
      for (final d in docs) {
        final String id = ids.nextId();
        added.add(id);
        b.insert(
          db.documents,
          DocumentsCompanion.insert(
            id: id,
            title: d.title,
            titleKey: normalizeNameKey(d.title),
            folderId: Value<String?>(d.folder),
            pageCount: Value<int>(d.pages),
            sizeBytes: Value<int>(d.bytes),
            createdAtMs: _baseMs - d.age,
            modifiedAtMs: _baseMs - d.age,
          ),
        );
      }
    });
    return added;
  }

  Future<HomeDocumentsPage> page(
    SortOption sort, {
    int limit = 50,
    String? tagId,
  }) => repo
      .watchHomeDocuments(
        HomeDocumentsQuery(sort: sort, limit: limit, tagId: tagId),
      )
      .first;
}

({String title, int age, int pages, int bytes, String? folder}) _doc(
  String title, {
  int age = 0,
  int pages = 1,
  int bytes = 10,
  String? folder,
}) => (title: title, age: age, pages: pages, bytes: bytes, folder: folder);

List<String> _titles(HomeDocumentsPage page) =>
    page.documents.map((ScanDocument d) => d.title).toList();

void main() {
  _tagFooterTest();

  test('names sort naturally and equal values keep one order', () async {
    final _Library lib = _Library();
    await lib.add(<({String title, int age, int pages, int bytes, String? folder})>[
      _doc('Scan 10'), _doc('scan 2'), _doc('Scan 1'), _doc('Bill', age: 5), //
    ]);
    expect(_titles(await lib.page(SortOption.nameAsc)), <String>[
      'Bill', 'Scan 1', 'scan 2', 'Scan 10', //
    ]);
    expect(_titles(await lib.page(SortOption.nameDesc)), <String>[
      'Scan 10', 'scan 2', 'Scan 1', 'Bill', //
    ]);
    for (final SortOption tied in <SortOption>[
      SortOption.sizeLargest,
      SortOption.pagesMost,
    ]) {
      expect(_titles(await lib.page(tied)), <String>[
        'Bill', 'Scan 1', 'scan 2', 'Scan 10', //
      ]);
    }
  });

  test('database and in-memory lists agree for every combination', () async {
    final _Library lib = _Library();
    final Random random = Random(11);
    final String folder = (await lib.repo.createFolder(
      name: 'Work',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    )).id;
    // Same titles in the same place are not allowed, so each is used twice.
    final List<String> titles = <String>[
      for (int i = 0; i < 60; i++)
        '${<String>['Scan', 'scan b', 'Ärzte'][i % 3]} ${i % 2 == 0 ? '0' : ''}$i',
    ];
    final List<String> added = await lib.add(
      <({String title, int age, int pages, int bytes, String? folder})>[
        for (final String? where in <String?>[null, folder])
          for (final String title in titles)
            _doc(
              title,
              age: random.nextInt(4),
              pages: random.nextInt(3) + 1,
              bytes: random.nextInt(3),
              folder: where,
            ),
      ],
    );
    final String tag = await _addTag(lib.db, 'Tax');
    await lib.db.tagsDao.assign(<String>[
      for (int i = 0; i < added.length; i += 3) added[i],
    ], tag);
    final List<ScanDocument> all = await lib.repo.listDocuments();

    for (final SortOption sort in SortOption.values) {
      for (final String? tagId in <String?>[null, tag]) {
        for (final int limit in <int>[0, 1, 7, 50, 500]) {
          final HomeDocumentsQuery query = HomeDocumentsQuery(
            sort: sort,
            limit: limit,
            tagId: tagId,
          );
          final HomeDocumentsPage fromDb = await lib.repo
              .watchHomeDocuments(query)
              .first;
          final HomeDocumentsPage inMemory = HomeDocumentsPage.fromAll(
            all.toList()..shuffle(random),
            query,
          );
          expect(
            fromDb.documents.map((ScanDocument d) => d.id),
            inMemory.documents.map((ScanDocument d) => d.id),
            reason: '$sort $tagId $limit',
          );
          expect(fromDb.totalCount, inMemory.totalCount);
          expect(fromDb.totalCount, tagId == null ? 60 : 40);
        }
      }
    }
  });

  test('empty, one and 3,000 documents: only the limit is loaded', () async {
    final _Library lib = _Library();
    HomeDocumentsPage page = await lib.page(SortOption.dateNewest);
    expect((page.documents.length, page.totalCount), (0, 0));

    await lib.add(<({String title, int age, int pages, int bytes, String? folder})>[
      _doc('Doc 0'),
    ]);
    page = await lib.page(SortOption.dateNewest);
    expect((page.documents.length, page.totalCount), (1, 1));

    await lib.add(<({String title, int age, int pages, int bytes, String? folder})>[
      for (int i = 1; i < 3000; i++) _doc('Doc $i', age: i),
    ]);
    page = await lib.page(SortOption.nameAsc, limit: 25);
    expect(_titles(page), <String>[for (int i = 0; i < 25; i++) 'Doc $i']);
    expect(page.totalCount, 3000);
    page = await lib.page(SortOption.nameDesc, limit: 1);
    expect(_titles(page), <String>['Doc 2999']);
  });

  test('changes to documents and tags reach the open list', () async {
    final _Library lib = _Library();
    final List<String> ids = await lib.add(
      <({String title, int age, int pages, int bytes, String? folder})>[
        _doc('One', age: 2),
        _doc('Two', age: 1),
      ],
    );
    final String tag = await _addTag(lib.db, 'Tax');
    final List<String> seen = <String>[];
    final StreamSubscription<HomeDocumentsPage> sub = lib.repo
        .watchHomeDocuments(
          HomeDocumentsQuery(sort: SortOption.nameAsc, limit: 1, tagId: tag),
        )
        .listen((HomeDocumentsPage p) => seen.add('${_titles(p)} of ${p.totalCount}'));
    addTearDown(sub.cancel);
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 60));

    await settle();
    expect(seen.last, '[] of 0');
    await lib.db.tagsDao.assign(ids, tag);
    await settle();
    expect(seen.last, '[One] of 2');
    await lib.repo.renameDocument(ids.first, 'Zeta');
    await settle();
    expect(seen.last, '[Two] of 2');
    await lib.repo.softDeleteDocuments(<String>{ids.last});
    await settle();
    expect(seen.last, '[Zeta] of 1');
  });

  testWidgets('Home applies sort and count, and reads nothing when off', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 8000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final _ScreenRepository repo = _ScreenRepository();
    final ProviderContainer c = ProviderContainer(
      overrides: [productionLibraryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Showing'), findsNothing);
    expect(find.text('30'), findsOneWidget);

    c.read(settingsProvider.notifier).setRecentOnHomeCount(25);
    c.read(homeSortProvider.notifier).setSort(SortOption.nameAsc);
    await tester.pumpAndSettle();
    expect(find.text('30'), findsOneWidget, reason: 'badge counts all');
    expect(find.text('Showing 25 of 30 documents · View all'), findsOneWidget);
    expect(find.text('Paper 26'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Paper 2')).dy,
      lessThan(tester.getTopLeft(find.text('Paper 10')).dy),
    );
    expect(repo.asked.last.limit, 25);
    expect(repo.asked.last.sort, SortOption.nameAsc);

    c.read(settingsProvider.notifier).setRecentDocuments(false);
    await tester.pumpAndSettle();
    expect(find.text('Recent documents are hidden'), findsOneWidget);
    expect(find.text('Paper 1'), findsNothing);
    expect(repo.open, 0, reason: 'no list is read while hidden');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

/// Library that answers through streams, like the database one.
class _ScreenRepository extends InMemoryLibraryRepository {
  _ScreenRepository() : super(homeRepository: const _ThirtyPapers());

  final List<HomeDocumentsQuery> asked = <HomeDocumentsQuery>[];
  int open = 0;

  @override
  bool get runsHeavyOpsAsync => true;

  @override
  Stream<List<ScanFolder>> watchFolders() =>
      Stream<List<ScanFolder>>.value(const <ScanFolder>[]);

  @override
  Stream<List<ScanDocument>> watchDocuments() =>
      Stream<List<ScanDocument>>.value(currentState.documents);

  @override
  Stream<HomeDocumentsPage> watchHomeDocuments(HomeDocumentsQuery query) {
    asked.add(query);
    late final StreamController<HomeDocumentsPage> controller;
    controller = StreamController<HomeDocumentsPage>(
      onListen: () {
        open++;
        controller.add(HomeDocumentsPage.fromAll(currentState.documents, query));
      },
      onCancel: () => open--,
    );
    return controller.stream;
  }
}

class _ThirtyPapers extends InMemoryHomeRepository {
  const _ThirtyPapers();

  @override
  List<ScanDocument> documents() => <ScanDocument>[
    for (int i = 1; i <= 30; i++)
      ScanDocument(
        id: 'p$i',
        title: 'Paper $i',
        modifiedAt: DateTime(2026, 11, 3, 12, 0, 60 - i),
        pageCount: 1,
      ),
  ];
}

void _tagFooterTest() {
  testWidgets('a cut tag list says so without offering the unfiltered list', (
    WidgetTester tester,
  ) async {
    Widget section(Tag? tag) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeDocumentsSection(
              documents: <ScanDocument>[
                ScanDocument(
                  id: 'a',
                  title: 'A',
                  modifiedAt: DateTime(2026),
                  pageCount: 1,
                ),
              ],
              viewMode: HomeViewMode.list,
              totalCount: 4,
              activeTag: tag,
              onViewAll: () {},
              onClearTagFilter: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(section(null));
    expect(find.text('Showing 1 of 4 documents · View all'), findsOneWidget);
    await tester.pumpWidget(
      section(const Tag(id: 't', name: 'Tax', colorKey: 'indigo')),
    );
    expect(find.text('Showing 1 of 4 documents'), findsOneWidget);
  });
}

Future<String> _addTag(AppDatabase db, String name) async {
  await db.tagsDao.create(name: name, colorKey: 'indigo');
  return (await db.tagsDao.listWithCounts()).single.id;
}
