import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_strings.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_messages.dart';
import '../core/logging/app_logger.dart';
import '../core/storage/vault_maintenance.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_presets.dart';
import '../core/widgets/feedback/app_snackbar.dart';
import '../features/home/application/home_providers.dart';
import '../features/onboarding/application/permissions_provider.dart';
import '../features/settings/application/settings_coordinator.dart';
import '../features/settings/application/settings_provider.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/settings_codec.dart';
import '../features/settings/domain/settings_keys.dart';
import '../features/system_states/application/network_providers.dart';
import '../features/themes/application/theme_providers.dart';
import '../features/trash/application/trash_purge_scheduler.dart';
import 'app_lock_gate.dart';
import 'app_router.dart';
import 'links/external_link_controller.dart';
import 'providers/vault_providers.dart';
import '../core/utils/clock_provider.dart';
import '../features/settings/application/date_formatter_provider.dart';
import '../features/export/application/export_controller.dart';

/// State notifier managing the application's active ThemeMode.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeThemeMode();
  }

  void setThemeMode(ThemeMode mode) {
    final ThemeChoice choice = SettingsUiCodec.themeChoiceFromMode(mode);
    state = mode;
    ref.read(settingsProvider.notifier).applySyncedThemeChoice(choice);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.appThemeChoice,
          SettingsCodec.writeEnum(choice, SettingsCodec.themeChoiceToKey),
        );
  }

  /// Syncs state from [SettingsNotifier] without scheduling a duplicate write.
  void applySyncedThemeMode(ThemeMode mode) {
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
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  Timer? _startupCleanupTimer;
  late final AppLifecycleListener _lifecycleListener;
  late (int, Duration) _shownDay;

  @override
  void initState() {
    super.initState();
    _shownDay = _dayAndZone();
    ref.read(externalLinkControllerProvider).start(_scaffoldMessengerKey);
    _lifecycleListener = AppLifecycleListener(
      onResume: _handleAppResume,
      onPause: _handleAppPause,
    );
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

  void _handleAppPause() {
    if (!mounted) return;
    unawaited(ref.read(settingsCoordinatorProvider).flush());
  }

  void _handleAppResume() {
    if (!mounted) return;
    _refreshDatesAfterDayOrZoneChange();
    if (ref.exists(permissionsProvider)) {
      unawaited(ref.read(permissionsProvider.notifier).onAppResumed());
    }
    if (ref.exists(connectivityServiceProvider)) {
      unawaited(ref.read(connectivityServiceProvider).refresh());
    }
    if (ref.read(disableStartupMaintenanceProvider)) return;
    final TrashPurgeScheduler? scheduler = ref.read(trashPurgeSchedulerProvider);
    if (scheduler != null) {
      unawaited(scheduler.runOnResume());
    }
  }

  void _refreshDatesAfterDayOrZoneChange() {
    final (int, Duration) today = _dayAndZone();
    if (today == _shownDay) return;
    _shownDay = today;
    ref.invalidate(appDateFormatterProvider);
  }

  (int, Duration) _dayAndZone() {
    final DateTime now = ref.read(clockProvider)();
    return (now.year * 10000 + now.month * 100 + now.day, now.timeZoneOffset);
  }

  Future<void> _runStartupTempCleanup() async {
    if (!mounted) return;
    unawaited(ref.read(documentExporterProvider)?.clearOld());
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
    if (!mounted) return;
    final TrashPurgeScheduler? scheduler = ref.read(trashPurgeSchedulerProvider);
    if (scheduler != null) {
      unawaited(scheduler.runOnStartup());
    }
  }

  @override
  void dispose() {
    _startupCleanupTimer?.cancel();
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final AccentPreset accent = ref.watch(accentPresetProvider);
    final bool amoled = ref.watch(amoledProvider);

    // Single app-level consume-once failure snackbar listener (FIFO order).
    ref.listen<List<AppFailure>>(libraryFailureQueueProvider, (
      List<AppFailure>? _,
      List<AppFailure> next,
    ) {
      if (next.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ScaffoldMessengerState? messenger =
            _scaffoldMessengerKey.currentState;
        if (messenger == null) return;
        final LibraryFailureQueueNotifier queue = ref.read(
          libraryFailureQueueProvider.notifier,
        );
        while (true) {
          final AppFailure? failure = queue.consumeNext();
          if (failure == null) break;
          final FailureMessage msg = userMessage(failure);
          final String text = failure is ValidationFailure
              ? msg.body
              : '${msg.title}: ${msg.body}';
          showAppSnackbarOnMessenger(messenger: messenger, message: text);
        }
      });
    });

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: AppTheme.lightFor(accent),
      darkTheme: AppTheme.darkFor(accent, amoled: amoled),
      themeMode: themeMode,
      routerConfig: router,
      // Status bar icons follow the theme on screens without a top bar.
      builder: (BuildContext context, Widget? child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: AppLockGate(
              router: router,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
    );
  }
}
