import 'package:flutter_riverpod/misc.dart' show Override;
import '../../core/config/app_version_info.dart';
import '../../core/logging/app_logger.dart';
import '../bootstrap.dart';

/// Single composition-root registry mapping domain interfaces to real
/// production data implementations.
///
/// RECIPE FOR ALL LATER LOGIC PROMPTS:
/// 1. Define the abstract interface in `lib/features/<feature>/domain/`.
/// 2. Implement the real data source in `lib/features/<feature>/data/`.
/// 3. Register the provider override ONLY here in `productionOverrides`.
/// 4. NEVER import any `data/` file from `presentation/`.
List<Override> productionOverrides(AppBootstrapResult result) {
  return <Override>[
    appVersionProvider.overrideWithValue(result.versionInfo),
    appLoggerProvider.overrideWithValue(AppLogger.instance),
  ];
}
