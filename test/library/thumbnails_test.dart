import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/database/database_models.dart';
import 'package:docscanner/core/database/natural_order.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/core/storage/app_directories.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/core/storage/page_image_store.dart';
import 'package:docscanner/core/storage/vault.dart';
import 'package:docscanner/core/storage/vault_layout.dart';
import 'package:docscanner/core/utils/id_generator.dart';
import 'package:docscanner/features/library/application/thumbnail_provider.dart';
import 'package:docscanner/features/library/data/database_thumbnail_repository.dart';
import 'package:docscanner/features/library/domain/thumbnail_repository.dart';
import 'package:docscanner/features/library/presentation/widgets/document_thumbnail.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Done implements ScanTask<EngineImage> {
  _Done(this.result);
  @override
  final Future<EngineImage> result;
  @override
  void cancel() {}
}

/// Answers every load with a new picture of a fixed size.
class _FakeEngine implements ScanEngine {
  int loads = 0;
  int size = 1000;
  ScanFailure? failure;
  Future<void> Function()? during;

  @override
  ScanTask<EngineImage> load(LoadRequest request) => _Done(_make());

  Future<EngineImage> _make() async {
    loads++;
    await during?.call();
    if (failure != null) throw ScanException(failure!);
    return EngineImage(
      jpeg: Uint8List(size)..[0] = loads,
      width: 10, height: 14, sourceWidth: 10, sourceHeight: 14,
      sourceFormat: ScanImageFormat.jpeg, timings: const <StageTiming>[], //
    );
  }

  @override
  Future<ImageHeader> inspect(ImageSource source) => throw UnimplementedError();
  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) => throw UnimplementedError();
  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) => throw UnimplementedError();
  @override
  Future<void> dispose() async {}
}

void main() {
  late Directory root;
  late AppDatabase db;
  late Vault vault;
  late _FakeEngine engine;
  late DatabaseThumbnailRepository thumbs;
  final IdGenerator ids = IdGenerator();

  DatabaseThumbnailRepository repo({int? memory}) => DatabaseThumbnailRepository(
    db: db, vault: () async => vault, engine: engine,
    memoryBytes: memory ?? kThumbnailMemoryBytes, //
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('thumbs');
    db = AppDatabase(NativeDatabase.memory(setup: registerNaturalOrder));
    vault = Vault(
      directories: AppDirectories.fromRoots(
        supportDir: Directory('${root.path}/s'),
        cacheDir: Directory('${root.path}/c'),
      ),
      freeSpaceSource: const UnknownFreeSpace(),
    );
    engine = _FakeEngine();
    thumbs = repo();
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  Future<({String doc, String page, String path})> addDoc(String title) async {
    final String doc = ids.nextId(), page = ids.nextId();
    final String path = await PageImageStore(
      vault,
    ).saveOriginal(doc, page, Uint8List(50));
    await db.documentsDao.createWithPages(
      id: doc,
      title: title,
      pages: <NewPageInput>[NewPageInput(originalRelPath: path)],
    );
    final String real = (await db.pagesDao.firstPage(doc))!.id;
    return (doc: doc, page: real, path: path);
  }

  test('made once, then kept in memory and on disk', () async {
    final d = await addDoc('A');
    final DocumentRow before = (await db.documentsDao.getById(d.doc))!;
    final List<Uint8List?> both = await Future.wait(<Future<Uint8List?>>[
      thumbs.forDocument(d.doc), thumbs.forDocument(d.doc), //
    ]);
    expect(both[0], same(both[1]));
    await thumbs.forDocument(d.doc);
    expect(engine.loads, 1);

    // A new start of the app reads the stored file.
    expect((await repo().forDocument(d.doc))![0], 1);
    expect(engine.loads, 1);
    final PageRow page = (await db.pagesDao.firstPage(d.doc))!;
    expect(VaultLayout.parse(page.thumbRelPath!)!.kind, VaultPathKind.pageThumb);
    expect(
      (await db.documentsDao.getById(d.doc))!.modifiedAtMs,
      before.modifiedAtMs,
      reason: 'a thumbnail is not an edit',
    );
    expect(await db.pagesDao.allReferencedRelPaths(), contains(page.thumbRelPath));
  });

  test('a changed page gets a new picture', () async {
    final d = await addDoc('A');
    await thumbs.forDocument(d.doc);
    final File file = vault.absoluteFile(d.path);
    file.setLastModifiedSync(DateTime.now().add(const Duration(minutes: 1)));
    expect((await thumbs.forDocument(d.doc))![0], 2);
  });

  test('a page that changes while its picture is made is done again', () async {
    final d = await addDoc('A');
    engine.during = () async {
      engine.during = null;
      vault.absoluteFile(d.path).writeAsBytesSync(Uint8List(77));
    };
    expect((await thumbs.forDocument(d.doc))![0], 2);
  });

  test('memory stays within its limit; oldest goes first', () async {
    thumbs = repo(memory: 2500);
    final List<({String doc, String page, String path})> docs =
        <({String doc, String page, String path})>[
          for (final String t in <String>['A', 'B', 'C']) await addDoc(t),
        ];
    for (final d in docs) {
      await thumbs.forDocument(d.doc);
      expect(thumbs.memoryUsed, lessThanOrEqualTo(2500));
    }
    expect(thumbs.memoryUsed, 2000);
  });

  test('no page, a missing file or an engine failure give no picture', () async {
    final d = await addDoc('A');
    engine.failure = ScanFailure.engineUnavailable;
    expect(await thumbs.forDocument(d.doc), isNull);
    engine.failure = null;
    expect(await thumbs.forDocument(d.doc), isNotNull, reason: 'tried again');
    vault.absoluteFile(d.path).deleteSync();
    expect(await repo().forDocument(d.doc), isNull);
    expect(await thumbs.forDocument('0' * 32), isNull);
  });

  test('an original is written once and never replaced', () async {
    final PageImageStore store = PageImageStore(vault);
    final String doc = ids.nextId(), page = ids.nextId();
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
    final String path = await store.saveOriginal(doc, page, bytes, ext: 'png');
    for (final String ext in <String>['png', 'jpg']) {
      await expectLater(
        store.saveOriginal(doc, page, Uint8List(9), ext: ext),
        throwsA(isA<AppException>()),
      );
    }
    await store.saveProcessed(doc, page, Uint8List(5));
    await store.saveProcessed(doc, page, Uint8List(6));
    expect(await vault.readBytes(path), bytes);
    expect(await vault.listAreaFiles(kVaultTmpDir), isEmpty);
  });

  testWidgets('card shows the drawn page until a real one exists', (
    WidgetTester tester,
  ) async {
    final Completer<Uint8List?> answer = Completer<Uint8List?>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          thumbnailRepositoryProvider.overrideWithValue(_Later(answer.future)),
        ],
        child: MaterialApp(
          home: Center(
            child: SizedBox(
              width: 48,
              height: 60,
              child: DocumentThumbnail(
                documentId: 'x',
                modifiedAt: DateTime(2026),
                placeholder: const Text('drawn', textDirection: TextDirection.ltr),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('drawn'), findsOneWidget);
    answer.complete(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('drawn'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Later implements ThumbnailRepository {
  _Later(this.answer);
  final Future<Uint8List?> answer;
  @override
  Future<Uint8List?> forDocument(String documentId) => answer;
}
