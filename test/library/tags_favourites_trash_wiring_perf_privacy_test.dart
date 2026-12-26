import 'dart:async';
import 'dart:io';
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
import 'package:docscanner/core/utils/clock_provider.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/utils/serial_write_queue.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/data/in_memory_library_repository.dart';
import 'package:docscanner/features/home/domain/library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/home/presentation/widgets/home_tags_row.dart';
import 'package:docscanner/features/library/presentation/screens/favourites_screen.dart';
import 'package:docscanner/features/tags/application/tags_store.dart';
import 'package:docscanner/features/tags/data/database_tags_repository.dart';
import 'package:docscanner/features/tags/domain/tag.dart';
import 'package:docscanner/features/tags/domain/tag_rules.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:docscanner/features/trash/domain/trash_repository.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_helper.dart';
import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import '../support/test_container.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFree implements FreeSpaceSource {
  const _UnlimitedFree();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

class _FixedTagsRepo implements TagsRepository {
  const _FixedTagsRepo(this._tags);
  final List<Tag> _tags;
  @override
  List<Tag> loadInitialTags() => _tags;
  @override
  Map<String, Set<String>> loadInitialDocTags() => const <String, Set<String>>{};
}

class _StreamRepo implements LibraryRepository {
  _StreamRepo(this._inner, this._folders, this._docs);
  final InMemoryLibraryRepository _inner;
  final Stream<List<ScanFolder>> _folders;
  final Stream<List<ScanDocument>> _docs;
  @override
  bool get runsHeavyOpsAsync => true;
  @override
  Stream<List<ScanFolder>> watchFolders() => _folders;
  @override
  Stream<List<ScanDocument>> watchDocuments() => _docs;
  @override
  Future<dynamic> noSuchMethod(Invocation invocation) => _inner.noSuchMethod(invocation);
  @override
  Future<void> dispose() => _inner.dispose();
}

class _FixedTrashRepo implements PersistentTrashRepository {
  _FixedTrashRepo(this._items);
  final List<TrashItem> _items;
  @override
  bool get isPersistent => true;
  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];
  @override
  Stream<List<TrashItem>> watchTrashedItems() => Stream<List<TrashItem>>.value(_items);
  @override
  Future<TrashDeleteResult> hardDeleteItems(List<TrashItem> items) async => const TrashDeleteResult.ok();
  @override
  Future<dynamic> noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<void> dispose() async {}
}

