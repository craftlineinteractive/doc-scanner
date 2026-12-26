import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../home/application/home_providers.dart';
import '../domain/settings_keys.dart';
import '../domain/settings_store.dart';
import 'settings_store_providers.dart';

export 'settings_decoders.dart';
export 'settings_store_providers.dart';
export 'settings_ui_codec.dart';

/// A debounced edit waiting to be written.
typedef _PendingWrite = ({String value, Duration debounce});

/// Owns the raw settings snapshot shared by every persisted provider: first
/// frame values, full hydration, debounced writes, rollback and Reset.
///
/// Each key carries an edit version. A failed write or reset only reverts keys
/// whose version is unchanged, so it can never undo a newer edit.
class SettingsCoordinator {
  SettingsCoordinator(
    this._ref, {
    required this._store,
    required Map<String, String> initialRaw,
    required SettingsDebounceScheduler scheduler,
  }) : _schedule = scheduler,
       _raw = Map<String, String>.of(initialRaw),
       _committed = Map<String, String>.of(initialRaw) {
    if (_store.isPersistent) _hydration = _hydrateAll();
  }

  final Ref _ref;
  final SettingsStore _store;
  final SettingsDebounceScheduler _schedule;

  /// What providers show now, including edits that are not saved yet.
  final Map<String, String> _raw;

  /// What storage is known to hold; the target of every rollback.
  final Map<String, String> _committed;

  final Map<String, int> _versions = <String, int>{};
  final Map<String, _PendingWrite> _pending = <String, _PendingWrite>{};
  final Map<Duration, void Function()> _timers = <Duration, void Function()>{};

  /// Keys edited before hydration finished, which its older read must not touch.
  final Set<String> _editedBeforeHydration = <String>{};
  bool _hydrated = false;
  bool _resetBeforeHydration = false;
  int _nextVersion = 0;
  Future<void> _hydration = Future<void>.value();
  Future<void> _lastWrite = Future<void>.value();
  bool _disposed = false;

  /// Live read-only view of the merged snapshot.
  Map<String, String> get raw => UnmodifiableMapView<String, String>(_raw);

  /// Number of edited keys waiting for their debounce window.
  int get pendingKeyCount => _pending.length;

  /// Completes once hydration and every scheduled write settled (tests only).
  Future<void> get idleForTest async {
    await _hydration;
    await flush();
  }

  static bool _isFirstRun(String key) =>
      SettingKeys.preservedFirstRunKeys.contains(key);

  Future<void> _hydrateAll() async {
    try {
      final Map<String, String> loaded = await _store.loadAll();
      if (_disposed) return;
      bool untouched(String key) =>
          !_editedBeforeHydration.contains(key) &&
          !(_resetBeforeHydration && !_isFirstRun(key));

      for (final Map<String, String> target in <Map<String, String>>[
        _raw,
        _committed,
      ]) {
        target.removeWhere(
          (String key, _) => untouched(key) && !loaded.containsKey(key),
        );
        loaded.forEach((String key, String value) {
          if (untouched(key)) target[key] = value;
        });
      }
      // A slow boot read may have been flagged failed; the flags are known now.
      _ref.read(firstRunReadFailedProvider.notifier).clear();
      _refreshProviders();
    } catch (error, stackTrace) {
      if (_disposed) return;
      _ref.read(firstRunReadFailedProvider.notifier).markFailed();
      _reportFailure(error, stackTrace);
    } finally {
      _hydrated = true;
      _editedBeforeHydration.clear();
    }
  }

  /// Applies one edit in memory and schedules its debounced save.
  void scheduleWrite(
    String key,
    String value, {
    Duration debounce = kToggleDebounceDuration,
  }) => scheduleBatch(<String, String>{key: value}, debounce: debounce);

  /// Applies [updates] in memory and saves them together after [debounce].
  void scheduleBatch(
    Map<String, String> updates, {
    Duration debounce = kToggleDebounceDuration,
  }) {
    if (updates.isEmpty || _disposed) return;
    updates.forEach((String key, String value) {
      _raw[key] = value;
      _versions[key] = ++_nextVersion;
      if (!_hydrated) _editedBeforeHydration.add(key);
      if (_store.isPersistent) {
        _pending[key] = (value: value, debounce: debounce);
      }
    });
    if (!_store.isPersistent) return;
    if (debounce == Duration.zero) {
      _startWrite((_PendingWrite p) => p.debounce == Duration.zero);
      return;
    }
    // One timer per window, so a slider never delays or hurries a toggle.
    _timers.remove(debounce)?.call();
    _timers[debounce] = _schedule(debounce, () {
      _timers.remove(debounce);
      _startWrite((_PendingWrite p) => p.debounce == debounce);
    });
  }

