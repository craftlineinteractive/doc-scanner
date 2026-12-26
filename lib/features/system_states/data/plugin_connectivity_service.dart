import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/connectivity_service.dart';
import '../domain/network_state.dart';

/// How long the phone must be without a network before that is reported.
const Duration kOfflineDelay = Duration(milliseconds: 1500);

/// Real [ConnectivityService] backed by `connectivity_plus`.
class PluginConnectivityService implements ConnectivityService {
  PluginConnectivityService({
    required this.check,
    required Stream<List<ConnectivityResult>> events,
    required this.logger,
    this.offlineDelay = kOfflineDelay,
  }) {
    _subscription = events.listen(
      _onEvent,
      onError: (Object error, StackTrace stackTrace) =>
          _logFailure('Network updates failed', error, stackTrace),
    );
  }

  factory PluginConnectivityService.device({required AppLogger logger}) {
    final Connectivity plugin = Connectivity();
    return PluginConnectivityService(
      check: plugin.checkConnectivity,
      events: plugin.onConnectivityChanged,
      logger: logger,
    );
  }

  final Future<List<ConnectivityResult>> Function() check;
  final AppLogger logger;
  final Duration offlineDelay;

  final StreamController<NetworkState> _changes =
      StreamController<NetworkState>.broadcast();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  Timer? _offlineTimer;
  NetworkState? _current;
  int _eventCount = 0;
  bool _disposed = false;

  @override
  NetworkState? get current => _current;

  @override
  Stream<NetworkState> get changes => _changes.stream;

  void _onEvent(List<ConnectivityResult> results) {
    _eventCount++;
    _accept(_toState(results));
  }

  @override
  Future<void> refresh() async {
    final int eventsBefore = _eventCount;
    try {
      final NetworkState next = _toState(await check());
      // An event that arrived meanwhile is newer than this answer.
      if (eventsBefore == _eventCount) _accept(next);
    } catch (error, stackTrace) {
      _logFailure('Network check failed', error, stackTrace);
    }
  }

  @override
  Future<void> reportRequestFailure() => refresh();

  void _accept(NetworkState next) {
    if (_disposed) return;
    if (next.isOnline || _current == null) {
      _offlineTimer?.cancel();
      _offlineTimer = null;
      _publish(next);
    } else if (_current!.isOnline) {
      _offlineTimer ??= Timer(offlineDelay, () {
        _offlineTimer = null;
        _publish(NetworkState.offline);
      });
    }
  }

  void _publish(NetworkState next) {
    if (_disposed || next == _current) return;
    _current = next;
    _changes.add(next);
  }

  void _logFailure(String what, Object error, StackTrace stackTrace) {
    logger.w(what, <String, Object?>{
      'failure': userMessage(failureFromError(error, stackTrace)).code,
    });
  }

  static NetworkState _toState(List<ConnectivityResult> results) {
    return NetworkState(<NetworkTransport>{
      for (final ConnectivityResult result in results)
        ?switch (result) {
          ConnectivityResult.none => null,
          ConnectivityResult.wifi => NetworkTransport.wifi,
          ConnectivityResult.ethernet => NetworkTransport.ethernet,
          ConnectivityResult.mobile => NetworkTransport.mobile,
          ConnectivityResult.vpn => NetworkTransport.vpn,
          ConnectivityResult.bluetooth ||
          ConnectivityResult.satellite ||
          ConnectivityResult.other => NetworkTransport.other,
        },
    });
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _offlineTimer?.cancel();
    await _subscription.cancel();
    await _changes.close();
  }
}
