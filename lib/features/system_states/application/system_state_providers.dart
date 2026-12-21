import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../backup/application/backup_controller.dart';
import '../../storage/application/storage_telemetry_provider.dart';
import '../domain/connectivity_status.dart';

/// Internal sentinel returned by [StorageFreeMbNotifier] when device free space
/// is unknown in production. Consumers must read [effectiveFreeMbProvider].
const double kUnknownFreeMbSentinel = -1.0;

/// Free device storage in MB (`12000.0` in demo, real telemetry in production,
/// or [kUnknownFreeMbSentinel] when unavailable). Kept as `Notifier<double>` so
/// existing test overrides remain compatible; screens read [effectiveFreeMbProvider].
class StorageFreeMbNotifier extends Notifier<double> {
  @override
  double build() {
    if (ref.watch(storageUseFixedDemoValuesProvider)) return 12000.0;
    final int? freeBytes = ref.watch(
      storageTelemetryProvider.select((StorageTelemetryState s) => s.freeBytes),
    );
    if (freeBytes == null) return kUnknownFreeMbSentinel;
    return freeBytes / (1024.0 * 1024.0);
  }

  void setFreeMb(double value) => state = value;
}

final NotifierProvider<StorageFreeMbNotifier, double> storageFreeMbProvider =
    NotifierProvider<StorageFreeMbNotifier, double>(StorageFreeMbNotifier.new);

/// Nullable free device storage in MB (`null` = unknown).
/// Reads [storageFreeMbProvider] so both test overrides and unknown telemetry
/// flow consistently; screens and job controllers must read THIS provider.
final Provider<double?> effectiveFreeMbProvider = Provider<double?>((Ref ref) {
  final double raw = ref.watch(storageFreeMbProvider);
  if (raw < 0 || raw.isNaN) return null;
  return raw;
});

/// Mock connectivity state derived from [isMobileDataProvider] unless overridden offline.
class ConnectionStatusNotifier extends Notifier<ConnectionStatus> {
  @override
  ConnectionStatus build() {
    final bool isMobile = ref.watch(isMobileDataProvider);
    return isMobile ? ConnectionStatus.mobile : ConnectionStatus.wifi;
  }

  void setStatus(ConnectionStatus status) {
    state = status;
    ref.read(offlineBannerDismissedProvider.notifier).reset();
  }
}

final NotifierProvider<ConnectionStatusNotifier, ConnectionStatus>
connectionStatusProvider =
    NotifierProvider<ConnectionStatusNotifier, ConnectionStatus>(
      ConnectionStatusNotifier.new,
    );

/// Tracks whether the user dismissed the offline banner for the current offline session.
class OfflineBannerDismissedNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(connectionStatusProvider);
    return false;
  }

  void dismiss() => state = true;

  void reset() => state = false;
}

final NotifierProvider<OfflineBannerDismissedNotifier, bool>
offlineBannerDismissedProvider =
    NotifierProvider<OfflineBannerDismissedNotifier, bool>(
      OfflineBannerDismissedNotifier.new,
    );

/// Debug-only provider to preview Home loading skeletons in the UI Gallery.
class HomeLoadingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setLoading(bool value) => state = value;
}

final NotifierProvider<HomeLoadingNotifier, bool> homeLoadingProvider =
    NotifierProvider<HomeLoadingNotifier, bool>(HomeLoadingNotifier.new);
