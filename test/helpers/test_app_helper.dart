import 'package:docscanner/app/app.dart';
import 'package:docscanner/app/app_router.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/dev/fixtures/demo_overrides.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';

/// Shared [ProviderScope] seeded with [demoOverrides] plus optional test [overrides].
Widget demoTestScope({
  List<Override> overrides = const <Override>[],
  required Widget child,
}) {
  return ProviderScope(
    overrides: <Override>[
      libraryUseDemoModeProvider.overrideWithValue(true),
      ...demoOverrides(),
      ...overrides,
    ],
    child: child,
  );
}

/// Shared [ProviderScope] with NO demo fixtures (simulating a fresh install).
/// Note: `startupTempCleanupDelayProvider` defaults to `null` (disabled) so
/// UI tests never accumulate pending maintenance timers.
Widget emptyTestScope({
  List<Override> overrides = const <Override>[],
  required Widget child,
}) {
  return ProviderScope(overrides: overrides, child: child);
}

/// Creates a [ProviderContainer] pre-seeded with [demoOverrides].
ProviderContainer createDemoContainer({
  List<Override> overrides = const <Override>[],
}) {
  return ProviderContainer(
    overrides: <Override>[
      libraryUseDemoModeProvider.overrideWithValue(true),
      ...demoOverrides(),
      ...overrides,
    ],
  );
}

/// Creates a clean empty [ProviderContainer] with no demo fixtures.
ProviderContainer createEmptyContainer({
  List<Override> overrides = const <Override>[],
}) {
  return ProviderContainer(overrides: overrides);
}

/// Wraps [DocScannerApp] in a demo-seeded [ProviderScope] starting at [initialLocation].
Widget buildDemoApp({
  String initialLocation = '/home',
  List<Override> overrides = const <Override>[],
}) {
  return demoTestScope(
    overrides: <Override>[
      initialLocationOverrideProvider.overrideWithValue(initialLocation),
      ...overrides,
    ],
    child: const DocScannerApp(),
  );
}

/// Wraps [DocScannerApp] in a fresh empty [ProviderScope] starting at [initialLocation].
Widget buildEmptyApp({
  String initialLocation = '/home',
  List<Override> overrides = const <Override>[],
}) {
  return emptyTestScope(
    overrides: <Override>[
      initialLocationOverrideProvider.overrideWithValue(initialLocation),
      ...overrides,
    ],
    child: const DocScannerApp(),
  );
}

/// Convenience helper wrapping a single [screen] in a demo-seeded [MaterialApp].
Widget buildDemoScreenApp(
  Widget screen, {
  List<Override> overrides = const <Override>[],
  ThemeData? theme,
}) {
  return demoTestScope(
    overrides: overrides,
    child: MaterialApp(theme: theme ?? AppTheme.light, home: screen),
  );
}

/// Convenience helper wrapping [GoRouter] inside an empty [ProviderScope].
Widget buildEmptyRouterApp(
  GoRouter router, {
  List<Override> overrides = const <Override>[],
  ThemeData? theme,
}) {
  return emptyTestScope(
    overrides: overrides,
    child: MaterialApp.router(
      theme: theme ?? AppTheme.light,
      routerConfig: router,
    ),
  );
}
