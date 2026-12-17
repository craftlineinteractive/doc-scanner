import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Provides the shared [AppDatabase] instance.
///
/// Throws [UnimplementedError] unless overridden in `productionOverrides` or
/// unit tests (`DemoRootScope` and UI widget tests intentionally omit it).
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>(
  (Ref ref) => throw UnimplementedError(
    'appDatabaseProvider must be overridden in productionOverrides or tests.',
  ),
);
