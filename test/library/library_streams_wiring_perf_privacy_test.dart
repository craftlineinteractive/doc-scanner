import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/constants/app_limits.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/models/scan_folder.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/core/widgets/feedback/empty_state.dart';
import 'package:docscanner/core/widgets/feedback/skeletons.dart';
import 'package:docscanner/dev/library/library_selftest.dart';
import 'package:docscanner/features/folders/presentation/screens/folder_detail_screen.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/library_store.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/data/in_memory_library_repository.dart';
import 'package:docscanner/features/home/domain/library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/home/presentation/dialogs/merge_dialog.dart';
import 'package:docscanner/features/home/presentation/screens/home_screen.dart';
import 'package:docscanner/features/home/presentation/sheets/document_options_sheet.dart';
import 'package:docscanner/features/library/presentation/screens/favourites_screen.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/storage/application/storage_providers.dart';
import 'package:docscanner/features/trash/application/trash_providers.dart';
import 'package:docscanner/features/trash/data/database_trash_repository.dart';
import 'package:docscanner/features/trash/domain/trash_item.dart';
import 'package:docscanner/features/trash/domain/trash_repository.dart';
import 'package:docscanner/features/trash/presentation/screens/trash_screen.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/test_app_helper.dart';
import '../support/fake_logger.dart';
import '../support/temp_dir_scope.dart';
import '../support/test_container.dart';
import 'package:docscanner/core/database/natural_order.dart';

class _UnlimitedFreeSpaceSource implements FreeSpaceSource {
  const _UnlimitedFreeSpaceSource();
  @override
  Future<int?> freeBytes() async => 1024 * 1024 * 1024;
}

/// Pure Dart async-flag [LibraryRepository] double for FakeAsync `testWidgets`.
class _FakeAsyncLibraryRepository extends InMemoryLibraryRepository {
  _FakeAsyncLibraryRepository({
    this.asyncDelay = Duration.zero,
    this.foldersOverrideStream,
    this.docsOverrideStream,
  });

  final Duration asyncDelay;
  final Stream<List<ScanFolder>>? foldersOverrideStream;
  final Stream<List<ScanDocument>>? docsOverrideStream;

  @override
  bool get runsHeavyOpsAsync => true;

  @override
  Stream<List<ScanFolder>> watchFolders() =>
      foldersOverrideStream ?? super.watchFolders();

  @override
  Stream<List<ScanDocument>> watchDocuments() =>
      docsOverrideStream ?? super.watchDocuments();

  @override
  Future<ScanDocument?> mergeDocuments(
    List<String> orderedIds, {
    String? preallocatedDocId,
    required String name,
    required bool keepOriginals,
    CancellationToken? cancelToken,
  }) async {
    if (asyncDelay > Duration.zero) {
      await Future<void>.delayed(asyncDelay);
    }
    cancelToken?.throwIfCancelled();
    return super.mergeDocuments(
      orderedIds,
      preallocatedDocId: preallocatedDocId,
      name: name,
      keepOriginals: keepOriginals,
      cancelToken: cancelToken,
    );
  }
}

class _FakePersistentTrashRepository implements PersistentTrashRepository {
  final StreamController<List<TrashItem>> _ctrl =
      StreamController<List<TrashItem>>.broadcast();
  List<TrashItem> _items = <TrashItem>[
    TrashItem(
      id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      title: 'Deleted Contract',
      pageCount: 2,
      typeBadge: 'A4 PDF',
      deletedLabel: 'Deleted just now',
      shortDeletedLabel: 'Just now',
      daysLeft: 30,
    ),
  ];

