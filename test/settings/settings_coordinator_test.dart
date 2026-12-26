import 'dart:async';

import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/onboarding/application/first_run_provider.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'settings_harness.dart';

const AppException _full = AppException(AppFailure.storageFull());

void main() {
  late ControlledStore store;
  late ManualScheduler scheduler;
  late ProviderContainer c;

  Future<void> open([
    Map<String, String> data = const <String, String>{},
  ]) async {
    store = ControlledStore(data);
    scheduler = ManualScheduler();
    c = containerFor(store, scheduler: scheduler);
    addTearDown(c.dispose);
    await c.read(settingsCoordinatorProvider).idleForTest;
  }

  SettingsNotifier settings() => c.read(settingsProvider.notifier);

  test(
    'toggles wait 100 ms, text 400 ms, first-run flags save at once',
    () async {
      await open();
      settings()
        ..setAnalytics(true)
        ..setAnalytics(false)
        ..setAnalytics(true)
        ..setNewDocNameFormat('One')
        ..setNewDocNameFormat('Two');
      c.read(firstRunProvider.notifier).markOnboardingDone();

      expect(
        scheduler.delays,
        unorderedEquals(const <Duration>[
          Duration(milliseconds: 100),
          Duration(milliseconds: 400),
        ]),
      );
      expect(store.writes, <Map<String, String?>>[
        <String, String?>{SettingKeys.firstRunOnboardingDone: 'true'},
      ]);

      scheduler.fire(kToggleDebounceDuration);
      expect(store.writes.last, <String, String?>{
        SettingKeys.appAnalyticsOptIn: 'true',
      });
      scheduler.fire(kSliderDebounceDuration);
      expect(store.writes.last, <String, String?>{
        SettingKeys.documentNameFormat: 'Two',
      });
      expect(store.writes, hasLength(3));
    },
  );

  test(
    'flush and dispose save edits still inside their debounce window',
    () async {
      await open();
      settings().setAnalytics(true);
      await c.read(settingsCoordinatorProvider).flush();
      expect(store.data[SettingKeys.appAnalyticsOptIn], 'true');
      expect(scheduler.delays, isEmpty);

      settings().setNewDocNameFormat('Late');
      c.dispose();
      await pumpEventQueue();
      expect(store.data[SettingKeys.documentNameFormat], 'Late');
    },
  );

  test(
    'a failed write reverts the switch and queues the failure snackbar',
    () async {
      await open(<String, String>{SettingKeys.homeRecentCount: '25'});
      final Completer<void> gate = Completer<void>();
      store.writeGates.add(gate);
      settings()
        ..setRecentOnHomeCount(10)
        ..setAnalytics(true);
      final Future<void> flushed = c.read(settingsCoordinatorProvider).flush();
      expect(c.read(settingsProvider).recentOnHomeCount, 10);
      gate.completeError(_full);
      await flushed;

      expect(c.read(settingsProvider).recentOnHomeCount, 25);
      expect(c.read(settingsProvider).analytics, isFalse);
      expect(c.read(libraryFailureQueueProvider), <Matcher>[
        isA<StorageFullFailure>(),
      ]);
    },
  );

  test(
    'a failed write never undoes a newer edit of the same setting',
    () async {
      await open();
      final Completer<void> gate = Completer<void>();
      store.writeGates.add(gate);
      settings().setRecentOnHomeCount(10);
      final Future<void> first = c.read(settingsCoordinatorProvider).flush();
      settings().setRecentOnHomeCount(25);
      gate.completeError(_full);
      await first;
      expect(c.read(settingsProvider).recentOnHomeCount, 25);
      await c.read(settingsCoordinatorProvider).flush();
      expect(store.data[SettingKeys.homeRecentCount], '25');
    },
  );

  test('an edit made and saved during the full load survives it', () async {
    store = ControlledStore();
    store.loadGate = Completer<Map<String, String>>();
    c = containerFor(
      store,
      boot: <String, String>{SettingKeys.appThemeChoice: 'dark'},
    );
    addTearDown(c.dispose);
    expect(c.read(settingsProvider).themeChoice, ThemeChoice.dark);

    settings().setRecentOnHomeCount(10);
    await c.read(settingsCoordinatorProvider).flush();
    store.loadGate!.complete(<String, String>{
      SettingKeys.appThemeChoice: 'dark',
      SettingKeys.homeRecentCount: '25',
      SettingKeys.appAnalyticsOptIn: 'true',
    });
    await c.read(settingsCoordinatorProvider).idleForTest;

    expect(c.read(settingsProvider).recentOnHomeCount, 10);
    expect(c.read(settingsProvider).analytics, isTrue);
    expect(c.read(settingsProvider).themeChoice, ThemeChoice.dark);
  });

  test(
    'a failed full load keeps defaults, reports it and still saves',
    () async {
      store = ControlledStore()..failLoads = true;
      c = containerFor(store);
      addTearDown(c.dispose);
      await c.read(settingsCoordinatorProvider).idleForTest;
      expect(c.read(firstRunReadFailedProvider), isTrue);
      expect(c.read(libraryFailureQueueProvider), hasLength(1));
      settings().setAnalytics(true);
      await c.read(settingsCoordinatorProvider).flush();
      expect(store.data, <String, String>{
        SettingKeys.appAnalyticsOptIn: 'true',
      });
    },
  );
}
