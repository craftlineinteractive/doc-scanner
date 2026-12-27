import 'dart:async';
import 'dart:typed_data';

import 'package:docscanner/app/providers/scan_engine_provider.dart';
import 'package:docscanner/app/routes.dart';
import 'package:docscanner/core/scan_engine/domain/crop/flatten_request.dart';
import 'package:docscanner/core/scan_engine/domain/crop/page_proportions.dart';
import 'package:docscanner/core/scan_engine/domain/edges/geometry.dart';
import 'package:docscanner/core/scan_engine/domain/edges/page_edges.dart';
import 'package:docscanner/core/scan_engine/domain/image_header.dart';
import 'package:docscanner/core/scan_engine/domain/scan_engine.dart';
import 'package:docscanner/core/scan_engine/domain/scan_failure.dart';
import 'package:docscanner/core/scan_engine/domain/scan_request.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/widgets/buttons/shutter_button.dart';
import 'package:docscanner/core/widgets/camera/camera_mode_selector.dart';
import 'package:docscanner/core/widgets/camera/camera_top_bar.dart';
import 'package:docscanner/features/camera/application/live_camera_provider.dart';
import 'package:docscanner/features/camera/domain/scan_camera.dart';
import 'package:docscanner/features/camera/presentation/screens/camera_screen.dart';
import 'package:docscanner/features/camera/presentation/widgets/last_page_button.dart';
import 'package:docscanner/features/camera/presentation/widgets/live_preview.dart';
import 'package:docscanner/features/onboarding/application/permissions_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_draft_provider.dart';
import 'package:docscanner/features/scan_review/application/scan_session_provider.dart';
import 'package:docscanner/features/scan_review/domain/scan_draft.dart';
import 'package:docscanner/features/scan_review/domain/scan_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const List<PagePoint> _corners = <PagePoint>[
  (x: 0.2, y: 0.2),
  (x: 0.8, y: 0.2),
  (x: 0.8, y: 0.8),
  (x: 0.2, y: 0.8),
];

class _Camera implements ScanCamera {
  final StreamController<CameraEvent> sent =
      StreamController<CameraEvent>.broadcast(sync: true);
  final List<String> log = <String>[];
  CameraProblem? problem;
  bool failsToWrite = false;
  Completer<void>? shutter;
  int photos = 0;

  @override
  Stream<CameraEvent> get events => sent.stream;

  @override
  Future<CameraLayout> open({bool front = false}) async {
    log.add('open${front ? ' front' : ''}');
    if (problem != null) throw ScanCameraException(problem!);
    return const CameraLayout(
      texture: 1,
      width: 1440,
      height: 1080,
      quarterTurns: 1,
      canSwitch: true,
      hasFlash: true,
      maxZoom: 4,
    );
  }

  @override
  Future<void> close() async => log.add('close');
  @override
  Future<CameraLayout?> layout() async => null;
  @override
  Future<CameraFrame?> frame() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return CameraFrame(Uint8List(48 * 64 * 3), 48, 64);
  }

  @override
  Future<double?> capture(String path, {bool withSound = false}) async {
    log.add('capture${withSound ? ' sound' : ''}');
    await shutter?.future;
    if (failsToWrite) {
      throw const ScanCameraException(
        CameraProblem.failed,
        isFileProblem: true,
      );
    }
    photos++;
    return 0.8;
  }

  @override
  Future<void> setFlash(CameraFlash flash) async =>
      log.add('flash ${flash.name}');
  @override
  Future<void> setZoom(double ratio) async => log.add('zoom $ratio');
  @override
  Future<void> focus(double x, double y, {bool withSound = false}) async =>
      log.add('focus');
  @override
  Future<void> useVolumeKeys(bool on) async => log.add('keys $on');
}

class _Task<T> implements ScanTask<T> {
  _Task(this.result);
  @override
  final Future<T> result;
  @override
  void cancel() {}
}

class _Engine implements ScanEngine {
  bool isSure = true;
  int photosSearched = 0;

  @override
  ScanTask<EdgeFinding> findEdges(EdgeRequest request) {
    if (request.source is! PixelsImageSource) photosSearched++;
    return _Task<EdgeFinding>(
      Future<EdgeFinding>.value(
        EdgeFinding(
          edges: PageEdges(
            corners: _corners,
            confidence: isSure ? 1 : 0,
            isSure: isSure,
            doubt: null,
            others: const [],
          ),
          sourceWidth: 48,
          sourceHeight: 64,
          timings: const <StageTiming>[],
        ),
      ),
    );
  }

