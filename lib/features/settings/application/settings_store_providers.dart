import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/application/home_providers.dart';
import '../domain/settings_store.dart';

/// Default debounce window for discrete toggles, switches, and radio choices.
const Duration kToggleDebounceDuration = Duration(milliseconds: 100);

/// Default debounce window for rapid-cycling controls, sliders, and text templates.
const Duration kSliderDebounceDuration = Duration(milliseconds: 400);

/// Signature for scheduling a debounced flush. Returns a cancellation callback.
typedef SettingsDebounceScheduler =
    void Function() Function(Duration delay, void Function() callback);

/// Production [SettingsStore] overridden exclusively in `productionOverrides`.
/// Always `null` in un-overridden tests and Demo mode.
final Provider<SettingsStore?> productionSettingsStoreProvider =
    Provider<SettingsStore?>((Ref ref) => null);

/// Active [SettingsStore] selected cleanly without duplicate overrides:
/// returns [InMemorySettingsStore] in Demo mode or un-overridden test scopes,
/// otherwise returns [productionSettingsStoreProvider].
final Provider<SettingsStore> settingsStoreProvider = Provider<SettingsStore>((
  Ref ref,
) {
  // Demo mode must not even create the real store, which opens the database.
  if (!ref.watch(libraryUseDemoModeProvider)) {
    final SettingsStore? store = ref.watch(productionSettingsStoreProvider);
    if (store != null) return store;
  }
  final InMemorySettingsStore memStore = InMemorySettingsStore();
  ref.onDispose(memStore.dispose);
  return memStore;
});

/// Pre-frame raw settings loaded before `runApp` in `productionOverrides`.
final Provider<Map<String, String>> initialFirstFrameSettingsProvider =
    Provider<Map<String, String>>((Ref ref) => const <String, String>{});

/// Boot flag indicating whether pre-frame first-run flag loading failed.
final Provider<bool> initialFirstRunReadFailedProvider = Provider<bool>(
  (Ref ref) => false,
);

/// Effective pre-frame settings (ignored when Demo fixtures are active).
final Provider<Map<String, String>> effectiveInitialSettingsProvider =
    Provider<Map<String, String>>((Ref ref) {
      if (ref.watch(libraryUseDemoModeProvider)) {
        return const <String, String>{};
      }
      return ref.watch(initialFirstFrameSettingsProvider);
    });

/// Tracks whether first-run / settings startup reading failed so Splash safely
/// routes to Home instead of trapping returning users in onboarding.
class FirstRunReadFailedNotifier extends Notifier<bool> {
  @override
  bool build() {
    if (ref.watch(libraryUseDemoModeProvider)) return false;
    return ref.watch(initialFirstRunReadFailedProvider);
  }

  void markFailed() => state = true;

  void clear() => state = false;
}

final NotifierProvider<FirstRunReadFailedNotifier, bool>
firstRunReadFailedProvider = NotifierProvider<FirstRunReadFailedNotifier, bool>(
  FirstRunReadFailedNotifier.new,
);

/// Injectable debounce scheduler (`Timer` by default; overridden in tests).
final Provider<SettingsDebounceScheduler> settingsDebounceSchedulerProvider =
    Provider<SettingsDebounceScheduler>((Ref ref) {
      return (Duration delay, void Function() callback) {
        final Timer timer = Timer(delay, callback);
        return timer.cancel;
      };
    });

/// Bumped only when background full-table hydration or atomic Reset completes,
/// refreshing all persistent setting providers cleanly.
class SettingsHydrationTickNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final NotifierProvider<SettingsHydrationTickNotifier, int>
settingsHydrationTickProvider =
    NotifierProvider<SettingsHydrationTickNotifier, int>(
      SettingsHydrationTickNotifier.new,
    );
