import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/application/home_providers.dart';
import '../domain/connectivity_service.dart';
import '../domain/network_state.dart';

/// Simulated mobile data switch, used by demo mode and tests only.
class MobileDataNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setMobileData(bool value) => state = value;
}

/// Always-on-mobile-data test/gallery override.
class AlwaysMobileDataNotifier extends MobileDataNotifier {
  @override
  bool build() => true;
}

/// Provider exposing simulated mobile-data connectivity (`false` = Wi-Fi).
final NotifierProvider<MobileDataNotifier, bool> isMobileDataProvider =
    NotifierProvider<MobileDataNotifier, bool>(MobileDataNotifier.new);

/// Real [ConnectivityService], overridden only in `productionOverrides`.
final Provider<ConnectivityService?> productionConnectivityServiceProvider =
    Provider<ConnectivityService?>((Ref ref) => null);

/// Active [ConnectivityService]: in memory for demo mode and plain tests.
final Provider<ConnectivityService> connectivityServiceProvider =
    Provider<ConnectivityService>((Ref ref) {
      if (!ref.watch(libraryUseDemoModeProvider)) {
        final ConnectivityService? real = ref.watch(
          productionConnectivityServiceProvider,
        );
        if (real != null) return real;
      }
      final InMemoryConnectivityService simulated = InMemoryConnectivityService(
        initial: NetworkState(<NetworkTransport>{
          ref.watch(isMobileDataProvider)
              ? NetworkTransport.mobile
              : NetworkTransport.wifi,
        }),
      );
      ref.onDispose(simulated.dispose);
      return simulated;
    });

/// Network in use, or `null` until the phone has answered once.
class NetworkStateNotifier extends Notifier<NetworkState?> {
  @override
  NetworkState? build() {
    final ConnectivityService service = ref.watch(connectivityServiceProvider);
    final StreamSubscription<NetworkState> subscription = service.changes
        .listen((NetworkState next) => state = next);
    ref.onDispose(subscription.cancel);
    return service.current;
  }
}

final NotifierProvider<NetworkStateNotifier, NetworkState?>
networkStateProvider = NotifierProvider<NetworkStateNotifier, NetworkState?>(
  NetworkStateNotifier.new,
);