  @override
  ScanTask<FlatPage> flatten(FlattenRequest request) => _Task<FlatPage>(
    Future<FlatPage>.value(
      FlatPage(
        jpeg: Uint8List(0),
        width: 70,
        height: 100,
        proportions: const PageProportions(0.7, measured: 0.7),
        degrees: 0.5,
        tiltConfidence: 1,
        timings: const <StageTiming>[],
      ),
    ),
  );
  @override
  Future<ImageHeader> inspect(ImageSource source) =>
      throw const ScanException(ScanFailure.internal);
  @override
  ScanTask<EngineImage> load(LoadRequest request) =>
      throw const ScanException(ScanFailure.internal);
  @override
  Future<void> dispose() async {}
}

/// Remembers what was stored before the page was shown.
class _Drafts implements ScanDraftStore {
  final Set<String> kept = <String>{};
  final List<String> dropped = <String>[];
  @override
  Future<String> newPhotoPath(String id) async => id;
  @override
  Future<String> keep(String id, {String extension = 'jpg'}) async {
    kept.add(id);
    return '$id.jpg';
  }

  @override
  Future<void> dropUnfinished(String id) async => dropped.add(id);
  @override
  void remember(ScanSessionState session) {
    for (final ScanPage p in session.pages) {
      expect(kept, contains(p.id), reason: 'shown before it was stored');
    }
  }

  @override
  Future<void> settled() async {}
  @override
  Future<ScanSessionState?> load() async => null;
  @override
  Future<void> discard() async {}
}

class _Allowed extends PermissionsNotifier {
  @override
  PermissionsState build() =>
      const PermissionsState(camera: PermissionStatus.granted);
}

