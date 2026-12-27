import 'package:flutter/services.dart';

import 'device_files.dart';

/// [DeviceFiles] through `DeviceFiles.kt`.
class NativeDeviceFiles implements DeviceFiles {
  const NativeDeviceFiles();

  static const MethodChannel _channel = MethodChannel(
    'com.craftlineinteractive.docscanner/files',
  );

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      throw DeviceFilesException(switch (e.code) {
        'no_app' => DeviceFilesProblem.noApp,
        'denied' => DeviceFilesProblem.denied,
        'too_large' => DeviceFilesProblem.tooLarge,
        'full' => DeviceFilesProblem.full,
        'unreadable' => DeviceFilesProblem.unreadable,
        'unsupported' => DeviceFilesProblem.unsupported,
        'busy' => DeviceFilesProblem.busy,
        _ => DeviceFilesProblem.failed,
      });
    } on MissingPluginException {
      throw const DeviceFilesException(DeviceFilesProblem.unsupported);
    }
  }

  Future<List<PickedFile>> _pick(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final List<Object?> found =
        await _call<List<Object?>>(method, arguments) ?? const <Object?>[];
    return <PickedFile>[
      for (final Map<Object?, Object?> f
          in found.whereType<Map<Object?, Object?>>())
        PickedFile(
          uri: f['uri']! as String,
          name: f['name'] as String? ?? '',
          bytes: f['bytes'] as int?,
          mime: f['mime'] as String?,
        ),
    ];
  }

  @override
  Future<List<PickedFile>> pickImages({int max = 100}) =>
      _pick('pickImages', <String, Object?>{'max': max});

  @override
  Future<List<PickedFile>> pickFiles() => _pick('pickFiles');

  @override
  Future<int> copyIn(String uri, String path, {required int maxBytes}) async =>
      await _call<int>('copyIn', <String, Object?>{
        'uri': uri,
        'path': path,
        'maxBytes': maxBytes,
      }) ??
      0;

  @override
  Future<void> toJpeg(String path, String out, {required int longSide}) =>
      _call<void>('toJpeg', <String, Object?>{
        'path': path,
        'out': out,
        'longSide': longSide,
      });

  @override
  Future<void> encodePixels(
    Uint8List bgra,
    int width,
    int height,
    String out,
  ) => _call<void>('encodePixels', <String, Object?>{
    'bgra': bgra,
    'width': width,
    'height': height,
    'out': out,
  });

  @override
  Future<void> drawSheet(
    List<SheetPicture> pictures,
    String out, {
    required int width,
    required int height,
  }) => _call<void>('drawSheet', <String, Object?>{
    'paths': <String>[for (final SheetPicture p in pictures) p.path],
    'places': <int>[
      for (final SheetPicture p in pictures) ...<int>[
        p.left, p.top, p.width, p.height, //
      ],
    ],
    'out': out,
    'width': width,
    'height': height,
  });

  @override
  Future<bool> takePhoto(String path) async =>
      await _call<bool>('takePhoto', <String, Object?>{'path': path}) ?? false;

  @override
  Future<void> joinImages(
    List<String> paths,
    String out, {
    required int width,
    required bool png,
    required int quality,
  }) => _call<int>('joinImages', <String, Object?>{
    'paths': paths,
    'out': out,
    'width': width,
    'png': png,
    'quality': quality,
  });

  @override
  Future<void> share(List<String> paths, {required String mime}) =>
      _call<void>('share', <String, Object?>{'paths': paths, 'mime': mime});

  @override
  Future<void> open(String path, {required String mime}) =>
      _call<void>('open', <String, Object?>{'path': path, 'mime': mime});

  @override
  Future<void> printPdf(String path, {required String title}) =>
      _call<void>('print', <String, Object?>{'path': path, 'title': title});

  @override
  Future<bool> saveToDownloads(
    List<String> paths, {
    required String mime,
  }) async =>
      await _call<bool>('saveToDownloads', <String, Object?>{
        'paths': paths,
        'mime': mime,
      }) ??
      false;

  @override
  Future<void> addToGallery(List<String> paths, {required String mime}) =>
      _call<void>('addToGallery', <String, Object?>{
        'paths': paths,
        'mime': mime,
      });
}