  /// Saves every pending edit now and completes when it has settled.
  Future<void> flush() {
    _cancelTimers();
    _startWrite((_) => true);
    return _lastWrite;
  }

  void _startWrite(bool Function(_PendingWrite) test) {
    final Map<String, String> batch = <String, String>{
      for (final MapEntry<String, _PendingWrite> e in _pending.entries)
        if (test(e.value)) e.key: e.value.value,
    };
    if (batch.isEmpty) return;
    batch.keys.forEach(_pending.remove);
    _track(_write(batch));
  }

  Future<void> _write(Map<String, String> batch) async {
    final Map<String, int?> versions = <String, int?>{
      for (final String key in batch.keys) key: _versions[key],
    };
    try {
      await _store.write(batch);
      _committed.addAll(batch);
    } catch (error, stackTrace) {
      if (_disposed) return;
      _revert(versions);
      _reportFailure(error, stackTrace);
    }
  }

  /// Clears every `SETTING` key in memory at once and in one transaction on
  /// disk, keeping `first_run.*`. Pending edits are dropped, not saved.
  ///
  /// Completes with `false` when storage failed and the values were restored.
  Future<bool> resetSettings() {
    _cancelTimers();
    // First-run flags are written immediately, so nothing pending is one.
    _pending.clear();
    final Set<String> cleared = <String>{
      ..._raw.keys,
      ..._committed.keys,
    }.where((String key) => !_isFirstRun(key)).toSet();
    final Map<String, int?> versions = <String, int?>{
      for (final String key in cleared) key: _versions[key] = ++_nextVersion,
    };
    cleared.forEach(_raw.remove);
    if (!_hydrated) {
      _resetBeforeHydration = true;
      _editedBeforeHydration.removeWhere((String k) => !_isFirstRun(k));
    }
    _refreshProviders();
    if (!_store.isPersistent) return Future<bool>.value(true);
    final Future<bool> reset = _resetStore(versions);
    _track(reset);
    return reset;
  }

  Future<bool> _resetStore(Map<String, int?> versions) async {
    try {
      await _store.resetExcept(SettingKeys.preservedFirstRunKeys);
      _committed.removeWhere((String key, _) => !_isFirstRun(key));
      return true;
    } catch (error, stackTrace) {
      if (_disposed) return false;
      _revert(versions);
      _reportFailure(error, stackTrace);
      return false;
    }
  }

  void _revert(Map<String, int?> versions) {
    versions.forEach((String key, int? version) {
      if (_versions[key] != version) return;
      _editedBeforeHydration.remove(key);
      final String? saved = _committed[key];
      if (saved == null) {
        _raw.remove(key);
      } else {
        _raw[key] = saved;
      }
    });
    _refreshProviders();
  }

  void _track(Future<void> operation) {
    final Future<void> previous = _lastWrite;
    _lastWrite = Future.wait<void>(<Future<void>>[previous, operation]);
  }

  void _refreshProviders() {
    if (_disposed) return;
    _ref.read(settingsHydrationTickProvider.notifier).bump();
  }

  /// Queues the existing snackbar; the store already logged the failure kind.
  void _reportFailure(Object error, StackTrace stackTrace) => _ref
      .read(libraryFailureQueueProvider.notifier)
      .enqueue(failureFromError(error, stackTrace));

  void _cancelTimers() {
    for (final void Function() cancel in _timers.values) {
      cancel();
    }
    _timers.clear();
  }

  /// Hands pending edits to the write queue before the container goes away.
  void dispose() {
    if (_disposed) return;
    unawaited(flush());
    _disposed = true;
  }
}

final Provider<SettingsCoordinator> settingsCoordinatorProvider =
    Provider<SettingsCoordinator>((Ref ref) {
      final SettingsCoordinator coordinator = SettingsCoordinator(
        ref,
        store: ref.watch(settingsStoreProvider),
        initialRaw: ref.watch(effectiveInitialSettingsProvider),
        scheduler: ref.watch(settingsDebounceSchedulerProvider),
      );
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });
