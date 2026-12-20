import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers/database_selftest_runner.dart';
import 'app/providers/production_overrides.dart';
import 'dev/demo_data_scope.dart';
import 'dev/frame_timing_logger.dart';

Future<void> main() async {
  if (kReleaseMode || kProfileMode) {
    if (kProfileMode && const bool.fromEnvironment('FRAME_TIMING')) {
      FrameTimingLogger.instance.setEnabled(true);
    }
    await launchWithBootstrap(
      env: AppEnvironment.prod,
      onReady: (AppBootstrapResult result) => ProviderScope(
        overrides: productionOverrides(result),
        child: const DocScannerApp(),
      ),
    );
    if (const bool.fromEnvironment('DB_SELFTEST')) {
      await runBootDatabaseSelfTest();
    }
    return;
  }

  if (kDebugMode && const bool.fromEnvironment('FRAME_TIMING')) {
    FrameTimingLogger.instance.setEnabled(true);
  }
  await launchWithBootstrap(
    env: AppEnvironment.dev,
    onReady: (AppBootstrapResult result) =>
        DemoRootScope(bootstrapResult: result),
  );
  if (const bool.fromEnvironment('DB_SELFTEST')) {
    await runBootDatabaseSelfTest();
  }
}
