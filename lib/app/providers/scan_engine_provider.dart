import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/scan_engine/data/isolate_scan_engine.dart';
import '../../core/scan_engine/domain/scan_engine.dart';

/// The image engine. Its worker starts with the first job, not with the app.
final Provider<ScanEngine> scanEngineProvider = Provider<ScanEngine>((Ref ref) {
  final IsolateScanEngine engine = IsolateScanEngine();
  ref.onDispose(engine.dispose);
  return engine;
});
