/// Interface for requesting and inspecting OS runtime permissions.
abstract class PermissionService {
  Future<bool> isCameraGranted();
  Future<bool> isPhotosGranted();
  Future<bool> requestCamera();
  Future<bool> requestPhotos();
}
