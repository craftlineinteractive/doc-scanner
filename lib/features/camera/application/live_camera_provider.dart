import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/scan_engine_provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/edges/page_edge_finder.dart';
import '../../../core/scan_engine/domain/edges/page_edges.dart';
import '../../../core/scan_engine/domain/image_header.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_failure.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../../../core/utils/id_generator.dart';
import '../../home/application/home_providers.dart';
import '../../scan_review/application/scan_draft_provider.dart';
import '../../scan_review/application/scan_session_provider.dart';
import '../../scan_review/domain/scan_draft.dart';
import '../../scan_review/domain/scan_filter.dart';
import '../../settings/domain/settings_codec.dart';
import '../domain/outline_tracker.dart';
import '../domain/scan_camera.dart';
import 'camera_mode.dart';
import 'camera_mode_provider.dart';
import 'camera_settings.dart';
import 'camera_settings_provider.dart';
import 'flash_mode.dart';
import 'flash_provider.dart';
import '../../../core/platform/device_files.dart';
import '../../system_states/application/device_files_provider.dart';

/// Real [ScanCamera], overridden only in `productionOverrides`.
final Provider<ScanCamera?> productionScanCameraProvider =
    Provider<ScanCamera?>((Ref ref) => null);

/// The phone's camera, or `null` for the sample picture.
final Provider<ScanCamera?> scanCameraProvider = Provider<ScanCamera?>(
  (Ref ref) => ref.watch(libraryUseDemoModeProvider)
      ? null
      : ref.watch(productionScanCameraProvider),
);

/// Time for the steadiness of a page; tests set their own.
final Provider<Duration Function()> outlineClockProvider =
    Provider<Duration Function()>((Ref ref) {
      final Stopwatch watch = Stopwatch()..start();
      return () => watch.elapsed;
    });

class LiveCameraState {
  const LiveCameraState({
    this.layout,
    this.problem,
    this.outline = TrackedOutline.nothing,
    this.isCapturing = false,
    this.zoom = 1,
    this.focusPoint,
    this.level = const CameraLevelEvent(0, 0),
  });

  /// `null` until the camera is open.
  final CameraLayout? layout;
  final CameraProblem? problem;
  final TrackedOutline outline;
  final bool isCapturing;

  final double zoom;

  /// Where the user tapped to focus, for a moment.
  final PagePoint? focusPoint;
  final CameraLevelEvent level;

  LiveCameraState copyWith({
    CameraLayout? layout,
    CameraProblem? Function()? problem,
    TrackedOutline? outline,
    bool? isCapturing,
    double? zoom,
    PagePoint? Function()? focusPoint,
    CameraLevelEvent? level,
  }) => LiveCameraState(
    layout: layout ?? this.layout,
    problem: problem == null ? this.problem : problem(),
    outline: outline ?? this.outline,
    isCapturing: isCapturing ?? this.isCapturing,
    zoom: zoom ?? this.zoom,
    focusPoint: focusPoint == null ? this.focusPoint : focusPoint(),
    level: level ?? this.level,
  );
}

/// Modes in which the edges of a page are looked for.
bool modeHasOutline(CameraMode mode) => switch (mode) {
  CameraMode.document ||
  CameraMode.ocrText ||
  CameraMode.idCard ||
  CameraMode.book => true,
  _ => false,
};

/// The open camera: its picture, the outline of the page and taking photos.
class LiveCameraNotifier extends Notifier<LiveCameraState> {
  final OutlineTracker _tracker = OutlineTracker();
  StreamSubscription<CameraEvent>? _events;
  final StreamController<void> _keys = StreamController<void>.broadcast();
  Timer? _focusTimer;

  /// Rises with every start and stop; older work then ends by itself.
  int _run = 0;
  bool _front = false;

  /// Part of the picture's width and height that is on screen.
  (double, double) _visible = (1, 1);
  late ScanEngine _engine;
  late Duration Function() _elapsed;

