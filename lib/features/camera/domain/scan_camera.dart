import 'dart:typed_data';

/// Why there is no picture.
enum CameraProblem {
  /// This device has no camera.
  noCamera,

  /// Another app uses it. The phone gives it back by itself.
  inUse,

  /// Switched off by the phone's owner or by a rule of the phone.
  blocked,

  /// Anything else.
  failed,
}

/// The camera could not be opened, or a photo could not be taken.
class ScanCameraException implements Exception {
  const ScanCameraException(this.problem, {this.isFileProblem = false});
  final CameraProblem problem;

  /// The photo could not be written, for example because the phone is full.
  final bool isFileProblem;
}

/// How the picture has to be shown for the way the phone is held.
class CameraLayout {
  const CameraLayout({
    required this.texture,
    required this.width,
    required this.height,
    required this.quarterTurns,
    this.isMirrored = false,
    this.isFront = false,
    this.canSwitch = false,
    this.hasFlash = false,
    this.minZoom = 1,
    this.maxZoom = 1,
    this.sensorAspect = 4 / 3,
  });

  final int texture;

  /// Size of the picture before it is turned.
  final int width;
  final int height;

  /// Clockwise turns that make the picture upright.
  final int quarterTurns;

  /// The picture still has to be mirrored, as a front camera shows a person.
  final bool isMirrored;
  final bool isFront;

  /// There is a second camera to change to.
  final bool canSwitch;
  final bool hasFlash;
  final double minZoom;
  final double maxZoom;

  /// Long side over short side of the whole sensor.
  final double sensorAspect;

  /// Width over height once upright.
  double get aspect => quarterTurns.isOdd ? height / width : width / height;
}

/// A small upright picture for finding the page: red, green, blue.
class CameraFrame {
  const CameraFrame(this.rgb, this.width, this.height);
  final Uint8List rgb;
  final int width;
  final int height;
}

sealed class CameraEvent {
  const CameraEvent();
}

/// The camera started, stopped or was taken away.
class CameraStateEvent extends CameraEvent {
  const CameraStateEvent({required this.isOpen, this.problem});
  final bool isOpen;
  final CameraProblem? problem;
}

/// A volume key was pressed while they take photos.
class CameraVolumeKeyEvent extends CameraEvent {
  const CameraVolumeKeyEvent();
}

/// Lean of the phone, each from -1 to 1; both 0 when it lies flat.
class CameraLevelEvent extends CameraEvent {
  const CameraLevelEvent(this.x, this.y);
  final double x;
  final double y;
}

enum CameraFlash { off, on, auto }

/// The phone's camera. One at a time; opening again replaces the old one.
abstract interface class ScanCamera {
  Stream<CameraEvent> get events;

  /// Throws a [ScanCameraException].
  Future<CameraLayout> open({bool front = false});
  Future<void> close();

  /// Again after the phone was turned; `null` while closed.
  Future<CameraLayout?> layout();

  /// The next picture, or `null` when the camera was closed meanwhile.
  Future<CameraFrame?> frame();

  /// Writes a full-size photo to [path]. Returns the distance from lens to
  /// sensor in long sides of the photo, when known.
  Future<double?> capture(String path, {bool withSound = false});

  Future<void> setFlash(CameraFlash flash);
  Future<void> setZoom(double ratio);

  /// [x] and [y] are fractions of the upright picture as it is shown.
  Future<void> focus(double x, double y, {bool withSound = false});

  /// Volume keys report [CameraVolumeKeyEvent] instead of changing the volume.
  Future<void> useVolumeKeys(bool on);
}