void main() {
  late _Camera camera;
  late _Engine engine;
  late _Drafts drafts;
  late GoRouter router;

  setUp(() {
    camera = _Camera();
    engine = _Engine();
    drafts = _Drafts();
  });

  Future<ProviderContainer> open(
    WidgetTester tester, {
    bool cropAfter = false,
  }) async {
    router = GoRouter(
      initialLocation: '/camera',
      routes: <RouteBase>[
        GoRoute(path: '/camera', builder: (_, _) => const CameraScreen()),
        for (final String p in <String>[
          AppRoutes.adjust,
          AppRoutes.reviewScan,
          AppRoutes.home,
        ])
          GoRoute(
            path: p,
            builder: (_, _) => Scaffold(body: Text('page $p')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productionScanCameraProvider.overrideWithValue(camera),
          productionScanDraftStoreProvider.overrideWithValue(drafts),
          scanEngineProvider.overrideWithValue(engine),
          outlineClockProvider.overrideWithValue(
            () => tester.binding.clock.now().difference(DateTime(2015)),
          ),
          permissionsProvider.overrideWith(_Allowed.new),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    final ProviderContainer c = ProviderScope.containerOf(
      tester.element(find.byType(CameraScreen)),
    );
    c.read(scanSessionProvider.notifier).setShowCropAfterCapture(cropAfter);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    return c;
  }

  /// Lets time go by in small steps, as frames arrive.
  Future<void> wait(WidgetTester tester, int ms) async {
    for (int i = 0; i < ms ~/ 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('a still page is taken once by itself, then processed', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await open(tester);
    await wait(tester, 1200);
    expect(camera.photos, 0, reason: 'the setting says two seconds');
    expect(find.textContaining('Hold steady'), findsOneWidget);
    await wait(tester, 1500);
    expect(camera.photos, 1);
    await wait(tester, 5000);
    expect(camera.photos, 1);
    final ScanPage page = c.read(scanSessionProvider).pages.single;
    expect(page.photo!.focal, 0.8);
    expect(page.photo!.degrees, 0.5);
    expect(find.byType(LastPageButton), findsOneWidget);
    expect(find.byType(CameraScreen), findsOneWidget, reason: 'stays open');
    await leave(tester);
    expect(camera.log.last, 'close');
  });

  testWidgets('nothing is taken without a sure page or in manual mode', (
    WidgetTester tester,
  ) async {
    engine.isSure = false;
    await open(tester);
    await wait(tester, 4000);
    expect(camera.photos, 0);
    expect(find.text('Point the camera at a page'), findsOneWidget);
    engine.isSure = true;
    await tester.tap(find.text('AUTO'));
    await wait(tester, 4000);
    expect(camera.photos, 0);
    expect(find.text('Page found • Tap to capture'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('quick taps and a volume key make one photo', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await open(tester);
    camera.shutter = Completer<void>();
    await tester.tap(find.byType(ShutterButton));
    await tester.tap(find.byType(ShutterButton));
    camera.sent.add(const CameraVolumeKeyEvent());
    await wait(tester, 200);
    camera.shutter!.complete();
    await wait(tester, 500);
    expect(camera.photos, 1);
    camera.sent.add(const CameraVolumeKeyEvent());
    await wait(tester, 500);
    expect(c.read(scanSessionProvider).pageCount, 2);
    await leave(tester);
  });

  testWidgets('a full phone: a message, no page, nothing left behind', (
    WidgetTester tester,
  ) async {
    camera.failsToWrite = true;
    final ProviderContainer c = await open(tester);
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 500);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(c.read(scanSessionProvider).pages, isEmpty);
    expect(drafts.dropped, hasLength(1));
    camera.failsToWrite = false;
    camera.sent.add(const CameraVolumeKeyEvent());
    await wait(tester, 500);
    expect(c.read(scanSessionProvider).pageCount, 1);
    await leave(tester);
  });

  testWidgets('another screen lets go of the camera, coming back opens it', (
    WidgetTester tester,
  ) async {
    await open(tester, cropAfter: true);
    await tester.tap(find.text('AUTO'));
    await tester.pump();
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 1500);
    expect(find.text('page /scan/adjust'), findsOneWidget);
    expect(camera.log.last, 'close');
    router.pop();
    await wait(tester, 1000);
    expect(camera.log, contains('open'));
    expect(
      camera.log.lastIndexOf('open'),
      greaterThan(camera.log.lastIndexOf('close')),
    );
    await leave(tester);
  });

  testWidgets('automatic: a page that is not clear opens Adjust', (
    WidgetTester tester,
  ) async {
    engine.isSure = false;
    await open(tester, cropAfter: true);
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 1500);
    expect(camera.photos, 1);
    expect(find.text('page /scan/adjust'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('automatic: the shutter works too and the camera stays', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await open(tester, cropAfter: true);
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 800);
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 800);
    expect(c.read(scanSessionProvider).pageCount, 2);
    expect(find.text('page /scan/adjust'), findsNothing);
    await tester.tap(find.byType(LastPageButton));
    await wait(tester, 800);
    expect(find.text('page /scan/review'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('dots stand on the corners in automatic, not by hand', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await wait(tester, 600);
    OutlinePainter outline() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint p) => p.painter)
        .whereType<OutlinePainter>()
        .single;
    expect(outline().hasDots, isTrue);
    expect(outline().isFound, isTrue);
    engine.isSure = false;
    await wait(tester, 1500);
    expect(outline().isFound, isFalse);
    expect(outline().corners, isNotNull, reason: 'the dots wait for a page');
    await tester.tap(find.text('AUTO'));
    await wait(tester, 200);
    expect(outline().corners, isNull);
    await leave(tester);
  });

  for (final Size size in const <Size>[Size(320, 568), Size(412, 915)]) {
    testWidgets('shutter in the middle, picture between the bars at $size', (
      WidgetTester tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      double middle() => tester.getCenter(find.byType(ShutterButton)).dx;
      expect(middle(), size.width / 2);
      await tester.tap(find.byType(ShutterButton));
      await wait(tester, 800);
      expect(find.byType(LastPageButton), findsOneWidget);
      expect(middle(), size.width / 2);
      final Rect picture = tester.getRect(find.byType(LivePreview));
      expect(picture.left, 0);
      expect(picture.right, size.width);
      expect(picture.top, tester.getRect(find.byType(CameraTopBar)).bottom);
      expect(
        picture.bottom,
        tester.getRect(find.byType(CameraModeSelector)).top,
      );
      expect(tester.getCenter(find.text('Document')).dx, size.width / 2);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }

  test('the picture fills the space, never stretched, never cut by much', () {
    for (final Size area in const <Size>[
      Size(320, 380),
      Size(412, 660),
      Size(1000, 500),
    ]) {
      final Size s = previewSize(area, 0.75);
      expect(s.width / s.height, closeTo(0.75, 1e-9));
      expect(
        s.width >= area.width - 1e-9 && s.height >= area.height - 1e-9 ||
            s.width <= area.height * 0.75 * 1.35 + 1e-9,
        isTrue,
      );
    }
    expect(previewSize(const Size(412, 660), 0.75), const Size(495, 660));
  });

  testWidgets('camera taken by another app: says so, and comes back', (
    WidgetTester tester,
  ) async {
    await open(tester);
    camera.sent.add(
      const CameraStateEvent(isOpen: false, problem: CameraProblem.inUse),
    );
    await tester.pump();
    expect(find.text('Camera is in use'), findsOneWidget);
    camera.sent.add(const CameraStateEvent(isOpen: true));
    await tester.pump();
    expect(find.text('Camera is in use'), findsNothing);
    await leave(tester);
  });

  testWidgets('no camera: a clear message with the way to import', (
    WidgetTester tester,
  ) async {
    camera.problem = CameraProblem.noCamera;
    await open(tester);
    expect(find.text('No camera found'), findsOneWidget);
    expect(find.text('Import'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('leaving with pages goes to Review, not away', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(ShutterButton));
    await wait(tester, 500);
    await tester.binding.handlePopRoute();
    await wait(tester, 800);
    expect(find.text('page /scan/review'), findsOneWidget);
    await leave(tester);
  });
}
