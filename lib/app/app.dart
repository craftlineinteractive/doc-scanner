import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_presets.dart';
import '../features/themes/application/theme_providers.dart';
import 'app_lock_gate.dart';
import 'app_router.dart';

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
class DocScannerApp extends ConsumerWidget {
  const DocScannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
