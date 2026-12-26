import 'dart:async';

import 'network_state.dart';

/// Watches which network the phone is using.
///
/// This reports that a network is available, never that the internet was
/// reached, and it contacts no server.
abstract interface class ConnectivityService {
  /// Latest value, or `null` until the phone has answered once.
  NetworkState? get current;

  /// Later values, without repeats. Going offline is reported after a short
  /// wait so that switching networks does not look like losing the connection.
  Stream<NetworkState> get changes;

  /// Reads the network again now.
  Future<void> refresh();

  /// For features whose real network request failed. Reads the network again;
  /// the feature must still show its own error, because the phone can be
  /// online while the internet is unreachable.
  Future<void> reportRequestFailure();

  Future<void> dispose();
}

/// Network held in memory, for demo mode and tests.
class InMemoryConnectivityService implements ConnectivityService {
  InMemoryConnectivityService({
    NetworkState initial = const NetworkState(<NetworkTransport>{
      NetworkTransport.wifi,
    }),
  }) : _current = initial;

  final StreamController<NetworkState> _changes =
      StreamController<NetworkState>.broadcast();
  NetworkState _current;

  @override
  NetworkState get current => _current;

  @override
  Stream<NetworkState> get changes => _changes.stream;

  /// Simulates the phone moving to [next].
  void setNetwork(NetworkState next) {
    if (next == _current || _changes.isClosed) return;
    _current = next;
    _changes.add(next);
  }

  @override
  Future<void> refresh() async {}

  @override
  Future<void> reportRequestFailure() => refresh();

  @override
  Future<void> dispose() => _changes.close();
}