  @override
  LiveCameraState build() {
    final ScanCamera? camera = ref.watch(scanCameraProvider);
    // Watched, so that the worker lives as long as the camera screen.
    _elapsed = ref.watch(outlineClockProvider);
    if (camera != null) _engine = ref.watch(outlineEngineProvider);
    ref.onDispose(() {
      _run++;
      _focusTimer?.cancel();
      unawaited(_events?.cancel());
      _events = null;
      camera?.close().ignore();
    });
    ref.listen<FlashMode>(flashModeProvider, (_, FlashMode mode) {
      unawaited(_quietly(() => _camera!.setFlash(_flashOf(mode))));
    });
    ref.listen<CameraMode>(cameraModeProvider, (_, _) => _forget());
    return const LiveCameraState();
  }

  ScanCamera? get _camera => ref.read(scanCameraProvider);

  /// Presses of a volume key while they take photos.
  Stream<void> get volumeKeys => _keys.stream;

  CameraFlash _flashOf(FlashMode mode) => switch (mode) {
    FlashMode.off => CameraFlash.off,
    FlashMode.on => CameraFlash.on,
    FlashMode.auto => CameraFlash.auto,
  };

  /// The picture fills the screen between the bars, so its rim may be hidden.
  void setVisible(double width, double height) => _visible = (width, height);

  /// A page that goes on beyond the screen is not found yet.
  bool _isOnScreen(List<PagePoint> corners) {
    final double x = (1 - _visible.$1) / 2 - 0.02;
    final double y = (1 - _visible.$2) / 2 - 0.02;
    return corners.every(
      (PagePoint p) => p.x > x && p.x < 1 - x && p.y > y && p.y < 1 - y,
    );
  }

  /// The part of a photo that was on screen, for photos that are not cropped.
  Future<List<PagePoint>> _shownPart(String path) async {
    var (double w, double h) = _visible;
    if (w > 0.995 && h > 0.995) return wholePhoto;
    try {
      final ImageHeader photo = await _engine.inspect(ImageSource.file(path));
      final double aspect = state.layout?.aspect ?? 1;
      // Taken sideways: the photo is turned, the screen was not.
      if (photo.isUprightLandscape != aspect > 1) (w, h) = (h, w);
    } on ScanException {
      return wholePhoto;
    }
    final double x = (1 - w) / 2, y = (1 - h) / 2;
    return <PagePoint>[
      (x: x, y: y),
      (x: 1 - x, y: y),
      (x: 1 - x, y: 1 - y),
      (x: x, y: 1 - y),
    ];
  }

  void _forget() {
    _tracker.reset();
    state = state.copyWith(outline: TrackedOutline.nothing);
  }

  Future<void> _quietly(Future<void> Function() work) async {
    if (_camera == null) return;
    try {
      await work();
    } on ScanCameraException {
      // The camera closed meanwhile.
    }
  }

  Future<void> start() async {
    final ScanCamera? camera = _camera;
    if (camera == null) return;
    final int run = ++_run;
    _tracker.reset();
    _events ??= camera.events.listen(_onEvent);
    try {
      final CameraLayout layout = await camera.open(front: _front);
      if (run != _run || !ref.mounted) return;
      state = LiveCameraState(layout: layout);
      await _quietly(
        () => camera.setFlash(_flashOf(ref.read(flashModeProvider))),
      );
      if (run != _run || !ref.mounted) return;
      unawaited(_follow(run, camera));
    } on ScanCameraException catch (e) {
      if (run != _run || !ref.mounted) return;
      state = LiveCameraState(problem: e.problem);
    }
  }

  /// Lets go of the camera, for example when another screen covers it.
  Future<void> stop() async {
    _run++;
    state = const LiveCameraState();
    await _quietly(() => _camera!.close());
  }

  /// Again after the phone was turned.
  Future<void> relayout() async {
    final int run = _run;
    if (state.layout == null) return;
    await _quietly(() async {
      final CameraLayout? layout = await _camera!.layout();
      if (layout == null || run != _run || !ref.mounted) return;
      _tracker.reset();
      state = state.copyWith(layout: layout, outline: TrackedOutline.nothing);
    });
  }

  void _onEvent(CameraEvent event) {
    if (!ref.mounted) return;
    switch (event) {
      case CameraVolumeKeyEvent():
        _keys.add(null);
      case CameraLevelEvent():
        if (ref.read(cameraSettingsProvider).spiritLevel) {
          state = state.copyWith(level: event);
        }
      case CameraStateEvent(:final bool isOpen, :final CameraProblem? problem):
        if (isOpen) {
          if (state.problem != null) {
            state = state.copyWith(problem: () => null);
          }
        } else if (problem != null) {
          _tracker.reset();
          state = state.copyWith(
            problem: () => problem,
            outline: TrackedOutline.nothing,
          );
        }
    }
  }

