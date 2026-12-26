import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers/boot_settings_loader.dart';
import 'app/providers/database_selftest_runner.dart';
import 'app/providers/production_overrides.dart';
import 'app/providers/settings_selftest_runner.dart';
import 'app/providers/storage_selftest_runner.dart';
import 'dev/demo_data_scope.dart';
import 'dev/frame_timing_logger.dart';
import 'dev/library/library_selftest.dart';

Future<void> main() async {
  if (kReleaseMode || kProfileMode) {
    if (kProfileMode && const bool.fromEnvironment('FRAME_TIMING')) {
      FrameTimingLogger.instance.setEnabled(true);
    }
    await launchWithBootstrap(
      env: AppEnvironment.prod,
      settingsLoader: loadProductionBootSettings,
      onReady: (AppBootstrapResult result) => ProviderScope(
        overrides: productionOverrides(result),
        child: const DocScannerApp(),
      ),
    );
    if (const bool.fromEnvironment('DB_SELFTEST')) {
      await runBootDatabaseSelfTest();
    }
    if (const bool.fromEnvironment('STORAGE_SELFTEST')) {
      await runBootStorageSelfTest();
    }
    if (const bool.fromEnvironment('LIBRARY_SELFTEST')) {
      await runBootLibrarySelfTest();
    }
    if (const bool.fromEnvironment('SETTINGS_SELFTEST')) {
      await runBootSettingsSelfTest();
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
  if (const bool.fromEnvironment('STORAGE_SELFTEST')) {
    await runBootStorageSelfTest();
  }
  if (const bool.fromEnvironment('LIBRARY_SELFTEST')) {
    await runBootLibrarySelfTest();
  }
  if (const bool.fromEnvironment('SETTINGS_SELFTEST')) {
    await runBootSettingsSelfTest();
  }
}