void main() {
  late FakeLogger fakeLogger;
  late AppLogger prevLogger;

  setUp(() {
    prevLogger = AppLogger.instance;
    fakeLogger = FakeLogger();
    AppLogger.instance = fakeLogger;
  });

  tearDown(() {
    AppLogger.instance = prevLogger;
  });

  test('F-011 & F-012 persistence across DB close/reopen, Undo tag delete across trashed docs & FakeLogger privacy', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'reopen_tags_');
    final File dbFile = File('${temp.dir.path}${Platform.pathSeparator}lib.db');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(99));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final DateTime now = DateTime(2026, 5, 1);

    AppDatabase db = AppDatabase(NativeDatabase(dbFile, setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(db: db, vault: vault, clock: () => now, idGenerator: ids);
    DatabaseTagsRepository tagsRepo = DatabaseTagsRepository(db: db, clock: () => now);
    final String d1 = ids.nextId();
    final String d2 = ids.nextId();
    final String rel1 = VaultLayout.pageOriginal(d1, ids.nextId());
    final String rel2 = VaultLayout.pageOriginal(d2, ids.nextId());
    await vault.writeBytes(rel1, Uint8List(32));
    await vault.writeBytes(rel2, Uint8List(32));
    await libRepo.createDocumentFromPageFiles(id: d1, title: 'Secret Invoice', pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel1)]);
    await libRepo.createDocumentFromPageFiles(id: d2, title: 'Secret Receipt', pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel2)]);
    await libRepo.toggleFavourite(<String>{d1});
    final taxTag = await tagsRepo.createTag(name: 'ConfidentialTax', colorKey: 'indigo');
    await libRepo.assignTagsAsync(<String>{d1, d2}, <String, TriChoice>{taxTag.id: TriChoice.all});
    await libRepo.softDeleteDocuments(<String>{d2});
    final del = await tagsRepo.deleteTag(taxTag.id);
    await tagsRepo.restoreTag(
      id: taxTag.id,
      name: taxTag.name,
      colorKey: taxTag.colorKey,
      createdAtMs: taxTag.createdAtMs ?? now.millisecondsSinceEpoch,
      documentIds: del.documentIds,
    );
    await tagsRepo.dispose();
    await libRepo.dispose();
    await db.close();

    // Reopen fresh DB instance and confirm Favourite, Tag ID & both active + trashed links persisted!
    db = AppDatabase(NativeDatabase(dbFile, setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    libRepo = DatabaseLibraryRepository(db: db, vault: vault, clock: () => now, idGenerator: ids);
    tagsRepo = DatabaseTagsRepository(db: db, clock: () => now);
    addTearDown(() async {
      await tagsRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final docAfter = await libRepo.getDocument(d1);
    expect(docAfter?.isFavorite, isTrue);
    expect(docAfter?.tagIds, <String>{taxTag.id});
    final linksAfter = await db.tagsDao.documentIdsForTag(taxTag.id);
    expect(linksAfter.toSet(), <String>{d1, d2});

    final String logBlob = fakeLogger.capturedEntries.map((e) => '${e.message} ${e.fields}').join('\n');
    expect(logBlob, isNot(contains('Secret Invoice')));
    expect(logBlob, isNot(contains('ConfidentialTax')));
    expect(logBlob, isNot(contains(taxTag.id)));
  });

  test('F-011/F-012 stale 10-tag DB rejection rolls back optimistic state & queues ValidationFailure', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'stale_tags_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(105));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final DateTime now = DateTime(2026, 5, 2);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    final SerialWriteQueue queue = SerialWriteQueue();
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(db: db, vault: vault, writeQueue: queue, clock: () => now, idGenerator: ids);
    final DatabaseTagsRepository tagsRepo = DatabaseTagsRepository(db: db, writeQueue: queue, clock: () => now);
    bool allowFlush = true;
    final List<void Function()> pendingFlushes = <void Function()>[];
    final ProviderContainer container = createContainer(
      overrides: <Override>[
        clockProvider.overrideWithValue(() => now),
        productionLibraryRepositoryProvider.overrideWithValue(libRepo),
        productionTagsRepositoryProvider.overrideWithValue(tagsRepo),
        libraryCoalesceSchedulerProvider.overrideWithValue((f) {
          if (allowFlush) {
            f();
          } else {
            pendingFlushes.add(f);
          }
          return () {};
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await tagsRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String d1 = ids.nextId();
    final String rel = VaultLayout.pageOriginal(d1, ids.nextId());
    await vault.writeBytes(rel, Uint8List(32));
    await libRepo.createDocumentFromPageFiles(id: d1, title: 'Starred Contract', isFavorite: true, pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)]);
    for (int i = 0; i < 9; i++) {
      final t = await tagsRepo.createTag(name: 'T$i', colorKey: 'blue');
      await libRepo.assignTagsAsync(<String>{d1}, <String, TriChoice>{t.id: TriChoice.all});
    }
    final tag10 = await tagsRepo.createTag(name: 'T9', colorKey: 'blue');
    final extraTag = await tagsRepo.createTag(name: 'Extra11', colorKey: 'red');

    // Pump container once so notifier settles at 9 tags.
    container.read(libraryStoreProvider);
    container.read(tagsStoreProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(container.read(libraryStoreProvider).documents.single.tagIds.length, 9);

    // Freeze UI stream flushes and slip tag10 into SQLite so snapshot becomes stale at 9!
    allowFlush = false;
    await db.tagsDao.assignWithLimit(<String>[d1], tag10.id);

    // Synchronously allowed against stale 9-tag snapshot, then rejected by DB -> rollback + failure snackbar!
    expect(
      container.read(libraryStoreProvider.notifier).assignTags(<String>{d1}, <String, TriChoice>{extraTag.id: TriChoice.all}),
      isNull,
    );
    await container.read(libraryStoreProvider.notifier).idle;
    expect(container.read(libraryFailureQueueProvider), isNotEmpty);
    expect(container.read(libraryStoreProvider).documents.single.tagIds.length, 9);
  });

  test('two stale tag assignments on a 9-tag document cap at 10 and the second fails writing nothing', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'two_stale_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(106));
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final DateTime now = DateTime(2026, 5, 2);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), clock: () => now, idGenerator: ids);
    final SerialWriteQueue queue = SerialWriteQueue();
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(db: db, vault: vault, writeQueue: queue, clock: () => now, idGenerator: ids);
    final DatabaseTagsRepository tagsRepo = DatabaseTagsRepository(db: db, writeQueue: queue, clock: () => now);

    ProviderContainer makeSyncedContainer() {
      return createContainer(
        overrides: <Override>[
          clockProvider.overrideWithValue(() => now),
          productionLibraryRepositoryProvider.overrideWithValue(libRepo),
          productionTagsRepositoryProvider.overrideWithValue(tagsRepo),
          libraryCoalesceSchedulerProvider.overrideWithValue((f) {
            f();
            return () {};
          }),
        ],
      );
    }

    final ProviderContainer containerA = makeSyncedContainer();
    final ProviderContainer containerB = makeSyncedContainer();
    addTearDown(() async {
      containerA.dispose();
      containerB.dispose();
      await tagsRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final String d1 = ids.nextId();
    final String rel = VaultLayout.pageOriginal(d1, ids.nextId());
    await vault.writeBytes(rel, Uint8List(32));
    await libRepo.createDocumentFromPageFiles(
      id: d1,
      title: 'Nine Tagged Doc',
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: rel)],
    );
    for (int i = 0; i < 9; i++) {
      final t = await tagsRepo.createTag(name: 'Init$i', colorKey: 'blue');
      await libRepo.assignTagsAsync(<String>{d1}, <String, TriChoice>{t.id: TriChoice.all});
    }
    final Tag tag10 = await tagsRepo.createTag(name: 'TenSlot', colorKey: 'teal');
    final Tag tag11 = await tagsRepo.createTag(name: 'ElevenOver', colorKey: 'amber');

    containerA.read(libraryStoreProvider);
    containerB.read(libraryStoreProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(containerA.read(libraryStoreProvider).documents.single.tagIds, hasLength(9));
    expect(containerB.read(libraryStoreProvider).documents.single.tagIds, hasLength(9));

    // Dispatch two stale assignments synchronously against 9-tag snapshots in the same frame!
    expect(
      containerA.read(libraryStoreProvider.notifier).assignTags(
        <String>{d1},
        <String, TriChoice>{tag10.id: TriChoice.all},
      ),
      isNull,
    );
    expect(
      containerB.read(libraryStoreProvider.notifier).assignTags(
        <String>{d1},
        <String, TriChoice>{tag11.id: TriChoice.all},
      ),
      isNull,
    );
    await containerA.read(libraryStoreProvider.notifier).idle;
    await containerB.read(libraryStoreProvider.notifier).idle;

    // 1st assignment succeeded (10 tags); 2nd rejected cleanly and wrote nothing.
    final Set<String> storedTags = (await libRepo.getDocument(d1))!.tagIds;
    expect(storedTags, hasLength(10));
    expect(storedTags, contains(tag10.id));
    expect(storedTags, isNot(contains(tag11.id)));
    expect(containerA.read(libraryFailureQueueProvider), isEmpty);
    expect(containerB.read(libraryFailureQueueProvider), hasLength(1));
    expect(containerB.read(libraryFailureQueueProvider).single, isA<ValidationFailure>());
  });

  testWidgets('F-011/F-012 UI wiring: HomeTagsRow, FavouritesScreen & activeTagCountsProvider react live', (WidgetTester tester) async {
    final InMemoryLibraryRepository repo = InMemoryLibraryRepository(clock: () => DateTime(2026, 5, 2));
    final StreamController<List<ScanFolder>> fCtrl = StreamController<List<ScanFolder>>.broadcast();
    final StreamController<List<ScanDocument>> dCtrl = StreamController<List<ScanDocument>>.broadcast();
    final ScanDocument starred = ScanDocument(
      id: 'd1',
      title: 'Starred Contract',
      modifiedAt: DateTime(2026, 5, 2),
      pageCount: 1,
      isFavorite: true,
      tagIds: const <String>{'t1'},
    );
    await tester.pumpWidget(
      emptyTestScope(
        overrides: <Override>[
          tagsRepositoryProvider.overrideWithValue(
            const _FixedTagsRepo(<Tag>[Tag(id: 't1', name: 'Work', colorKey: 'indigo')]),
          ),
          productionLibraryRepositoryProvider.overrideWithValue(
            _StreamRepo(repo, fCtrl.stream, dCtrl.stream),
          ),
          libraryCoalesceSchedulerProvider.overrideWithValue((f) {
            f();
            return () {};
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: const <Widget>[
                HomeTagsRow(),
                Expanded(child: FavouritesScreen()),
              ],
            ),
          ),
        ),
      ),
    );
    fCtrl.add(const <ScanFolder>[]);
    dCtrl.add(<ScanDocument>[starred]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Work (1)'), findsOneWidget);
    expect(find.text('Starred Contract'), findsOneWidget);
    await fCtrl.close();
    await dCtrl.close();
  });

  testWidgets('F-013 TrashScreen renders Answer 3 production delete strings & demo strings stay unchanged', (WidgetTester tester) async {
    final TrashItem emptyF = const TrashItem(id: 'f0', title: 'EmptyF', isFolder: true, itemCount: 0, typeBadge: 'FOLDER', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30);
    final TrashItem oneF = const TrashItem(id: 'f1', title: 'OneF', isFolder: true, itemCount: 1, typeBadge: 'FOLDER', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30);
    final TrashItem manyF = const TrashItem(id: 'f4', title: 'ManyF', isFolder: true, itemCount: 4, typeBadge: 'FOLDER', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30);
    final TrashItem d1 = const TrashItem(id: 'd1', title: 'Doc1', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30);

    Future<void> checkDialog(List<TrashItem> items, Set<String> selectIds, String expectedMsg, {bool persistent = true}) async {
      final repo = _FixedTrashRepo(items);
      await tester.pumpWidget(
        emptyTestScope(
          overrides: persistent ? <Override>[productionTrashRepositoryProvider.overrideWithValue(repo)] : const <Override>[],
          child: MaterialApp(home: const TrashScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();
      final container = ProviderScope.containerOf(tester.element(find.byType(TrashScreen)));
      if (!persistent) container.read(trashProvider.notifier).addItems(items);
      for (final String id in selectIds) {
        container.read(trashProvider.notifier).toggleSelect(id);
      }
      await tester.pump();
      await tester.tap(find.text('Delete forever'));
      await tester.pump();
      expect(find.text(expectedMsg), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await repo.dispose();
    }

    await checkDialog(<TrashItem>[emptyF], <String>{'f0'}, "This empty folder will be permanently deleted. This can't be undone.");
    await checkDialog(<TrashItem>[oneF], <String>{'f1'}, "This folder and its 1 document will be permanently deleted. This can't be undone.");
    await checkDialog(<TrashItem>[manyF], <String>{'f4'}, "This folder and its 4 documents will be permanently deleted. This can't be undone.");
    await checkDialog(<TrashItem>[manyF, d1], <String>{'f4', 'd1'}, "These 6 items will be permanently deleted. This can't be undone.");
    await checkDialog(<TrashItem>[manyF, d1], <String>{'f4', 'd1'}, "These items will be permanently deleted. This can't be undone.", persistent: false);
  });

  test(
    'Perf benchmarks: 3k docs+10k tag links, 200 hard deletes & 100 auto-purges stay under budget',
    tags: const <String>['perf'],
    () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'perf_bench_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final Random rng = Random(404);
    final IdGenerator ids = IdGenerator(rng);
    final Vault vault = Vault(directories: dirs, freeSpaceSource: const _UnlimitedFree(), idGenerator: ids);
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository libRepo = DatabaseLibraryRepository(db: db, vault: vault, idGenerator: ids);
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(db: db, vault: vault);
    addTearDown(() async {
      await trashRepo.dispose();
      await libRepo.dispose();
      await db.close();
      await temp.dispose();
    });

    final int nowMs = DateTime(2026, 6, 1).millisecondsSinceEpoch;
    final List<String> tagIds = <String>[
      for (int i = 0; i < 6; i++)
        (await db.tagsDao.createWithLimit(name: 'P$i', colorKey: 'blue', nowMs: nowMs) as TagWriteOk<TagRow>).value.id,
    ];
    final List<String> allDocIds = <String>[];
    for (int batch = 0; batch < 30; batch++) {
      final List<String> batchIds = <String>[];
      await db.transaction(() async {
        for (int j = 0; j < 100; j++) {
          final String dId = ids.nextId();
          final int idx = batch * 100 + j;
          allDocIds.add(dId);
          batchIds.add(dId);
          await db.into(db.documents).insert(
            DocumentsCompanion.insert(
              id: dId,
              title: 'Perf $idx',
              titleKey: 'perf $idx',
              createdAtMs: nowMs - idx,
              modifiedAtMs: nowMs - idx,
            ),
          );
          for (int t = 0; t < (idx % 4 == 0 ? 4 : 3); t++) {
            await db.into(db.documentTags).insert(
              DocumentTagsCompanion.insert(documentId: dId, tagId: tagIds[(idx + t) % tagIds.length]),
            );
          }
        }
      });
    }

    final Stopwatch listSw = Stopwatch()..start();
    final loaded = await libRepo.listDocuments(limit: 500, offset: 0);
    listSw.stop();
    expect(loaded.length, 500);
    final Stopwatch allLinksSw = Stopwatch()..start();
    final allLinks = await db.tagsDao.watchAllLinks().first;
    allLinksSw.stop();
    expect(allLinks.length, 9750);

    // Measure watchDocuments() (including tagIds across 3k docs + ~10k links) & 20-doc tag re-emission
    final TagRow extraPerfTag =
        (await db.tagsDao.createWithLimit(name: 'PerfExtra', colorKey: 'indigo', nowMs: nowMs)
            as TagWriteOk<TagRow>)
            .value;
    final Completer<List<ScanDocument>> firstWatchDone = Completer<List<ScanDocument>>();
    final Completer<List<ScanDocument>> tag20Done = Completer<List<ScanDocument>>();
    final Stopwatch watchFirstSw = Stopwatch()..start();
    final Stopwatch tag20Sw = Stopwatch();
    final StreamSubscription<List<ScanDocument>> watchSub = libRepo.watchDocuments().listen((docs) {
      if (!firstWatchDone.isCompleted) {
        watchFirstSw.stop();
        firstWatchDone.complete(docs);
      } else if (!tag20Done.isCompleted &&
          docs.where((d) => d.tagIds.contains(extraPerfTag.id)).length == 20) {
        tag20Sw.stop();
        tag20Done.complete(docs);
      }
    });
    addTearDown(watchSub.cancel);
    final List<ScanDocument> initialWatchDocs = await firstWatchDone.future;
    expect(initialWatchDocs.length, 3000);
    expect(initialWatchDocs.first.tagIds, isNotEmpty);

    tag20Sw.start();
    await libRepo.assignTagsAsync(
      allDocIds.take(20).toSet(),
      <String, TriChoice>{extraPerfTag.id: TriChoice.all},
    );
    await tag20Done.future;
    await watchSub.cancel();

    // 200 hard deletes + 100 auto-purges with real files
    final List<TrashItem> hardTargets = <TrashItem>[];
    final List<String> purgeIds = <String>[];
    for (int i = 0; i < 300; i++) {
      final String dId = allDocIds[i];
      final String pId = ids.nextId();
      final String rel = VaultLayout.pageOriginal(dId, pId);
      await vault.writeBytes(rel, Uint8List(32));
      await db.into(db.pages).insert(
        PagesCompanion.insert(id: pId, documentId: dId, pageIndex: 0, originalRelPath: rel, widthPx: 10, heightPx: 10, sizeBytes: 32, createdAtMs: nowMs),
      );
      if (i < 200) {
        hardTargets.add(TrashItem(id: dId, title: 'Perf $i', pageCount: 1, typeBadge: 'A4 PDF', deletedLabel: 'Now', shortDeletedLabel: 'Now', daysLeft: 30));
      } else {
        purgeIds.add(dId);
      }
    }
    await db.trashDao.softDeleteDocuments(hardTargets.map((e) => e.id).toList(), nowMs: nowMs);
    await db.trashDao.softDeleteDocuments(purgeIds, nowMs: nowMs - 31 * Duration.millisecondsPerDay);

    final Stopwatch delSw = Stopwatch()..start();
    final TrashDeleteResult delRes = await trashRepo.hardDeleteItems(hardTargets);
    delSw.stop();
    expect(delRes.deletedDocuments, 200);

    final Stopwatch purgeSw = Stopwatch()..start();
    final TrashPurgeResult purgeRes = await trashRepo.purgeExpiredBatch(nowMs: nowMs, batchSize: 100);
    purgeSw.stop();
    expect(purgeRes.deletedDocuments, 100);

    // ignore: avoid_print
    print(
      'PERF_BENCH list500=${listSw.elapsedMilliseconds}ms '
      'watch9750links=${allLinksSw.elapsedMilliseconds}ms '
      'watch3kTagsFirst=${watchFirstSw.elapsedMilliseconds}ms '
      'watchTag20Reemit=${tag20Sw.elapsedMilliseconds}ms '
      'hardDelete200=${delSw.elapsedMilliseconds}ms '
      'purge100=${purgeSw.elapsedMilliseconds}ms',
    );
    expect(listSw.elapsedMilliseconds, lessThan(300));
    expect(allLinksSw.elapsedMilliseconds, lessThan(300));
    expect(watchFirstSw.elapsedMilliseconds, lessThan(300));
    expect(tag20Sw.elapsedMilliseconds, lessThan(150));
    expect(delSw.elapsedMilliseconds, lessThan(3000));
    expect(purgeSw.elapsedMilliseconds, lessThan(3000));
  });
}
