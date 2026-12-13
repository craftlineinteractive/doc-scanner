import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mock permission states for first-run onboarding UI.
enum PermissionStatus { notAsked, granted, denied, permanentlyDenied }

/// Immutable state holding simulated runtime permission statuses.
class PermissionsState {
  const PermissionsState({
    this.camera = PermissionStatus.notAsked,
    this.photosFiles = PermissionStatus.notAsked,
  });

  final PermissionStatus camera;
  final PermissionStatus photosFiles;

  bool get isCameraDenied =>
      camera == PermissionStatus.denied ||
      camera == PermissionStatus.permanentlyDenied;
  bool get isCameraGranted => camera == PermissionStatus.granted;
  bool get isCameraPermanentlyDenied =>
      camera == PermissionStatus.permanentlyDenied;
  bool get isPhotosGranted => photosFiles == PermissionStatus.granted;
  bool get isPhotosDenied =>
      photosFiles == PermissionStatus.denied ||
      photosFiles == PermissionStatus.permanentlyDenied;
  bool get isPhotosPermanentlyDenied =>
      photosFiles == PermissionStatus.permanentlyDenied;

  PermissionsState copyWith({
    PermissionStatus? camera,
    PermissionStatus? photosFiles,
  }) {
    return PermissionsState(
      camera: camera ?? this.camera,
      photosFiles: photosFiles ?? this.photosFiles,
    );
  }
}

/// Simulates permission grant/denied transitions without real OS permission calls.
class PermissionsNotifier extends Notifier<PermissionsState> {
  @override
  PermissionsState build() => const PermissionsState();

  /// Simulates granting camera and files/photos access.
  void requestAll() {
    state = const PermissionsState(
      camera: PermissionStatus.granted,
      photosFiles: PermissionStatus.granted,
    );
  }

  /// Helper reachable via the UI Gallery to preview the denied camera state.
  void denied() {
    state = const PermissionsState(
      camera: PermissionStatus.denied,
      photosFiles: PermissionStatus.notAsked,
    );
  }

  void grantCamera() {
    state = state.copyWith(camera: PermissionStatus.granted);
  }

  void grantPhotos() {
    state = state.copyWith(photosFiles: PermissionStatus.granted);
  }

  void denyCamera({bool permanent = false}) {
    state = state.copyWith(
      camera: permanent
          ? PermissionStatus.permanentlyDenied
          : PermissionStatus.denied,
    );
  }

  void denyPhotos({bool permanent = false}) {
    state = state.copyWith(
      photosFiles: permanent
          ? PermissionStatus.permanentlyDenied
          : PermissionStatus.denied,
    );
  }

  void reset() {
    state = const PermissionsState();
  }
}

/// Provider exposing simulated camera and storage permission states.
final NotifierProvider<PermissionsNotifier, PermissionsState>
permissionsProvider = NotifierProvider<PermissionsNotifier, PermissionsState>(
  PermissionsNotifier.new,
);
