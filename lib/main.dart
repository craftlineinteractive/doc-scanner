import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/widgets/feedback/app_error_view.dart';
import 'dev/demo_data_scope.dart';
import 'dev/frame_timing_logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails _) =>
        const ReleaseErrorFallback();
    runApp(const ProviderScope(child: DocScannerApp()));
    return;
  }
  if ((kDebugMode || kProfileMode) &&
      const bool.fromEnvironment('FRAME_TIMING')) {
    FrameTimingLogger.instance.setEnabled(true);
  }
  runApp(const DemoRootScope());
}
