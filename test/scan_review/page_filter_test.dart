import 'dart:async';
import 'dart:typed_data';

import 'package:docscanner/app/providers/scan_engine_provider.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/look/page_look.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/features/scan_review/application/page_renderer.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/domain/page_photo.dart';
import 'package:docscanner/features/scan_review/domain/scan_filter.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:docscanner/features/scan_review/presentation/screens/review_scan_screen.dart';
import 'package:docscanner/features/scan_review/presentation/widgets/looked_page_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scan_engine/support/png_writer.dart';

const List<PagePoint> _corners = <PagePoint>[
  (x: 0.2, y: 0.2), (x: 0.8, y: 0.2), (x: 0.8, y: 0.8), (x: 0.2, y: 0.8), //
];
final Uint8List _png = writePng(60, 80, colourType: 2, pixel: (int x, int y) => const <int>[200, 180, 160]);

class _Task<T> implements ScanTask<T> {
  _Task(this.done);
  final Completer<T> done;
  bool cancelled = false;
  @override
  Future<T> get result => done.future;
  @override
  void cancel() {
    cancelled = true;
    if (!done.isCompleted) done.completeError(const ScanException(ScanFailure.cancelled));
  }
}

class _Engine implements ScanEngine {
  final List<(LoadRequest, _Task<EngineImage>)> loads = <(LoadRequest, _Task<EngineImage>)>[];
  final List<FlattenRequest> flats = <FlattenRequest>[];
  final Set<int> broken = <int>{};
  bool isSlow = false;

  Iterable<(LoadRequest, _Task<EngineImage>)> get large => loads.where((l) => l.$1.target == ScanTarget.preview);

  @override
  ScanTask<EngineImage> load(LoadRequest request) {
    final _Task<EngineImage> task = _Task<EngineImage>(Completer<EngineImage>());
    loads.add((request, task));
    if (!isSlow) finish(task);
    return task;
  }

  void finish(_Task<EngineImage> task) => task.done.complete(
    EngineImage(
      jpeg: Uint8List.fromList(_png), width: 60, height: 80, sourceWidth: 60, sourceHeight: 80,
      sourceFormat: ScanImageFormat.jpeg, timings: const <StageTiming>[], //
    ),
  );

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) {
    flats.add(request);
    final _Task<FlatPage> task = _Task<FlatPage>(Completer<FlatPage>());
    if (broken.contains(flats.length)) {
      task.done.completeError(const ScanException(ScanFailure.damaged));
    } else {
      task.done.complete(
        FlatPage(
          jpeg: _png, width: 60, height: 80, proportions: const PageProportions(0.75, measured: 0.75),
          degrees: 0.5, tiltConfidence: 1, timings: const <StageTiming>[], //
        ),
      );
    }
    return task;
  }

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) => throw UnimplementedError();
  @override
  Future<ImageHeader> inspect(ImageSource source) => throw UnimplementedError();
  @override
  Future<void> dispose() async {}
}

