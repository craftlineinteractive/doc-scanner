import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'dev/frame_timing_logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if ((kDebugMode || kProfileMode) &&
      const bool.fromEnvironment('FRAME_TIMING')) {
    FrameTimingLogger.instance.setEnabled(true);
  }
  runApp(const ProviderScope(child: DocScannerApp()));
}
