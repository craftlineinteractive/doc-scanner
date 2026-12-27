import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/app/providers/scan_engine_provider.dart';
import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/models/scan_document.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/utils/clock_provider.dart';
import 'package:docscanner/features/document_viewer/data/database_stored_pages.dart';
import 'package:docscanner/features/document_viewer/domain/stored_pages.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/data/database_library_repository.dart';
import 'package:docscanner/features/home/domain/library_types.dart';
import 'package:docscanner/features/scan_review/application/save_scan.dart';
import 'package:docscanner/features/scan_review/application/scan_draft_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_saver_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/data/database_scan_saver.dart';
import 'package:docscanner/features/scan_review/data/file_scan_draft_store.dart';
import 'package:docscanner/features/scan_review/domain/document_namer.dart';
import 'package:docscanner/features/scan_review/domain/scan_filter.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:docscanner/features/scan_review/domain/scan_saver.dart';
import 'package:docscanner/features/settings/domain/app_date_formatter.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  @override
  void cancel() {}
}

/// Pages are their photo's first byte, ten times.
class _Engine implements ScanEngine {
  Set<int> bad = <int>{};

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) {
    final int n = File(
      (request.source as FileImageSource).path,
    ).readAsBytesSync().first;
    return _Task<FlatPage>(
      bad.contains(n)
          ? Future<FlatPage>.error(const ScanException(ScanFailure.damaged))
          : Future<FlatPage>.value(
              FlatPage(
                jpeg: Uint8List.fromList(List<int>.filled(10, n)),
                width: 70,
                height: 100,
                proportions: const PageProportions(0.7, measured: 0.7),
                degrees: 0.5,
                tiltConfidence: 1,
                timings: const <StageTiming>[],
              ),
            ),
    );
  }

  @override
  ScanTask<EngineImage> load(LoadRequest request) => _Task<EngineImage>(
    Future<EngineImage>.value(
      EngineImage(
        jpeg: Uint8List.fromList(<int>[9]),
        width: 7,
        height: 10,
        sourceWidth: 70,
        sourceHeight: 100,
        sourceFormat: ScanImageFormat.jpeg,
        timings: const <StageTiming>[],
      ),
    ),
  );
  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) =>
      throw const ScanException(ScanFailure.internal);
  @override
  Future<ImageHeader> inspect(ImageSource source) =>
      throw const ScanException(ScanFailure.internal);
  @override
  Future<void> dispose() async {}
}

/// The phone is full from call [fullAt] on.
class _Space implements FreeSpaceSource {
  int calls = 0;
  int fullAt = 1 << 30;
  @override
  Future<int?> freeBytes() async => ++calls >= fullAt ? 0 : 1 << 40;
}

String _id(int n) => n.toRadixString(16).padLeft(32, '0');

