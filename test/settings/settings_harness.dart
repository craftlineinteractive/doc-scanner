import 'dart:async';
import 'dart:io';

import 'package:docscanner/core/database/app_database.dart';
import 'package:docscanner/core/errors/app_failure.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/data/database_settings_store.dart';
import 'package:docscanner/features/settings/domain/settings_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:docscanner/core/database/natural_order.dart';

/// Debounce scheduler whose timers fire only when a test says so.
class ManualScheduler {
  final List<({Duration delay, void Function() fire})> _timers =
      <({Duration delay, void Function() fire})>[];

  List<Duration> get delays => _timers
      .map((({Duration delay, void Function() fire}) t) => t.delay)
      .toList();

  void Function() call(Duration delay, void Function() callback) {
    final ({Duration delay, void Function() fire}) timer = (
      delay: delay,
      fire: callback,
    );
    _timers.add(timer);
    return () => _timers.remove(timer);
  }

  /// Fires the pending timer registered for [delay].
  void fire(Duration delay) {
    final ({Duration delay, void Function() fire}) timer = _timers.firstWhere(
      (({Duration delay, void Function() fire}) t) => t.delay == delay,
    );
    _timers.remove(timer);
    timer.fire();
  }
}

/// Persistent store double with controllable load, writes and failures.
class ControlledStore implements SettingsStore {
  ControlledStore([Map<String, String>? initial])
    : data = <String, String>{...?initial};

  final Map<String, String> data;
  final List<Map<String, String?>> writes = <Map<String, String?>>[];
  int resets = 0;

  /// When set, `loadAll` returns this instead of the current [data].
  Completer<Map<String, String>>? loadGate;

  /// One gate per upcoming write, in order; completing with an error fails it.
  final List<Completer<void>> writeGates = <Completer<void>>[];
  bool failResets = false;
  bool failLoads = false;

  @override
  bool get isPersistent => true;

  @override
  Future<Map<String, String>> loadAll() async {
    if (failLoads) throw const AppException(AppFailure.storageUnavailable());
    return loadGate == null ? Map<String, String>.of(data) : loadGate!.future;
  }

  @override
  Future<void> write(Map<String, String?> changes) async {
    writes.add(Map<String, String?>.of(changes));
    if (writeGates.isNotEmpty) await writeGates.removeAt(0).future;
    changes.forEach((String key, String? value) {
      value == null ? data.remove(key) : data[key] = value;
    });
  }

  @override
  Future<void> resetExcept(Set<String> preserveKeys) async {
    resets++;
    if (failResets) throw const AppException(AppFailure.storageFull());
    data.removeWhere((String key, _) => !preserveKeys.contains(key));
  }

  @override
  Stream<Map<String, String>> watch() =>
      Stream<Map<String, String>>.value(data);

  @override
  Future<void> dispose() async {}
}

/// Container wired like production around [store].
ProviderContainer containerFor(
  SettingsStore store, {
  Map<String, String> boot = const <String, String>{},
  bool bootFailed = false,
  ManualScheduler? scheduler,
}) => ProviderContainer(
  overrides: [
    productionSettingsStoreProvider.overrideWithValue(store),
    initialFirstFrameSettingsProvider.overrideWithValue(boot),
    initialFirstRunReadFailedProvider.overrideWithValue(bootFailed),
    if (scheduler != null)
      settingsDebounceSchedulerProvider.overrideWithValue(scheduler.call),
  ],
);

/// Real SQLite "app launch" against [file].
class DbLaunch {
  DbLaunch(File file) : db = AppDatabase(NativeDatabase(file, setup: registerNaturalOrder)) {
    container = ProviderContainer(
      overrides: [
        productionSettingsStoreProvider.overrideWith(
          (Ref ref) => DatabaseSettingsStore(
            db: db,
            writeQueue: ref.watch(libraryWriteQueueProvider),
          ),
        ),
      ],
    );
  }

  final AppDatabase db;
  late final ProviderContainer container;

  Future<void> settle() =>
      container.read(settingsCoordinatorProvider).idleForTest;

  Future<void> close() async {
    container.dispose();
    await db.close();
  }
}
