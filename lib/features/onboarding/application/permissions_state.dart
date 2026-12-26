import '../../system_states/domain/permission_service.dart';

/// Last known permission answers. Held in memory only and read again whenever
/// the app resumes, because the user can change them outside the app.
class PermissionsState {
  const PermissionsState({
    this.camera = PermissionStatus.notAsked,
    this.photosFiles = PermissionStatus.notAsked,
  });

  final PermissionStatus camera;
  final PermissionStatus photosFiles;

  bool get isCameraDenied => camera.isDenied;
  bool get isCameraGranted => camera.isUsable;
  bool get isCameraPermanentlyDenied => camera.needsSettings;
  bool get isPhotosGranted => photosFiles == PermissionStatus.granted;
  bool get isPhotosDenied => photosFiles.isDenied;
  bool get isPhotosPermanentlyDenied => photosFiles.needsSettings;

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
