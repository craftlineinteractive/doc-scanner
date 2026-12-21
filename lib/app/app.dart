import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_strings.dart';
import '../core/errors/app_failure.dart';
import '../core/logging/app_logger.dart';
import '../core/storage/vault_maintenance.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_presets.dart';
import '../features/themes/application/theme_providers.dart';
import 'app_lock_gate.dart';
import 'app_router.dart';
import 'providers/vault_providers.dart';

/// State notifier managing the application's active ThemeMode.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }
}

/// Gallery override for forcing a fixed [ThemeMode].
class FixedThemeModeNotifier extends ThemeModeNotifier {
  FixedThemeModeNotifier(this.mode);
  final ThemeMode mode;

  @override
  ThemeMode build() => mode;
}

/// Provider for ThemeMode selection (system, light, or dark).
final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Root application widget configuring MaterialApp.router and theme observation.
class DocScannerApp extends ConsumerStatefulWidget {
  const DocScannerApp({super.key});

  @override
  ConsumerState<DocScannerApp> createState() => _DocScannerAppState();
}

class _DocScannerAppState extends ConsumerState<DocScannerApp> {
  Timer? _startupCleanupTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(disableStartupMaintenanceProvider)) return;
      final Duration? delay = ref.read(startupTempCleanupDelayProvider);
      if (delay == null) return;
      _startupCleanupTimer = Timer(delay, () {
        unawaited(_runStartupTempCleanup());
      });
    });
  }

  Future<void> _runStartupTempCleanup() async {
    if (!mounted) return;
    try {
      final VaultMaintenance maintenance = await ref.read(
        vaultMaintenanceProvider.future,
      );
      await maintenance.cleanStaleTemp();
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Startup temp cleanup skipped', <String, Object?>{
        'failure': userMessage(failure).code,
      });
    }
  }

  @override
  void dispose() {
    _startupCleanupTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final AccentPreset accent = ref.watch(accentPresetProvider);
    final bool amoled = ref.watch(amoledProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightFor(accent),
      darkTheme: AppTheme.darkFor(accent, amoled: amoled),
      themeMode: themeMode,
      routerConfig: router,
      builder: (BuildContext context, Widget? child) => AppLockGate(
        router: router,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
