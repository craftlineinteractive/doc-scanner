import 'package:flutter/services.dart';

import '../domain/scan_camera.dart';

/// [ScanCamera] on `ScanCamera.kt`.
class NativeScanCamera implements ScanCamera {
  static const MethodChannel _calls = MethodChannel(
    'com.craftlineinteractive.docscanner/camera',
  );
  static const EventChannel _events = EventChannel(
    'com.craftlineinteractive.docscanner/camera_events',
  );

  bool _canSwitch = false;

  @override
  late final Stream<CameraEvent> events = _events
      .receiveBroadcastStream()
      .map<CameraEvent?>((Object? raw) {
        final Map<Object?, Object?> m = raw! as Map<Object?, Object?>;
        return switch (m['type']) {
          'volume' => const CameraVolumeKeyEvent(),
          'level' => CameraLevelEvent(m['x']! as double, m['y']! as double),
          'state' => CameraStateEvent(
            isOpen: m['open'] == true,
            problem: switch (m['problem']) {
              null => null,
              'inUse' => CameraProblem.inUse,
              'blocked' => CameraProblem.blocked,
              _ => CameraProblem.failed,
            },
          ),
          _ => null,
        };
      })
      .where((CameraEvent? e) => e != null)
      .cast<CameraEvent>();

  Future<T?> _ask<T>(String method, [Map<String, Object?>? values]) async {
    try {
      return await _calls.invokeMethod<T>(method, values);
    } on MissingPluginException {
      throw const ScanCameraException(CameraProblem.noCamera);
    } on PlatformException catch (e) {
      throw ScanCameraException(
        e.code == 'NO_CAMERA' ? CameraProblem.noCamera : CameraProblem.failed,
        isFileProblem: e.code == 'FILE',
      );
    }
  }

  CameraLayout? _layout(Map<Object?, Object?>? m) => m == null
      ? null
      : CameraLayout(
          texture: m['texture']! as int,
          width: m['width']! as int,
          height: m['height']! as int,
          quarterTurns: (m['turn']! as int) ~/ 90,
          isMirrored: m['mirror'] == true,
          isFront: m['front'] == true,
          canSwitch: _canSwitch,
          hasFlash: m['hasFlash'] == true,
          minZoom: m['minZoom']! as double,
          maxZoom: m['maxZoom']! as double,
          sensorAspect: m['sensorAspect']! as double,
        );

  @override
  Future<CameraLayout> open({bool front = false}) async {
    final Map<Object?, Object?>? m = await _ask<Map<Object?, Object?>>(
      'open',
      <String, Object?>{'front': front},
    );
    _canSwitch = m?['canSwitch'] == true;
    return _layout(m) ??
        (throw const ScanCameraException(CameraProblem.failed));
  }

  @override
  Future<void> close() => _ask<void>('close');

  @override
  Future<CameraLayout?> layout() async =>
      _layout(await _ask<Map<Object?, Object?>>('layout'));

  @override
  Future<CameraFrame?> frame() async {
    final Map<Object?, Object?>? m = await _ask<Map<Object?, Object?>>('frame');
    return m == null
        ? null
        : CameraFrame(
            m['rgb']! as Uint8List,
            m['width']! as int,
            m['height']! as int,
          );
  }

  @override
  Future<double?> capture(String path, {bool withSound = false}) async {
    final Map<Object?, Object?>? m = await _ask<Map<Object?, Object?>>(
      'capture',
      <String, Object?>{'path': path, 'sound': withSound},
    );
    return m?['focal'] as double?;
  }

  @override
  Future<void> setFlash(CameraFlash flash) =>
      _ask<void>('flash', <String, Object?>{'mode': flash.name});

  @override
  Future<void> setZoom(double ratio) =>
      _ask<void>('zoom', <String, Object?>{'ratio': ratio});

  @override
  Future<void> focus(double x, double y, {bool withSound = false}) =>
      _ask<void>('focus', <String, Object?>{
        'x': x,
        'y': y,
        'sound': withSound,
      });

  @override
  Future<void> useVolumeKeys(bool on) =>
      _ask<void>('volumeKeys', <String, Object?>{'on': on});
}
