import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../backup/application/backup_controller.dart';
import '../domain/connectivity_status.dart';

/// Simulated free device storage in MB (default 12,000 MB).
class StorageFreeMbNotifier extends Notifier<double> {
  @override
  double build() => 12000.0;

  void setFreeMb(double value) => state = value;
}

final NotifierProvider<StorageFreeMbNotifier, double> storageFreeMbProvider =
    NotifierProvider<StorageFreeMbNotifier, double>(StorageFreeMbNotifier.new);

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
