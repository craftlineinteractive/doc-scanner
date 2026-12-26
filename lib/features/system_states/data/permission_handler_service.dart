import 'dart:async';

import 'package:permission_handler/permission_handler.dart' as ph;

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/permission_service.dart';

/// The package calls [PermissionHandlerService] needs; faked in tests.
class PermissionPlatform {
  const PermissionPlatform();

  Future<ph.PermissionStatus> status(ph.Permission p) => p.status;
  Future<ph.PermissionStatus> request(ph.Permission p) => p.request();
  Future<bool> canExplain(ph.Permission p) => p.shouldShowRequestRationale;
  Future<bool> openSettings() => ph.openAppSettings();
}

/// Real [PermissionService] backed by `permission_handler`.
class PermissionHandlerService implements PermissionService {
  PermissionHandlerService({
    this.platform = const PermissionPlatform(),
    required this.logger,
  });

  final PermissionPlatform platform;
  final AppLogger logger;

  final Map<AppPermission, Completer<PermissionResult>> _open =
      <AppPermission, Completer<PermissionResult>>{};

  @override
  bool get asksUser => true;

  /// `null` when the feature needs no permission: photos are picked with the
  /// Android photo picker.
  ph.Permission? _native(AppPermission permission) => switch (permission) {
    AppPermission.camera => ph.Permission.camera,
    AppPermission.photos => null,
  };

  @override
  Future<PermissionResult> status(AppPermission permission) async {
    final ph.Permission? native = _native(permission);
    if (native == null) {
      return const PermissionKnown(PermissionStatus.notRequired);
    }
    try {
      final ph.PermissionStatus raw = await platform.status(native);
      // Android says "denied" both before the first request and after a
      // refusal; only after a refusal does it want an explanation shown.
      if (raw == ph.PermissionStatus.denied &&
          !await platform.canExplain(native)) {
        return const PermissionKnown(PermissionStatus.notAsked);
      }
      return PermissionKnown(_map(raw));
    } catch (error, stackTrace) {
      return _failed('Permission check failed', error, stackTrace);
    }
  }

  @override
  Future<PermissionResult> request(AppPermission permission) {
    final ph.Permission? native = _native(permission);
    if (native == null) return status(permission);

    final Completer<PermissionResult>? running = _open[permission];
    if (running != null) return running.future;

    final Completer<PermissionResult> completer =
        Completer<PermissionResult>();
    _open[permission] = completer;
    unawaited(
      _ask(native).then((PermissionResult result) {
        _finish(permission, completer, result);
      }),
    );
    return completer.future;
  }

  Future<PermissionResult> _ask(ph.Permission native) async {
    try {
      return PermissionKnown(_map(await platform.request(native)));
    } catch (error, stackTrace) {
      return _failed('Permission request failed', error, stackTrace);
    }
  }

  void _finish(
    AppPermission permission,
    Completer<PermissionResult> completer,
    PermissionResult result,
  ) {
    if (completer.isCompleted) return;
    if (identical(_open[permission], completer)) _open.remove(permission);
    completer.complete(result);
  }

  @override
  Future<void> settlePendingRequest() async {
    for (final MapEntry<AppPermission, Completer<PermissionResult>> entry
        in _open.entries.toList()) {
      final PermissionResult now = await status(entry.key);
      final bool unanswered =
          now is PermissionKnown && now.status == PermissionStatus.notAsked;
      _finish(
        entry.key,
        entry.value,
        unanswered ? const PermissionKnown(PermissionStatus.denied) : now,
      );
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await platform.openSettings();
    } catch (error, stackTrace) {
      _failed('Opening phone settings failed', error, stackTrace);
      return false;
    }
  }

  static PermissionStatus _map(ph.PermissionStatus raw) => switch (raw) {
    ph.PermissionStatus.granted => PermissionStatus.granted,
    ph.PermissionStatus.denied => PermissionStatus.denied,
    ph.PermissionStatus.permanentlyDenied => PermissionStatus.permanentlyDenied,
    ph.PermissionStatus.restricted => PermissionStatus.restricted,
    ph.PermissionStatus.limited ||
    ph.PermissionStatus.provisional => PermissionStatus.limited,
  };

  PermissionFailed _failed(String what, Object error, StackTrace stackTrace) {
    final AppFailure failure = failureFromError(error, stackTrace);
    final FailureMessage message = userMessage(failure);
    logger.w(what, <String, Object?>{'failure': message.code});
    return PermissionFailed(failure);
  }
}