  /// Looks for the page in one frame after the other. The next frame is only
  /// asked for when the last one is done, so nothing queues up.
  Future<void> _follow(int run, ScanCamera camera) async {
    bool goesOn() => run == _run && ref.mounted;
    while (goesOn()) {
      if (state.isCapturing || !modeHasOutline(ref.read(cameraModeProvider))) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        continue;
      }
      final CameraMode mode = ref.read(cameraModeProvider);
      List<PagePoint>? corners, guess;
      try {
        final CameraFrame? frame = await camera.frame();
        if (!goesOn()) return;
        final CameraLayout? layout = state.layout;
        if (frame == null || layout == null) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          continue;
        }
        final EdgeFinding found = await _engine
            .findEdges(
              EdgeRequest(
                source: ImageSource.pixels(
                  frame.rgb,
                  frame.width,
                  frame.height,
                ),
                effort: EdgeEffort.quick,
                refine: false,
                priority: ScanPriority.visible,
                timeout: const Duration(seconds: 3),
              ),
            )
            .result;
        if (!goesOn()) return;
        if (found.edges.isSure ||
            found.edges.confidence >= PageEdges.showFrom) {
          final List<PagePoint> seen = <PagePoint>[
            for (final PagePoint p in found.edges.corners)
              frameToPreview(
                p,
                frameAspect: frame.width / frame.height,
                previewAspect: layout.aspect,
                sensorAspect: layout.sensorAspect,
                isMirrored: layout.isFront,
              ),
          ];
          if (_isOnScreen(seen)) {
            found.edges.isSure ? corners = seen : guess = seen;
          }
        }
      } on ScanCameraException {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      } on ScanException {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (!goesOn()) return;
      // A photo was started, or another mode chosen, while this was running.
      if (state.isCapturing || mode != ref.read(cameraModeProvider)) continue;
      final CameraSettings settings = ref.read(cameraSettingsProvider);
      state = state.copyWith(
        outline: _tracker.add(
          corners,
          _elapsed(),
          settings.takesPhotos
              ? Duration(seconds: settings.autoCaptureSeconds)
              : null,
          guess: guess,
        ),
      );
    }
  }

  /// The page has to lie still again before a photo is taken by itself.
  void postpone() => _forget();

  void setZoom(double zoom) {
    final CameraLayout? layout = state.layout;
    if (layout == null) return;
    final double next = zoom.clamp(layout.minZoom, layout.maxZoom);
    if (next == state.zoom) return;
    state = state.copyWith(zoom: next);
    unawaited(_quietly(() => _camera!.setZoom(next)));
  }

  void focusAt(PagePoint p) {
    if (state.layout == null) return;
    state = state.copyWith(focusPoint: () => p);
    _focusTimer?.cancel();
    _focusTimer = Timer(const Duration(milliseconds: 900), () {
      if (ref.mounted) state = state.copyWith(focusPoint: () => null);
    });
    unawaited(
      _quietly(
        () => _camera!.focus(
          p.x,
          p.y,
          withSound: ref.read(cameraSettingsProvider).focusSound,
        ),
      ),
    );
  }

  Future<void> switchLens() async {
    if (state.isCapturing || state.layout?.canSwitch != true) return;
    _front = !_front;
    await start();
  }

  void useVolumeKeys(bool on) =>
      unawaited(_quietly(() => _camera!.useVolumeKeys(on)));

  /// Takes a photo that is not a page. The caller removes it again with
  /// [dropLoosePhoto].
  Future<String?> takeLoosePhoto() async {
    final ScanCamera? camera = _camera;
    final ScanDraftStore? drafts = ref.read(scanDraftStoreProvider);
    if (camera == null || drafts == null || state.isCapturing) return null;
    if (state.layout == null || state.problem != null) return null;
    final String id = IdGenerator().nextId();
    state = state.copyWith(isCapturing: true);
    try {
      final String path = await drafts.newPhotoPath(id);
      await camera.capture(
        path,
        withSound: ref.read(cameraSettingsProvider).captureSound,
      );
      return path;
    } on ScanCameraException catch (e) {
      await drafts.dropUnfinished(id);
      throw AppException(
        e.isFileProblem
            ? const AppFailure.storageFull()
            : const AppFailure.unknown(),
      );
    } finally {
      if (ref.mounted) state = state.copyWith(isCapturing: false);
    }
  }

  Future<void> dropLoosePhoto(String path) async => ref
      .read(scanDraftStoreProvider)
      ?.dropUnfinished(RegExp('[0-9a-f]{32}').allMatches(path).last[0]!);

  /// Adds a page taken with the phone's camera app; `false` when the user went
  /// back without a photo.
  Future<bool> takeWithPhoneCamera() async {
    final DeviceFiles? device = ref.read(deviceFilesProvider);
    final ScanDraftStore? drafts = ref.read(scanDraftStoreProvider);
    if (device == null || drafts == null) return false;
    final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
    final CameraSettings settings = ref.read(cameraSettingsProvider);
    final String id = IdGenerator().nextId();
    await session.restoreDraft();
    try {
      final String path = await drafts.newPhotoPath(id);
      if (!await device.takePhoto(path)) return false;
      session.addPhoto(
        id: id,
        path: await drafts.keep(id),
        filter: captureFilter(CameraMode.document, settings),
        corners: settings.autoCrop ? null : wholePhoto,
      );
      return true;
    } finally {
      await drafts.dropUnfinished(id);
    }
  }

  /// Takes one photo and stores it. It is added to the scan only when it is
  /// safely on disk. Returns `null` when one is being taken already.
  ///
  /// Throws an [AppException] when no photo could be taken or stored.
  Future<String?> takePhoto() async {
    final ScanCamera? camera = _camera;
    final ScanDraftStore? drafts = ref.read(scanDraftStoreProvider);
    if (camera == null || drafts == null || state.isCapturing) return null;
    if (state.layout == null || state.problem != null) return null;
    final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
    final CameraSettings settings = ref.read(cameraSettingsProvider);
    final CameraMode mode = ref.read(cameraModeProvider);
    final String id = IdGenerator().nextId();
    state = state.copyWith(isCapturing: true);
    try {
      // Pages of an earlier run stay in front of the new one.
      await session.restoreDraft();
      final String path = await drafts.newPhotoPath(id);
      final double? focal = await camera.capture(
        path,
        withSound: settings.captureSound,
      );
      final String kept = await drafts.keep(id);
      session.addPhoto(
        id: id,
        path: kept,
        focal: focal,
        filter: captureFilter(mode, settings),
        corners: settings.autoCrop && mode != CameraMode.photo
            ? null
            : await _shownPart(kept),
      );
      return id;
    } on ScanCameraException catch (e) {
      await drafts.dropUnfinished(id);
      throw AppException(
        e.isFileProblem
            ? const AppFailure.storageFull()
            : const AppFailure.unknown(),
      );
    } on AppException {
      await drafts.dropUnfinished(id);
      rethrow;
    } finally {
      _tracker.markTaken();
      if (ref.mounted) {
        state = state.copyWith(
          isCapturing: false,
          outline: TrackedOutline.nothing,
        );
      }
    }
  }
}

/// Corners of the photo itself, for photos that are not cropped.
const List<PagePoint> wholePhoto = <PagePoint>[
  (x: 0, y: 0),
  (x: 1, y: 0),
  (x: 1, y: 1),
  (x: 0, y: 1),
];

/// Filter a new page starts with: the saved one, or none in photo mode.
ScanFilter captureFilter(CameraMode mode, CameraSettings settings) {
  if (mode == CameraMode.photo) return ScanFilter.original;
  final String? key = SettingsCodec.colorFilterLabelToKey[settings.colorFilter];
  return ScanFilter.values.firstWhere(
    (ScanFilter f) => f.key == key,
    orElse: () => ScanFilter.original,
  );
}

final NotifierProvider<LiveCameraNotifier, LiveCameraState> liveCameraProvider =
    NotifierProvider.autoDispose<LiveCameraNotifier, LiveCameraState>(
      LiveCameraNotifier.new,
    );
