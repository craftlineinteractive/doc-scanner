import 'dart:async';

import 'package:docscanner/features/system_states/data/permission_handler_service.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

/// Scripted phone for permission tests.
class FakePermissionPlatform extends PermissionPlatform {
  ph.PermissionStatus current = ph.PermissionStatus.denied;
  bool explain = false;
  int requests = 0;
  int statusReads = 0;
  int settingsOpened = 0;
  bool settingsOpen = true;
  Object? statusError;
  Object? requestError;

  /// Runs when the dialog would show; returns the answer.
  Future<ph.PermissionStatus> Function()? onRequest;

  void answer(ph.PermissionStatus status, {bool explainAfter = false}) {
    onRequest = () async {
      explain = explainAfter;
      return current = status;
    };
  }

  @override
  Future<ph.PermissionStatus> status(ph.Permission p) async {
    statusReads++;
    if (statusError != null) throw statusError!;
    return current;
  }

  @override
  Future<ph.PermissionStatus> request(ph.Permission p) async {
    requests++;
    if (requestError != null) throw requestError!;
    return onRequest == null ? current : onRequest!();
  }

  @override
  Future<bool> canExplain(ph.Permission p) async => explain;

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return settingsOpen;
  }
}