void main() {
  late _Engine engine;
  late ProviderContainer box;
  ScanSessionNotifier session() => box.read(scanSessionProvider.notifier);

  void addPage(String id) => session()
    ..addPhoto(id: id, path: '/$id.jpg')
    ..updatePhoto(id, (PagePhoto p) => p.withCorners(_corners));

  setUp(() {
    engine = _Engine();
    box = ProviderContainer(overrides: [scanEngineProvider.overrideWithValue(engine)]);
    addTearDown(box.dispose);
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(container: box, child: const MaterialApp(home: ReviewScanScreen(initialMode: 'color'))),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the strip and the page show the real picture; the newest filter wins', (WidgetTester tester) async {
    addPage('a');
    await open(tester);
    expect(find.byType(LookedPageView), findsNWidgets(6), reason: 'the page and five filters');
    expect(engine.flats, hasLength(1), reason: 'the crop is made once for all of them');
    expect(engine.loads.map((l) => l.$1.look.filter).toSet(), PageFilter.values.toSet());

    engine.isSlow = true;
    await choose(tester, 'Grayscale');
    await choose(tester, 'B&W');
    expect(engine.large.map((l) => l.$1.look.filter), <PageFilter>[PageFilter.grey, PageFilter.blackWhite]);
    expect(engine.large.first.$2.cancelled, isTrue);
    expect(engine.large.last.$2.cancelled, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'the last picture stays meanwhile');
    engine.finish(engine.large.last.$2);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(box.read(scanSessionProvider).pages.single.filter, ScanFilter.blackAndWhite);
    expect(engine.flats, hasLength(1), reason: 'a filter never changes the crop');
    // Always from the flat page without a filter, never from an earlier result.
    expect((engine.large.last.$1.source as BytesImageSource).bytes, same(_png));
  });

  testWidgets('apply to all sets the filter on every page', (WidgetTester tester) async {
    addPage('a');
    addPage('b');
    addPage('c');
    await open(tester);
    await tester.tap(find.text('Apply to all pages'));
    await tester.pump();
    await choose(tester, 'Vivid Light');
    expect(box.read(scanSessionProvider).pages.map((ScanPage p) => p.filter).toSet(), <ScanFilter>{ScanFilter.vividLight});
  });

  testWidgets('a photo that cannot be read says so and can be tried again', (WidgetTester tester) async {
    engine.broken.add(1);
    addPage('a');
    await open(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('again').last);
    await tester.pump();
    await tester.pump();
    expect(engine.flats, hasLength(2));
    expect(find.byIcon(Icons.broken_image), findsNothing);
  });

  group('saving in full quality', () {
    List<ScanPage> pages(int count) {
      for (int i = 0; i < count; i++) {
        addPage('p$i');
      }
      session().applyFilterToAll(ScanFilter.autoEnhance);
      return box.read(scanSessionProvider).pages;
    }

    test('every page once, with its filter, in order, with progress', () async {
      final List<String> stored = <String>[];
      final List<int> progress = <int>[];
      final Map<String, ScanFailure> failed = await PageRenderer(engine).run(
        pages(4), FullSizeCap.high,
        onPage: (ScanPage p, FlatPage r) async => stored.add(p.id),
        onProgress: (int done, int all) => progress.add(done), //
      );
      expect(stored, <String>['p0', 'p1', 'p2', 'p3']);
      expect(progress, <int>[1, 2, 3, 4]);
      expect(failed, isEmpty);
      expect(engine.flats.map((FlattenRequest r) => (r.target.longSide, r.look.filter)).toSet(), <(int, PageFilter)>{(3508, PageFilter.enhance)});
    });

    test('a damaged photo is named and the other pages are still made', () async {
      engine.broken.add(2);
      final List<String> stored = <String>[];
      final Map<String, ScanFailure> failed = await PageRenderer(engine).run(
        pages(3), FullSizeCap.standard,
        onPage: (ScanPage p, FlatPage r) async => stored.add(p.id), //
      );
      expect(stored, <String>['p0', 'p2']);
      expect(failed, <String, ScanFailure>{'p1': ScanFailure.damaged});
    });

    test('cancel stops the run and keeps what was handed over', () async {
      final PageRenderer renderer = PageRenderer(engine);
      final List<String> stored = <String>[];
      await expectLater(
        renderer.run(
          pages(5), FullSizeCap.standard,
          onPage: (ScanPage p, FlatPage r) async {
            stored.add(p.id);
            if (stored.length == 2) renderer.cancel();
          }, //
        ),
        throwsA(isA<ScanException>().having((ScanException e) => e.failure, 'failure', ScanFailure.cancelled)),
      );
      expect(stored, <String>['p0', 'p1']);
    });
  });

  test('the angle found once is kept for the saved page; new corners drop it', () async {
    addPage('a');
    PagePhoto photo() => box.read(scanSessionProvider).pages.single.photo!;
    final FlatPage flat = await engine.flatten(FlattenRequest(source: const ImageSource.file('/a.jpg'), corners: _corners, target: ScanTarget.preview)).result;
    session().updatePhoto('a', (PagePhoto p) => p.withFlat(flat));
    session().rotate(0);
    expect((photo().degrees, photo().flat, photo().corners), (0.5, null, _corners));
    session().setFilter(0, ScanFilter.grayscale);
    final ScanPage page = box.read(scanSessionProvider).pages.single;
    expect((page.edits.degrees, page.edits.corners, page.filter.key, page.rotationQuarterTurns), (0.5, _corners, 'grayscale', 1));
    session().updatePhoto('a', (PagePhoto p) => p.withCorners(_corners));
    expect(photo().degrees, isNull);
  });
}
