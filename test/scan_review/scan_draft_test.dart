import 'dart:io';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/core/storage/free_space_source.dart';
import 'package:docscanner/features/scan_review/application/scan_draft_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/data/file_scan_draft_store.dart';
import 'package:docscanner/features/scan_review/domain/page_photo.dart';
import 'package:docscanner/features/scan_review/domain/scan_filter.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _Space implements FreeSpaceSource {
  _Space(this.bytes);
  int? bytes;
  @override
  Future<int?> freeBytes() async => bytes;
}

String _id(int n) => n.toRadixString(16).padLeft(32, '0');

void main() {
  late Directory root;
  late _Space space;
  final List<ProviderContainer> open = <ProviderContainer>[];

  setUp(() {
    root = Directory.systemTemp.createTempSync('draft_test');
    space = _Space(null);
  });
  tearDown(() async {
    for (final ProviderContainer c in open) {
      await c.read(scanDraftStoreProvider)!.settled();
      c.dispose();
    }
    open.clear();
    root.deleteSync(recursive: true);
  });

  /// A new run of the app on the same storage.
  ProviderContainer run() {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        productionScanDraftStoreProvider.overrideWithValue(
          FileScanDraftStore(() async => root, freeSpace: space),
        ),
      ],
    );
    open.add(c);
    return c;
  }

  ScanSessionNotifier session(ProviderContainer c) =>
      c.read(scanSessionProvider.notifier);

  Future<void> take(ProviderContainer c, int n) async {
    session(c);
    final FileScanDraftStore store =
        c.read(scanDraftStoreProvider)! as FileScanDraftStore;
    final String path = await store.newPhotoPath(_id(n));
    File(path).writeAsBytesSync(<int>[n, 1, 2, 3]);
    session(c).addPhoto(id: _id(n), path: await store.keep(_id(n)), focal: 0.8);
  }

  List<String> ids(ScanSessionState? s) => <String>[
    for (final ScanPage page in s?.pages ?? <ScanPage>[]) page.id,
  ];

  test('a whole photo without its name yet is kept, half a photo is not', () async {
    final ProviderContainer c = run();
    await take(c, 1);
    await c.read(scanDraftStoreProvider)!.settled();
    final String dir = p.dirname(
      c.read(scanSessionProvider).pages.single.photo!.path,
    );
    final List<int> whole = <int>[
      0xFF, 0xD8, ...List<int>.filled(3000, 7), 0xFF, 0xD9, //
    ];
    File(p.join(dir, '${_id(2)}.part')).writeAsBytesSync(whole);
    File(
      p.join(dir, '${_id(3)}.part'),
    ).writeAsBytesSync(whole.sublist(0, 2000));
    final ScanSessionState? later = await run()
        .read(scanDraftStoreProvider)!
        .load();
    expect(ids(later), <String>[_id(1), _id(2)]);
    expect(File(later!.pages.last.photo!.path).readAsBytesSync(), whole);
  });

  test('order, settings and name come back; the photo is untouched', () async {
    final ProviderContainer c = run();
    for (int i = 1; i <= 3; i++) {
      await take(c, i);
    }
    session(c)
      ..movePage(2, 0)
      ..setFilter(0, ScanFilter.blackAndWhite)
      ..rotate(1)
      ..updatePhoto(
        _id(2),
        (PagePhoto x) => x.withCorners(const [
          (x: 0.1, y: 0.1),
          (x: 0.9, y: 0.1),
          (x: 0.9, y: 0.9),
          (x: 0.1, y: 0.9),
        ]),
      )
      ..rename('Rent 2026');
    await c.read(scanDraftStoreProvider)!.settled();

    final ProviderContainer next = run();
    expect(
      next.read(scanSessionProvider).pages,
      isEmpty,
      reason: 'asked first',
    );
    expect(ids(await session(next).pendingDraft()), [_id(3), _id(1), _id(2)]);
    await session(next).restoreDraft();
    final ScanSessionState s = next.read(scanSessionProvider);
    expect(ids(s), [_id(3), _id(1), _id(2)]);
    expect(s.docName, 'Rent 2026');
    expect(s.isNamed, isTrue);
    expect(s.pages[0].filter, ScanFilter.blackAndWhite);
    expect(s.pages[1].rotationQuarterTurns, isNot(0));
    expect(s.pages[2].photo!.corners!.first.x, closeTo(0.1, 1e-6));
    expect(s.pages[2].photo!.focal, 0.8);
    expect(File(s.pages[2].photo!.path).readAsBytesSync(), [2, 1, 2, 3]);
  });

  test(
    'stopped before the list was written: every taken photo is there',
    () async {
      final ProviderContainer c = run();
      await take(c, 1);
      await c.read(scanDraftStoreProvider)!.settled();
      // The second photo is complete, but the app dies at once.
      final FileScanDraftStore other = FileScanDraftStore(() async => root);
      File(await other.newPhotoPath(_id(2))).writeAsBytesSync(<int>[2]);
      await other.keep(_id(2));
      // A third one was only half written and never shown.
      File(await other.newPhotoPath(_id(3))).writeAsBytesSync(<int>[3]);
      expect(ids(await session(run()).pendingDraft()), [_id(1), _id(2)]);
      expect(
        Directory(
          p.join(root.path, 'draft'),
        ).listSync().where((FileSystemEntity e) => e.path.endsWith('.part')),
        isEmpty,
      );
    },
  );

  for (final (String name, String? text) in <(String, String?)>[
    ('missing', null),
    ('cut off', '{"version":1,"pages":[{"id":"'),
    ('nonsense', '{"pages":[1,{"id":5}],"removed":"x","current":"y"}'),
  ]) {
    test('a $name list costs no photo', () async {
      final ProviderContainer c = run();
      await take(c, 1);
      await take(c, 2);
      await c.read(scanDraftStoreProvider)!.settled();
      final File list = File(p.join(root.path, 'draft', 'pages.json'));
      text == null ? list.deleteSync() : list.writeAsStringSync(text);
      expect(ids(await session(run()).pendingDraft())..sort(), [
        _id(1),
        _id(2),
      ]);
    });
  }

  test(
    'deleted and replaced pages stay away, an undone delete comes back',
    () async {
      final ProviderContainer c = run();
      for (int i = 1; i <= 3; i++) {
        await take(c, i);
      }
      final ScanPage second = c.read(scanSessionProvider).pages[1];
      session(c)
        ..deletePage(1)
        ..deletePage(0)
        ..insertPage(0, second)
        ..startRetake(_id(3));
      await take(c, 4);
      await c.read(scanDraftStoreProvider)!.settled();
      expect(ids(c.read(scanSessionProvider)), [_id(2), _id(4)]);
      expect(ids(await session(run()).pendingDraft()), [_id(2), _id(4)]);
    },
  );

  test('a cancelled retake keeps the old photo', () async {
    final ProviderContainer c = run();
    await take(c, 1);
    session(c)
      ..startRetake(_id(1))
      ..cancelRetake();
    await take(c, 2);
    expect(ids(c.read(scanSessionProvider)), [_id(1), _id(2)]);
  });

  test('pages of a new scan are added behind the unfinished one', () async {
    await take(run(), 1);
    final ProviderContainer next = run();
    await take(next, 2);
    await session(next).restoreDraft();
    expect(ids(next.read(scanSessionProvider)), [_id(1), _id(2)]);
  });

  test('discard removes the files, and nothing comes back', () async {
    final ProviderContainer c = run();
    await take(c, 1);
    await session(c).discard();
    await c.read(scanDraftStoreProvider)!.settled();
    expect(root.listSync(), isEmpty);
    expect(await session(run()).pendingDraft(), isNull);
  });

  test('a full phone is noticed before the photo is taken', () async {
    space.bytes = 60 * 1024 * 1024;
    await expectLater(
      run().read(scanDraftStoreProvider)!.newPhotoPath(_id(1)),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.failure,
          'failure',
          isA<StorageFullFailure>(),
        ),
      ),
    );
  });

  test('an empty photo is refused', () async {
    final store = run().read(scanDraftStoreProvider)!;
    File(await store.newPhotoPath(_id(1))).createSync();
    await expectLater(store.keep(_id(1)), throwsA(isA<AppException>()));
  });
}