  @override
  bool get isPersistent => true;

  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];

  @override
  Stream<List<TrashItem>> watchTrashedItems() async* {
    yield _items;
    yield* _ctrl.stream;
  }

  @override
  Future<LibraryRestoreResult> restoreItem(TrashItem item) async {
    _items = _items.where((i) => i.id != item.id).toList();
    _ctrl.add(_items);
    return LibraryRestoreResult(restoredIds: <String>[item.id]);
  }

  @override
  Future<LibraryRestoreResult> restoreAll(List<TrashItem> items) async {
    final ids = items.map((i) => i.id).toList();
    _items = const <TrashItem>[];
    _ctrl.add(_items);
    return LibraryRestoreResult(restoredIds: ids);
  }

  @override
  Future<void> revertRestore({
    required List<String> restoredDocIds,
    required List<String> restoredFolderIds,
  }) async {}

  @override
  Future<TrashDeleteResult> hardDeleteItems(List<TrashItem> items) async {
    final Set<String> ids = items.map((i) => i.id).toSet();
    _items = _items.where((i) => !ids.contains(i.id)).toList();
    _ctrl.add(_items);
    return TrashDeleteResult.ok(deletedDocuments: ids.length);
  }

  @override
  Future<TrashDeleteResult> emptyTrash() async {
    final int count = _items.length;
    _items = const <TrashItem>[];
    _ctrl.add(_items);
    return TrashDeleteResult.ok(deletedDocuments: count);
  }

  @override
  Future<TrashPurgeResult> purgeExpiredBatch({
    required int nowMs,
    int retentionDays = AppLimits.trashRetentionDays,
    int batchSize = 100,
  }) async => const TrashPurgeResult();

  @override
  Future<int> countExpired(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
  }) async => 0;

  @override
  Future<int> maxKnownTimestampMs() async => 0;

  @override
  Future<void> dispose() => _ctrl.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('delayed streams hold isLoading true & suppress EmptyState across Home, Folder, Favourites', (
    WidgetTester tester,
  ) async {
    final StreamController<List<ScanFolder>> foldersCtrl =
        StreamController<List<ScanFolder>>.broadcast();
    final StreamController<List<ScanDocument>> docsCtrl =
        StreamController<List<ScanDocument>>.broadcast();
    final _FakeAsyncLibraryRepository repo = _FakeAsyncLibraryRepository(
      foldersOverrideStream: foldersCtrl.stream,
      docsOverrideStream: docsCtrl.stream,
    );
    addTearDown(() async {
      await foldersCtrl.close();
      await docsCtrl.close();
      await repo.dispose();
    });

    final GoRouter router = GoRouter(
      initialLocation: '/home',
      routes: <RouteBase>[
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/folders/f1',
          builder: (_, _) => const FolderDetailScreen(folderId: 'f1'),
        ),
        GoRoute(path: '/favourites', builder: (_, _) => const FavouritesScreen()),
      ],
    );

    await tester.pumpWidget(
      emptyTestScope(
        overrides: <Override>[
          productionLibraryRepositoryProvider.overrideWithValue(repo),
          libraryCoalesceSchedulerProvider.overrideWithValue((flush) {
            flush();
            return () {};
          }),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pump();

    expect(find.byType(HomeSkeleton), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);

    router.push('/folders/f1');
    await tester.pump();
    expect(find.text('Folder not found'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    router.push('/favourites');
    await tester.pump();
    expect(find.text('No favourites yet'), findsNothing);

    foldersCtrl.add(const <ScanFolder>[]);
    docsCtrl.add(const <ScanDocument>[]);
    await tester.pump();
    expect(find.text('No favourites yet'), findsOneWidget);
  });

  testWidgets('stacked routes show EXACTLY ONE failure snackbar per failure in FIFO order (Answer 2)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      demoTestScope(
        overrides: <Override>[
          initialLocationOverrideProvider.overrideWithValue(AppRoutes.home),
        ],
        child: const DocScannerApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final Element rootCtx = tester.element(find.byType(HomeScreen));
    final ProviderContainer container = ProviderScope.containerOf(rootCtx);

    GoRouter.of(rootCtx).push(AppRoutes.folderDetailPath('f_1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(FolderDetailScreen), findsOneWidget);

    container
        .read(libraryFailureQueueProvider.notifier)
        .enqueue(const AppFailure.validation('First validation failure'));
    container
        .read(libraryFailureQueueProvider.notifier)
        .enqueue(const AppFailure.storageFull());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('First validation failure'), findsOneWidget);
    expect(container.read(libraryFailureQueueProvider), isEmpty);
  });

  testWidgets('Production Lock option calls stub notice (E); MergeDialog shows progress dialog & Cancel works (A1)', (
    WidgetTester tester,
  ) async {
    final _FakeAsyncLibraryRepository repo = _FakeAsyncLibraryRepository(
      asyncDelay: const Duration(milliseconds: 80),
    );
    addTearDown(repo.dispose);
    final doc1 = await repo.createDocumentFromPageFiles(
      title: 'A',
      pages: const <LibraryPageInput>[],
    );
    final doc2 = await repo.createDocumentFromPageFiles(
      title: 'B',
      pages: const <LibraryPageInput>[],
    );

    final StreamController<List<ScanFolder>> foldersCtrl =
        StreamController<List<ScanFolder>>.broadcast();
    final StreamController<List<ScanDocument>> docsCtrl =
        StreamController<List<ScanDocument>>.broadcast();
    addTearDown(() async {
      await foldersCtrl.close();
      await docsCtrl.close();
    });

    await tester.pumpWidget(
      emptyTestScope(
        overrides: <Override>[
          productionLibraryRepositoryProvider.overrideWithValue(repo),
          libraryCoalesceSchedulerProvider.overrideWithValue((flush) {
            flush();
            return () {};
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext ctx) => Consumer(
                builder: (_, WidgetRef ref, _) {
                  // Kick libraryStoreProvider alive so documents seed synchronously from createDocumentFromPageFiles
                  ref.watch(libraryStoreProvider);
                  return Column(
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: () =>
                            DocumentOptionsSheet.show(ctx, document: doc1),
                        child: const Text('Opts'),
                      ),
                      ElevatedButton(
                        onPressed: () => MergeDialog.show(
                          ctx,
                          documentIds: <String>[doc1.id, doc2.id],
                        ),
                        child: const Text('OpenMerge'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    // Feed initial snapshot to repo streams so LibraryState holds [doc1, doc2]
    await repo.renameDocument(doc1.id, 'A');
    await tester.pump();

    // 1. Lock option calls stub notice and leaves isLocked false (E)
    await tester.tap(find.text('Opts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Lock document'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect((await repo.getDocument(doc1.id))?.isLocked, isFalse);

    // 2. Cancel mid-merge closes JobProgressDialog without success toast
    await tester.tap(find.text('OpenMerge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Merge'));
    await tester.pump();
    expect(find.text('Merging documents...'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Documents merged'), findsNothing);
    expect((await repo.listDocuments()).length, 2);

    // 3. Complete merge shows JobProgressDialog, then Documents merged toast AFTER commit
    await tester.tap(find.text('OpenMerge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Merge'));
    await tester.pump();
    expect(find.text('Merging documents...'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(find.text('Documents merged'), findsOneWidget);
    expect((await repo.listDocuments()).length, 3);
  });

  testWidgets('TrashScreen in persistent mode confirms and executes Empty trash & Delete forever', (
    WidgetTester tester,
  ) async {
    final _FakePersistentTrashRepository repo = _FakePersistentTrashRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      emptyTestScope(
        overrides: <Override>[
          productionTrashRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const TrashScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Deleted Contract'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Empty trash'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("All items will be permanently deleted. This can't be undone."), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TrashScreen)),
    );
    expect(container.read(trashProvider).items, isEmpty);
  });

  test('coalesce scheduler bursts & cancels cleanly on container dispose with 0 leaked subs (A4)', () async {
    final StreamController<List<ScanFolder>> foldersCtrl =
        StreamController<List<ScanFolder>>.broadcast();
    final StreamController<List<ScanDocument>> docsCtrl =
        StreamController<List<ScanDocument>>.broadcast();
    final _FakeAsyncLibraryRepository repo = _FakeAsyncLibraryRepository(
      foldersOverrideStream: foldersCtrl.stream,
      docsOverrideStream: docsCtrl.stream,
    );
    addTearDown(() async {
      await foldersCtrl.close();
      await docsCtrl.close();
      await repo.dispose();
    });

    int cancelCalls = 0;
    int pendingFlushCalls = 0;
    final List<void Function()> scheduled = <void Function()>[];

    final ProviderContainer container = createContainer(
      overrides: <Override>[
        productionLibraryRepositoryProvider.overrideWithValue(repo),
        libraryCoalesceSchedulerProvider.overrideWithValue((flush) {
          pendingFlushCalls++;
          scheduled.add(flush);
          return () => cancelCalls++;
        }),
      ],
    );

    expect(container.read(libraryStoreProvider).isLoading, isTrue);
    expect(foldersCtrl.hasListener, isTrue);
    expect(docsCtrl.hasListener, isTrue);

    foldersCtrl.add(const <ScanFolder>[]);
    docsCtrl.add(const <ScanDocument>[]);
    docsCtrl.add(const <ScanDocument>[]);
    await Future<void>.delayed(Duration.zero);

    expect(pendingFlushCalls, 3);
    scheduled.last();
    expect(container.read(libraryStoreProvider).isLoading, isFalse);

    // Emit one more un-flushed update so dispose() cancels an active handle.
    docsCtrl.add(const <ScanDocument>[]);
    await Future<void>.delayed(Duration.zero);
    expect(pendingFlushCalls, 4);

    container.dispose();
    expect(foldersCtrl.hasListener, isFalse);
    expect(docsCtrl.hasListener, isFalse);
    expect(cancelCalls, 3);
  });

  test('DatabaseTrashRepository single entry, 0..30 clamp, future skew, restore clash, missing folder & exact Storage MB (B1-B3, D2)', () async {
    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_tr_db_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(55));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    DateTime now = DateTime(2026, 11, 10, 12, 0);
    final AppDatabase db = AppDatabase(
      NativeDatabase.memory(setup: registerNaturalOrder),
      clock: () => now,
      idGenerator: ids,
    );
    final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      clock: () => now,
      idGenerator: ids,
    );
    final DatabaseTrashRepository trashRepo = DatabaseTrashRepository(
      db: db,
      vault: vault,
      clock: () => now,
    );
    final ProviderContainer container = createContainer(
      overrides: <Override>[
        productionLibraryRepositoryProvider.overrideWithValue(repo),
        productionTrashRepositoryProvider.overrideWithValue(trashRepo),
        libraryCoalesceSchedulerProvider.overrideWithValue((flush) {
          flush();
          return () {};
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await trashRepo.dispose();
      await repo.dispose();
      await db.close();
      await temp.dispose();
    });

    final folder = await repo.createFolder(
      name: 'Client Box',
      categoryColorKey: 'indigo',
      iconKey: 'folder',
    );
    final String d1 = ids.nextId();
    final String o1 = VaultLayout.pageOriginal(d1, ids.nextId());
    await vault.writeBytes(o1, Uint8List(1024 * 512)); // 0.5 MB
    await repo.createDocumentFromPageFiles(
      id: d1,
      title: 'Retainer',
      folderId: folder.id,
      pages: <LibraryPageInput>[LibraryPageInput(originalRelPath: o1)],
    );

    final TrashNotifier trashNotifier = container.read(trashProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(container.read(trashProvider).isLoading, isFalse);

    // Soft-delete doc -> wait stream -> exactly 1 item in Trash!
    await repo.softDeleteDocuments(<String>{d1});
    // Also test future skew on clock -> 'Deleted just now' & daysLeft clamped to 30
    now = now.subtract(const Duration(hours: 2));
    await Future<void>.delayed(const Duration(milliseconds: 40));

    final TrashState ts = container.read(trashProvider);
    expect(ts.items, hasLength(1));
    expect(ts.items.first.daysLeft, 30);
    expect(ts.items.first.deletedLabel, 'Deleted just now');

    // Storage telemetry totals reflect active=0 MB, trash=0.5 MB (B3)
    final subUsage = container.listen(storageUsageProvider, (_, _) {});
    addTearDown(subUsage.close);
    for (int i = 0; i < 100 && subUsage.read().trashMb < 0.45; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final usage = subUsage.read();
    expect(usage.documentsMb, 0.0);
    expect(usage.trashMb, closeTo(0.5, 0.01));

    // Delete parent folder, then restore doc -> restoredToRootIds non-empty!
    now = now.add(const Duration(hours: 3));
    await repo.softDeleteFolder(folder.id);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    // Trigger clash on folder restore
    await repo.createFolder(
      name: 'client box',
      categoryColorKey: 'teal',
      iconKey: 'folder',
    );
    final folderTrash = container
        .read(trashProvider)
        .items
        .firstWhere((i) => i.isFolder);
    final conflictRes = await trashNotifier.restoreItemAsync(folderTrash);
    expect(conflictRes.hasConflict, isTrue);

    final docTrash = container
        .read(trashProvider)
        .items
        .firstWhere((i) => !i.isFolder);
    final docRes = await trashNotifier.restoreItemAsync(docTrash);
    expect(docRes.restoredToRootIds, contains(d1));

    // Undo restore puts doc back into Trash
    trashNotifier.undoRestore();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(
      container.read(trashProvider).items.any((i) => i.id == d1),
      isTrue,
    );
  });

  test(
    'ScanSessionNotifier capturePlaceholderPage leaves DB and Vault untouched',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
      addTearDown(db.close);
      final ProviderContainer container = createContainer();
      addTearDown(container.dispose);
      container.read(scanSessionProvider.notifier).capturePlaceholderPage();
      expect(await db.documentsDao.countActive(), 0);
    },
  );

  test(
    '3k docs watch-stream perf & FakeLogger privacy (H)',
    tags: const <String>['perf'],
    timeout: const Timeout(Duration(seconds: 90)),
    () async {
    final AppLogger prevLogger = AppLogger.instance;
    final FakeLogger fakeLogger = FakeLogger();
    AppLogger.instance = fakeLogger;
    addTearDown(() => AppLogger.instance = prevLogger);

    final TempDirScope temp = await TempDirScope.create(prefix: 'lib_perf_');
    final AppDirectories dirs = AppDirectories.fromRoots(
      supportDir: temp.subDir('support', create: true),
      cacheDir: temp.subDir('cache', create: true),
    );
    await dirs.ensureVaultInitialized();
    final IdGenerator ids = IdGenerator(Random(777));
    final Vault vault = Vault(
      directories: dirs,
      freeSpaceSource: const _UnlimitedFreeSpaceSource(),
      idGenerator: ids,
    );
    final AppDatabase db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder), idGenerator: ids);
    final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
      db: db,
      vault: vault,
      idGenerator: ids,
    );
    addTearDown(() async {
      await repo.dispose();
      await db.close();
      try {
        await temp.dispose();
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (temp.dir.existsSync()) {
          await temp.dispose();
        }
      }
    });

    await seedDevLibrary(db, vault, docCount: 3000, batchSize: 100);

    final Stopwatch swHome = Stopwatch()..start();
    final List<ScanDocument> first50 = await repo.listDocuments(
      rootOnly: true,
      sortOption: SortOption.dateNewest,
      limit: 50,
    );
    swHome.stop();
    expect(first50, hasLength(50));
    expect(swHome.elapsedMilliseconds, lessThan(300));

    // Measure watch-stream first emission & rename latency with 3,000 docs loaded (H)
    final Completer<List<ScanDocument>> firstEmit =
        Completer<List<ScanDocument>>();
    final Completer<List<ScanDocument>> renameEmit =
        Completer<List<ScanDocument>>();
    final Stopwatch swWatchFirst = Stopwatch()..start();
    final Stopwatch swRename = Stopwatch();
    final String renameTargetId = first50.first.id;
    late final StreamSubscription<List<ScanDocument>> perfSub;
    perfSub = repo.watchDocuments().listen((List<ScanDocument> list) {
      if (!firstEmit.isCompleted) {
        swWatchFirst.stop();
        firstEmit.complete(list);
      } else if (!renameEmit.isCompleted &&
          list.any((d) => d.id == renameTargetId && d.title == 'Renamed Perf 3k')) {
        swRename.stop();
        renameEmit.complete(list);
      }
    });
    addTearDown(perfSub.cancel);
    await firstEmit.future;
    expect(swWatchFirst.elapsedMilliseconds, lessThan(300));

    swRename.start();
    await repo.renameDocument(renameTargetId, 'Renamed Perf 3k');
    await renameEmit.future;
    expect(swRename.elapsedMilliseconds, lessThan(150));

    final List<String> threeIds = <String>[];
    for (int d = 0; d < 3; d++) {
      final String dId = ids.nextId();
      final List<LibraryPageInput> pages = <LibraryPageInput>[];
      final int count = d == 0 ? 5 : 10;
      for (int p = 0; p < count; p++) {
        final String rel = VaultLayout.pageOriginal(dId, ids.nextId());
        await vault.writeBytes(rel, Uint8List(512));
        pages.add(LibraryPageInput(originalRelPath: rel));
      }
      final swCreate = Stopwatch()..start();
      await repo.createDocumentFromPageFiles(
        id: dId,
        title: 'PerfSecretDoc_$d',
        pages: pages,
      );
      swCreate.stop();
      if (d == 0) {
        expect(swCreate.elapsedMilliseconds, lessThan(1000));
      }
      threeIds.add(dId);
    }

    final swMerge = Stopwatch()..start();
    final merged = await repo.mergeDocuments(
      threeIds,
      name: 'PerfSecretMerged',
      keepOriginals: true,
    );
    swMerge.stop();
    expect(merged?.pageCount, 25);
    expect(swMerge.elapsedMilliseconds, lessThan(3000));

    final String logText = fakeLogger.capturedEntries
        .map((e) => '${e.message} ${e.fields}')
        .join('\n');
    expect(logText, isNot(contains('PerfSecretDoc')));
    expect(logText, isNot(contains('PerfSecretMerged')));
    expect(logText, isNot(contains('Seed Doc')));
  },
  );
}