void main() {
  late Directory root;
  late AppDirectories dirs;
  late AppDatabase db;
  late DatabaseLibraryRepository library;
  late _Space space;
  late _Engine engine;
  late Vault vault;
  final List<ProviderContainer> open = <ProviderContainer>[];

  setUp(() async {
    root = Directory.systemTemp.createTempSync('save_test');
    dirs = AppDirectories.fromRoots(
      supportDir: Directory('${root.path}/support')..createSync(),
      cacheDir: Directory('${root.path}/cache')..createSync(),
    );
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    space = _Space();
    engine = _Engine();
    vault = Vault(directories: dirs, freeSpaceSource: space);
    library = DatabaseLibraryRepository(db: db, vault: vault);
  });
  tearDown(() async {
    for (final ProviderContainer c in open) {
      await c.read(scanDraftStoreProvider)!.settled();
      c.dispose();
    }
    open.clear();
    await library.dispose();
    await db.close();
    root.deleteSync(recursive: true);
  });

  /// A new run of the app on the same storage.
  ProviderContainer run() {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        scanEngineProvider.overrideWithValue(engine),
        libraryRepositoryProvider.overrideWithValue(library),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 27, 14, 5)),
        productionScanDraftStoreProvider.overrideWithValue(
          FileScanDraftStore(() async => dirs.supportDir),
        ),
        productionScanSaverProvider.overrideWithValue(
          DatabaseScanSaver(
            library: library,
            vault: () async => vault,
            engine: engine,
          ),
        ),
      ],
    );
    open.add(c);
    return c;
  }

  ScanSessionNotifier session(ProviderContainer c) =>
      c.read(scanSessionProvider.notifier);
  Future<ScanDocument?> save(ProviderContainer c, [CancellationToken? t]) =>
      c.read(saveScanProvider.notifier).save(cancel: t);

  Future<void> take(ProviderContainer c, int n) async {
    final FileScanDraftStore store =
        c.read(scanDraftStoreProvider)! as FileScanDraftStore;
    final String path = await store.newPhotoPath(_id(n));
    File(path).writeAsBytesSync(<int>[n, 1, 2, 3]);
    session(c).addPhoto(
      id: _id(n),
      path: await store.keep(_id(n)),
      filter: ScanFilter.vividLight,
      corners: const [(x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1)],
    );
  }

  List<File> stored() => <File>[
    for (final String area in <String>['docs', 'thumbs', 'tmp'])
      if (dirs.resolveVaultDir(area).existsSync())
        ...dirs
            .resolveVaultDir(area)
            .listSync(recursive: true)
            .whereType<File>(),
  ];

  Future<void> nothingLeftAndScanIntact(ProviderContainer c, int pages) async {
    expect(stored(), isEmpty);
    expect(await library.listDocuments(), isEmpty);
    expect(c.read(scanSessionProvider).pageCount, pages);
    expect(c.read(scanSessionProvider).savingAs, isNull);
    final ScanSessionState? later = await run()
        .read(scanSessionProvider.notifier)
        .pendingDraft();
    expect(later?.pageCount, pages);
    for (final ScanPage p in later!.pages) {
      expect(File(p.photo!.path).existsSync(), isTrue);
    }
  }

  test('pages, small pictures and rows appear together, in order', () async {
    final ProviderContainer c = run();
    for (final int n in <int>[1, 2, 3]) {
      await take(c, n);
    }
    session(c).movePage(2, 0);
    final ScanDocument doc = (await save(c))!;
    expect(doc.title, 'Doc Scanner 27 Dec 2026 2.05 PM');
    expect(doc.pageCount, 3);
    final List<LibraryPageRecord> pages = await library.listPages(doc.id);
    expect(
      <int>[
        for (final LibraryPageRecord p in pages)
          (await vault.readBytes(p.processedRelPath!)).first,
      ],
      <int>[3, 1, 2],
    );
    expect(await vault.readBytes(pages.first.originalRelPath), <int>[
      3,
      1,
      2,
      3,
    ]);
    expect(pages.first.filterKey, 'vivid_light');
    expect(pages.first.edits.corners, hasLength(4));
    expect(doc.sizeBytesExact, 3 * 14);
    expect(stored(), hasLength(9));
    // The scan is over, also for the next start.
    expect(c.read(scanSessionProvider).pages, isEmpty);
    expect(await session(run()).pendingDraft(), isNull);
  });

  test('saved pages can be put in another order', () async {
    final ProviderContainer c = run();
    for (final int n in <int>[1, 2, 3]) {
      await take(c, n);
    }
    final String id = (await save(c))!.id;
    final DatabaseStoredPages pages = DatabaseStoredPages(
      db: db,
      vault: () async => vault,
      engine: engine,
    );
    final List<String> ids = <String>[
      for (final StoredPage p in await pages.of(id)) p.id,
    ];
    // Two quick moves, the second counted from the first one's result.
    await Future.wait(<Future<void>>[
      pages.move(id, 0, 2),
      pages.move(id, 0, 1),
      pages.move(id, 0, 9),
    ]);
    expect(
      <String>[for (final StoredPage p in await pages.of(id)) p.id],
      <String>[ids[2], ids[1], ids[0]],
    );
  });

  test(
    'a phone that is full at any moment leaves the scan as it was',
    () async {
      final ProviderContainer c = run();
      await take(c, 1);
      await take(c, 2);
      space.calls = 0;
      // Original, page and small picture of two pages.
      for (int at = 1; at <= 6; at++) {
        space
          ..calls = 0
          ..fullAt = at;
        await expectLater(
          save(c),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.failure,
              'failure',
              isA<StorageFullFailure>(),
            ),
          ),
          reason: 'write $at',
        );
        await nothingLeftAndScanIntact(c, 2);
      }
      space.fullAt = 1 << 30;
      expect((await save(c))!.pageCount, 2);
    },
  );

  test('a page that cannot be made is named, and nothing is saved', () async {
    final ProviderContainer c = run();
    await take(c, 1);
    await take(c, 2);
    engine.bad = <int>{2};
    await expectLater(
      save(c),
      throwsA(isA<PageNotSaved>().having((PageNotSaved e) => e.number, 'n', 2)),
    );
    await nothingLeftAndScanIntact(c, 2);
  });

  test(
    'cancel leaves the scan; a second tap makes no second document',
    () async {
      final ProviderContainer c = run();
      await take(c, 1);
      await take(c, 2);
      final CancellationToken token = CancellationToken();
      final Future<ScanDocument?> first = save(c, token);
      expect(await save(c), isNull);
      token.cancel();
      await expectLater(first, throwsA(isA<AppException>()));
      await nothingLeftAndScanIntact(c, 2);
      final List<ScanDocument?> both = await Future.wait(
        <Future<ScanDocument?>>[save(c), save(c)],
      );
      expect(both.whereType<ScanDocument>(), hasLength(1));
      expect(await library.listDocuments(), hasLength(1));
    },
  );

  group('added to a saved document', () {
    late ProviderContainer c;
    late ScanDocument first;

    setUp(() async {
      c = run();
      await take(c, 1);
      await take(c, 2);
      first = (await save(c))!;
      session(c).startIn(null, addTo: first.id);
      await take(c, 3);
      await take(c, 4);
    });
    Future<List<int>> order(String id) async => <int>[
      for (final LibraryPageRecord p in await library.listPages(id))
        (await vault.readBytes(p.processedRelPath!)).first,
    ];

    test('the pages go behind the others', () async {
      final ScanDocument all = (await save(c))!;
      expect((all.id, all.title, all.pageCount), (first.id, first.title, 4));
      expect(await order(first.id), <int>[1, 2, 3, 4]);
      expect(all.sizeBytesExact, 4 * 14);
      expect(stored(), hasLength(12));
      expect(c.read(scanSessionProvider).addTo, isNull);
      expect(await library.listDocuments(), hasLength(1));
    });

    test('a full phone leaves document and scan as they were', () async {
      for (int at = 1; at <= 6; at++) {
        space
          ..calls = 0
          ..fullAt = at;
        await expectLater(save(c), throwsA(isA<AppException>()));
        expect(await order(first.id), <int>[1, 2]);
        expect(stored(), hasLength(6), reason: 'write $at');
        expect(c.read(scanSessionProvider).pageCount, 2);
      }
      final ScanSessionState? later = await session(run()).pendingDraft();
      expect(later?.addTo, first.id);
    });

    test('a document that is gone gets replaced by a new one', () async {
      await library.softDeleteDocuments(<String>{first.id});
      final ScanDocument other = (await save(c))!;
      expect(other.id, isNot(first.id));
      expect(await order(other.id), <int>[3, 4]);
      expect(await order(first.id), <int>[1, 2]);
    });

    for (final bool isDone in <bool>[false, true]) {
      test('stopped in the middle, all written: $isDone', () async {
        final String id = _id(99);
        await session(c).markSaving(id);
        if (isDone) {
          await c
              .read(scanSaverProvider)!
              .save(
                SaveRequest(
                  id: id,
                  name: 'x',
                  pages: c.read(scanSessionProvider).pages,
                  addTo: first.id,
                ),
              );
        }
        final ScanSessionState? later = await session(run()).pendingDraft();
        expect(later?.pageCount, isDone ? null : 2);
        expect(await order(first.id), isDone ? <int>[1, 2, 3, 4] : <int>[1, 2]);
      });
    }
  });

  test('stopped while saving: files go, the scan is offered again', () async {
    final ProviderContainer c = run();
    await take(c, 1);
    final String half = _id(77);
    await session(c).markSaving(half);
    await vault.writeBytes('docs/$half/${_id(5)}_orig.jpg', Uint8List(4));
    final ScanSessionState? found = await session(run()).pendingDraft();
    expect(found?.pageCount, 1);
    expect(found?.savingAs, isNull);
    expect(stored(), isEmpty);
  });

  for (final bool isTrashed in <bool>[false, true]) {
    test(
      'stopped just after saving (in Trash: $isTrashed): not offered',
      () async {
        final ProviderContainer c = run();
        await take(c, 1);
        final String id = _id(88);
        await session(c).markSaving(id);
        await c
            .read(scanSaverProvider)!
            .save(
              SaveRequest(
                id: id,
                name: 'Kept',
                pages: c.read(scanSessionProvider).pages,
              ),
            );
        if (isTrashed) await library.softDeleteDocuments(<String>{id});
        final int files = stored().length;
        expect(await session(run()).pendingDraft(), isNull);
        expect(
          stored(),
          hasLength(files),
          reason: 'the document keeps its files',
        );
        expect(await library.listPages(id), hasLength(1));
      },
    );
  }

  test('folder and own name are used, with a number when taken', () async {
    final String folder = (await library.createFolder(
      name: 'Bills',
      categoryColorKey: 'blue',
      iconKey: 'folder',
    )).id;
    final List<String> titles = <String>[];
    for (int n = 1; n <= 3; n++) {
      final ProviderContainer c = run();
      session(c).startIn(folder);
      await take(c, n);
      session(c)
        ..startIn(null) // Too late: the scan has begun.
        ..rename('Rent');
      final ScanDocument doc = (await save(c))!;
      expect(doc.folderId, folder);
      titles.add(doc.title);
    }
    expect(titles, <String>['Rent', 'Rent (2)', 'Rent (3)']);
    // A folder that is gone by now.
    final ProviderContainer c = run();
    session(c).startIn(folder);
    await take(c, 9);
    await library.softDeleteFolder(folder);
    expect((await save(c))!.folderId, isNull);
  });

  test('names from the pattern are always allowed', () {
    final DateTime at = DateTime(2026, 1, 2, 9, 30);
    String name(String pattern, SettingsDateTimeFormat f) =>
        automaticDocumentName(pattern, at, AppDateFormatter(f));
    expect(
      name('Scan {date} {time}', SettingsDateTimeFormat.format2),
      'Scan 02-01-2026 09.30',
    );
    expect(name('a/b:c*? "x"', SettingsDateTimeFormat.format1), 'a-b.c x');
    expect(name('???', SettingsDateTimeFormat.format1), 'Scan');
    final String long = name('ક્ષ' * 40, SettingsDateTimeFormat.format1);
    expect(long.length, lessThanOrEqualTo(40));
    expect(long.endsWith('ક્ષ'), isTrue);
    expect(freeDocumentName('x' * 40, <String>['X' * 40]), '${'x' * 36} (2)');
  });
}
