import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/application/home_providers.dart';
import '../domain/scan_saver.dart';

/// Real [ScanSaver], overridden only in `productionOverrides`.
final Provider<ScanSaver?> productionScanSaverProvider = Provider<ScanSaver?>(
  (Ref ref) => null,
);

/// Saves scans to the library, or `null` for sample pages and plain tests.
final Provider<ScanSaver?> scanSaverProvider = Provider<ScanSaver?>(
  (Ref ref) => ref.watch(libraryUseDemoModeProvider)
      ? null
      : ref.watch(productionScanSaverProvider),
);
