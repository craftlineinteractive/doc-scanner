import 'dart:async';
import 'dart:typed_data';

import 'package:docscanner/app/providers/scan_engine_provider.dart';
import 'package:docscanner/core/scan_engine/domain/crop/corner_editor.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/core/theme/app_colors.dart';
import 'package:docscanner/core/widgets/camera/crop_magnifier.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/domain/crop_shape.dart';
import 'package:docscanner/features/scan_review/domain/page_photo.dart';
import 'package:docscanner/features/scan_review/presentation/screens/adjust_screen.dart';
import 'package:docscanner/features/scan_review/presentation/widgets/photo_crop_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scan_engine/support/png_writer.dart';

const List<PagePoint> _found = <PagePoint>[
  (x: 0.2, y: 0.2), (x: 0.8, y: 0.2), (x: 0.8, y: 0.8), (x: 0.2, y: 0.8), //
];

final Uint8List _png = writePng(60, 80, colourType: 2, pixel: (int x, int y) => const <int>[200, 180, 160]);

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  bool cancelled = false;
  @override
  void cancel() => cancelled = true;
}

class _Engine implements ScanEngine {
  bool sure = true;
  ScanFailure? opening;
  final List<FlattenRequest> asked = <FlattenRequest>[];
  // Made on first use, so that it belongs to the clock of the test.
  late final Completer<FlatPage> flat = Completer<FlatPage>();
  _Task<FlatPage>? flattening;

  @override
  ScanTask<EngineImage> load(LoadRequest request) => _Task<EngineImage>(() async {
    if (opening != null) throw ScanException(opening!);
    return EngineImage(
      jpeg: _png, width: 60, height: 80, sourceWidth: 3000, sourceHeight: 4000,
      sourceFormat: ScanImageFormat.jpeg, timings: const <StageTiming>[], //
    );
  }());

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) => _Task<EdgeFinding>(() async {
    if (opening != null) throw ScanException(opening!);
    return EdgeFinding(
      edges: PageEdges(others: const <PageOutline>[], corners: _found, confidence: sure ? 0.95 : 0.5, isSure: sure, doubt: sure ? null : EdgeDoubt.weakEdges),
      sourceWidth: 3000, sourceHeight: 4000, timings: const <StageTiming>[], //
    );
  }());

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) {
    asked.add(request);
    return flattening = _Task<FlatPage>(flat.future);
  }

  @override
  Future<ImageHeader> inspect(ImageSource source) => throw UnimplementedError();
  @override
  Future<void> dispose() async {}
}

final FlatPage _flat = FlatPage(
  jpeg: Uint8List(1), width: 10, height: 14, proportions: const PageProportions(0.7, measured: 0.7),
  degrees: 0, tiltConfidence: 0, timings: const <StageTiming>[], //
);

void main() {
  late _Engine engine;
  late ProviderContainer box;
  late int finished;

  Future<void> open(WidgetTester tester) async {
    finished = 0;
    box = ProviderContainer(overrides: [scanEngineProvider.overrideWithValue(engine)]);
    addTearDown(box.dispose);
    box.read(scanSessionProvider.notifier).addPhoto(id: 'p', path: '/photo.jpg');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: box,
        child: MaterialApp(home: AdjustScreen(onFinished: () => finished++)),
      ),
    );
    // The picture is decoded outside the test's own clock.
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  setUp(() => engine = _Engine());
  PagePhoto photo() => box.read(scanSessionProvider).pages.last.photo!;

  testWidgets('dragging a corner shows the loupe and is stored; undo takes it back', (WidgetTester tester) async {
    await open(tester);
    final Finder canvas = find.byType(PhotoCropCanvas);
    final Rect area = tester.getRect(find.descendant(of: canvas, matching: find.byType(RawImage)).first);
    final Offset corner = area.topLeft + Offset(area.width * 0.2, area.height * 0.2);
    final TestGesture drag = await tester.startGesture(corner + const Offset(6, 6));
    await drag.moveBy(const Offset(-20, 0));
    await drag.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(find.byType(CropMagnifier), findsOneWidget);
    await drag.up();
    await tester.pump();
    expect(find.byType(CropMagnifier), findsNothing);
    expect(photo().corners![0].x, closeTo(0.2 - 30 / area.width, 0.02));
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(photo().corners, _found);
    await tester.tap(find.byTooltip('Whole photo'));
    await tester.pump();
    expect(photo().corners, CornerEditor.full);
    await tester.tap(find.byTooltip('Automatic borders'));
    await tester.pump();
    expect(photo().corners, _found);
  });

  testWidgets('continue makes the flat page from the settings, once', (WidgetTester tester) async {
    await open(tester);
    box.read(scanSessionProvider.notifier)
      ..rotate(0)
      ..setShape(0, CropShape.square);
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Continue'), findsNothing);
    expect(engine.asked, hasLength(1));
    expect((engine.asked.single.source as FileImageSource).path, '/photo.jpg');
    expect(engine.asked.single.corners, _found);
    expect(engine.asked.single.quarterTurns, 1);
    expect((engine.asked.single.shape as FixedShape).ratio, 1);
    engine.flat.complete(_flat);
    await tester.pump();
    expect((finished, photo().flat), (1, _flat));
  });

  testWidgets('leaving mid-way stops the work and changes nothing', (WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    expect(engine.flattening!.cancelled, isTrue);
    engine.flat.completeError(const ScanException(ScanFailure.cancelled));
    await tester.pump();
    expect((finished, photo().flat, tester.takeException()), (0, null, null));
  });

  testWidgets('a failed crop says so and the page can be tried again', (WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Continue'));
    engine.flat.completeError(const ScanException(ScanFailure.damaged));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(finished, 0);
  });

  testWidgets('an unsure outline makes the hint stand out until it is set', (WidgetTester tester) async {
    engine.sure = false;
    await open(tester);
    Color? hint() => tester.widget<Text>(find.text('Drag the points to adjust the borders.')).style!.color;
    expect(hint(), AppColors.cameraAccent);
    await tester.tap(find.byTooltip('Whole photo'));
    await tester.pump();
    expect(hint(), AppColors.darkTextMuted);
  });

  testWidgets('a damaged photo shows an error with a way to try again', (WidgetTester tester) async {
    engine.opening = ScanFailure.damaged;
    await open(tester);
    expect(find.byType(PhotoCropCanvas), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    expect(engine.asked, isEmpty);
    engine.opening = null;
    await tester.tap(find.textContaining('again').last);
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(find.byType(PhotoCropCanvas), findsOneWidget);
  });
}
