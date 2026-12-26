import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../system_states/application/permission_service_provider.dart';
import '../../system_states/domain/permission_service.dart';
import 'permissions_state.dart';

export '../../system_states/domain/permission_service.dart'
    show PermissionStatus;
export 'permissions_state.dart';

/// How long after resuming an unanswered request is considered dropped.
const Duration kDroppedRequestDelay = Duration(seconds: 1);

/// Tracks permission answers and asks for access when a feature needs it.
///
/// In demo mode, plain tests and UI Gallery previews ([isLive] is false) the
/// answers are simulated and the phone is never asked.
class PermissionsNotifier extends Notifier<PermissionsState> {
  bool _previewing = false;
  bool _requesting = false;
  bool _askOnReturn = false;

  PermissionService get _service => ref.read(permissionServiceProvider);

  /// Whether answers come from the phone.
  bool get isLive => !_previewing && _service.asksUser;

  @override
  PermissionsState build() {
    ref.watch(permissionServiceProvider);
    return const PermissionsState();
  }

  /// Reads the current answers without asking the user anything.
  Future<void> refresh() async {
    if (!isLive || _requesting) return;
    final PermissionResult camera = await _service.status(AppPermission.camera);
    final PermissionResult photos = await _service.status(AppPermission.photos);
    if (!ref.mounted || !isLive || _requesting) return;
    state = PermissionsState(
      camera: _merge(state.camera, camera),
      photosFiles: _merge(state.photosFiles, photos),
    );
  }

  /// A permission that was answered before and can now be asked again was lost
  /// or refused, so the explanation must be shown rather than a blank start.
  PermissionStatus _merge(PermissionStatus old, PermissionResult result) {
    if (result is! PermissionKnown) return old;
    return result.status == PermissionStatus.notAsked &&
            old != PermissionStatus.notAsked
        ? PermissionStatus.denied
        : result.status;
  }

  /// Asks for the camera. Returns a failure only if the phone could not ask.
  Future<AppFailure?> requestCamera() async {
    if (!isLive) {
      state = state.copyWith(camera: PermissionStatus.granted);
      return null;
    }
    _requesting = true;
    final PermissionResult result;
    try {
      result = await _service.request(AppPermission.camera);
    } finally {
      _requesting = false;
    }
    if (!ref.mounted) return null;
    switch (result) {
      case PermissionKnown(:final PermissionStatus status):
        state = state.copyWith(camera: status);
        return null;
      case PermissionFailed(:final AppFailure failure):
        state = state.copyWith(camera: PermissionStatus.denied);
        return failure;
    }
  }

  /// Called when the camera opens: asks if the user has not refused yet.
  Future<AppFailure?> ensureCamera() async {
    if (!isLive) return null;
    await refresh();
    if (!ref.mounted) return null;
    final PermissionStatus now = state.camera;
    // A "permanent" refusal may be an expired "Only this time"; see the spec.
    final bool ask =
        now == PermissionStatus.notAsked ||
        now == PermissionStatus.permanentlyDenied;
    return ask ? requestCamera() : null;
  }

  /// Opens the phone settings. Returns false if they could not be opened.
  Future<bool> openSettings() async {
    _askOnReturn = true;
    final bool opened = await _service.openSettings();
    if (!opened) _askOnReturn = false;
    return opened;
  }

  /// Reads everything again after the app returns to the front.
  Future<void> onAppResumed() async {
    if (!isLive) return;
    if (_requesting) {
      await Future<void>.delayed(kDroppedRequestDelay);
      if (ref.mounted && _requesting) await _service.settlePendingRequest();
      return;
    }
    final bool returned = _askOnReturn;
    _askOnReturn = false;
    await refresh();
    if (returned &&
        ref.mounted &&
        state.camera == PermissionStatus.permanentlyDenied) {
      await requestCamera();
    }
  }

  // Simulated answers for demo mode, the UI Gallery and tests.

  void _preview(PermissionsState next) {
    _previewing = true;
    state = next;
  }

  /// Simulates granting camera and files/photos access.
  void requestAll() => _preview(
    const PermissionsState(
      camera: PermissionStatus.granted,
      photosFiles: PermissionStatus.granted,
    ),
  );

  void denied() =>
      _preview(const PermissionsState(camera: PermissionStatus.denied));

  void grantCamera() =>
      _preview(state.copyWith(camera: PermissionStatus.granted));

  void grantPhotos() =>
      _preview(state.copyWith(photosFiles: PermissionStatus.granted));

  void denyCamera({bool permanent = false}) => _preview(
    state.copyWith(
      camera: permanent
          ? PermissionStatus.permanentlyDenied
          : PermissionStatus.denied,
    ),
  );

  void denyPhotos({bool permanent = false}) => _preview(
    state.copyWith(
      photosFiles: permanent
          ? PermissionStatus.permanentlyDenied
          : PermissionStatus.denied,
    ),
  );

  void reset() => _preview(const PermissionsState());
}

/// Camera and photos permission answers for the whole app.
final NotifierProvider<PermissionsNotifier, PermissionsState>
permissionsProvider = NotifierProvider<PermissionsNotifier, PermissionsState>(
  PermissionsNotifier.new,
);
