import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/scan_engine/data/isolate_scan_engine.dart';
import '../../core/scan_engine/domain/scan_engine.dart';

/// The image engine. Its worker starts with the first job, not with the app.
final Provider<ScanEngine> scanEngineProvider = Provider<ScanEngine>((Ref ref) {
  final IsolateScanEngine engine = IsolateScanEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// Worker of its own for the live outline, so that finishing a page in the
/// background never holds the outline up.
final Provider<ScanEngine> outlineEngineProvider =
    Provider.autoDispose<ScanEngine>((Ref ref) {
      final ScanEngine main = ref.watch(scanEngineProvider);
      if (main is! IsolateScanEngine) return main;
      final IsolateScanEngine engine = IsolateScanEngine();
      ref.onDispose(engine.dispose);
      return engine;
    });
