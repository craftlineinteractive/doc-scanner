import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/vault_providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/storage/app_directories.dart';
import '../../../core/storage/vault_stats.dart';
import '../../../core/utils/clock_provider.dart';

/// True only inside `demoOverrides()` so UI Gallery & widget tests keep fixed
/// sample storage values instead of walking the test host disk.
final Provider<bool> storageUseFixedDemoValuesProvider = Provider<bool>(
  (Ref ref) => false,
);

/// Immutable snapshot of measured device storage and private vault sizes.
class StorageTelemetryState {
  const StorageTelemetryState({
    this.freeBytes,
    this.cacheBytes = 0,
    this.vaultBytes = 0,
    this.measuredAt,
    this.stats,
    this.isRefreshing = false,
  });

  final int? freeBytes;
  final int cacheBytes;
  final int vaultBytes;
  final DateTime? measuredAt;
  final VaultStatsReport? stats;
  final bool isRefreshing;

  StorageTelemetryState copyWith({
    int? freeBytes,
    bool clearFreeBytes = false,
    int? cacheBytes,
    int? vaultBytes,
    DateTime? measuredAt,
    VaultStatsReport? stats,
    bool? isRefreshing,
  }) {
    return StorageTelemetryState(
      freeBytes: clearFreeBytes ? null : (freeBytes ?? this.freeBytes),
      cacheBytes: cacheBytes ?? this.cacheBytes,
      vaultBytes: vaultBytes ?? this.vaultBytes,
      measuredAt: measuredAt ?? this.measuredAt,
      stats: stats ?? this.stats,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }
}

/// On-demand notifier measuring free space, OS cache, and private vault totals.
class StorageTelemetryNotifier extends Notifier<StorageTelemetryState> {
  int _requested = 0;
  Future<void>? _running;

  @override
  StorageTelemetryState build() => const StorageTelemetryState();

  /// Refreshes device free bytes and background-isolate vault/cache metrics.
  /// No-op when [storageUseFixedDemoValuesProvider] is active.
  Future<void> refresh() async {
    if (ref.read(storageUseFixedDemoValuesProvider)) return;
    // A change during a measurement needs a new one, not the old result.
    _requested++;
    if (_running != null) return _running;
    _running = _measureUntilCurrent();
    try {
      await _running;
    } finally {
      _running = null;
    }
  }

  Future<void> _measureUntilCurrent() async {
    int measured;
    do {
      measured = _requested;
      await _measure();
    } while (ref.mounted && measured != _requested);
  }

  Future<void> _measure() async {
    state = state.copyWith(isRefreshing: true);

    int? freeBytes;
    try {
      freeBytes = await ref.read(freeSpaceSourceProvider).freeBytes();
    } catch (_) {
      freeBytes = null;
    }

    VaultStatsReport? report;
    try {
      final AppDirectories dirs = await ref.read(appDirectoriesProvider.future);
      report = await VaultStats.measure(dirs);
    } on UnimplementedError {
      report = null;
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Storage telemetry scan partial/failed', <String, Object?>{
        'failure': userMessage(failure).code,
      });
    }

    if (!ref.mounted) return;
    state = state.copyWith(
      freeBytes: freeBytes,
      clearFreeBytes: freeBytes == null,
      cacheBytes: report?.cacheBytes ?? state.cacheBytes,
      vaultBytes: report?.totalVaultBytes ?? state.vaultBytes,
      stats: report ?? state.stats,
      measuredAt: ref.read(clockProvider)().toUtc(),
      isRefreshing: false,
    );
  }
}

final NotifierProvider<StorageTelemetryNotifier, StorageTelemetryState>
storageTelemetryProvider =
    NotifierProvider<StorageTelemetryNotifier, StorageTelemetryState>(
      StorageTelemetryNotifier.new,
    );
