import 'package:flutter/services.dart';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import 'free_space_source.dart';

/// Platform channel querying available device bytes via Android `StatFs`.
///
/// Maps `MissingPluginException`, `PlatformException`, and unexpected channel
/// failures to `null` so unknown free space never crashes or blocks writes.
class MethodChannelFreeSpaceSource implements FreeSpaceSource {
  const MethodChannelFreeSpaceSource({this._channel});

  static const MethodChannel _defaultChannel = MethodChannel(
    'com.craftlineinteractive.docscanner/storage',
  );

  final MethodChannel? _channel;

  @override
  Future<int?> freeBytes() async {
    final MethodChannel ch = _channel ?? _defaultChannel;
    try {
      final Object? raw = await ch.invokeMethod<Object?>('getFreeBytes');
      if (raw is int && raw >= 0) return raw;
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Device free space query failed', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      return null;
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Device free space query error', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      return null;
    }
  }
}
