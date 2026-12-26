import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:docscanner/core/logging/app_logger.dart';
import 'package:docscanner/features/system_states/data/plugin_connectivity_service.dart';
import 'package:docscanner/features/system_states/domain/connectivity_service.dart';
import 'package:docscanner/features/system_states/domain/network_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const NetworkState _wifi = NetworkState(<NetworkTransport>{
  NetworkTransport.wifi,
});
const NetworkState _mobile = NetworkState(<NetworkTransport>{
  NetworkTransport.mobile,
});
const Duration _almost = Duration(milliseconds: 1400);

class _Phone {
  final StreamController<List<ConnectivityResult>> events =
      StreamController<List<ConnectivityResult>>.broadcast(sync: true);
  Future<List<ConnectivityResult>> Function() onCheck = () async =>
      <ConnectivityResult>[ConnectivityResult.wifi];
  final AppLogger logger = AppLogger(debugPrinter: (_) {});
  final List<NetworkState> seen = <NetworkState>[];

  late final PluginConnectivityService service = PluginConnectivityService(
    check: () => onCheck(),
    events: events.stream,
    logger: logger,
  )..changes.listen(seen.add);

  void send(ConnectivityResult a, [ConnectivityResult? b]) =>
      events.add(<ConnectivityResult>[a, ?b]);
}

/// Must run inside a test: testWidgets gives a fake clock that only moves with
/// pump(), and only what is created there uses it.
_Phone _startPhone() {
  final _Phone phone = _Phone();
  expect(phone.service.current, isNull);
  addTearDown(() => unawaited(phone.service.dispose()));
  return phone;
}

void main() {
  testWidgets('first value is immediate, even when offline', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    phone.send(ConnectivityResult.none);
    await tester.pump();
    expect(phone.service.current, NetworkState.offline);
    expect(phone.seen, <NetworkState>[NetworkState.offline]);
  });

  testWidgets('switching networks never reports offline', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    phone.send(ConnectivityResult.wifi);
    phone.send(ConnectivityResult.none);
    await tester.pump(_almost);
    phone.send(ConnectivityResult.mobile);
    await tester.pump(const Duration(seconds: 5));
    expect(phone.seen, <NetworkState>[_wifi, _mobile]);
  });

  testWidgets('offline is reported once after the wait; online at once', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    phone.send(ConnectivityResult.wifi);
    phone.send(ConnectivityResult.none);
    await tester.pump(_almost);
    // A repeat must not restart the wait.
    phone.send(ConnectivityResult.none);
    expect(phone.service.current, _wifi);
    await tester.pump(const Duration(milliseconds: 200));
    expect(phone.service.current, NetworkState.offline);
    phone.send(ConnectivityResult.none);
    await tester.pump(const Duration(seconds: 5));
    phone.send(ConnectivityResult.wifi);
    phone.send(ConnectivityResult.wifi);
    await tester.pump();
    expect(phone.seen, <NetworkState>[_wifi, NetworkState.offline, _wifi]);
  });

  testWidgets('every type is mapped and several are kept together', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    const Map<ConnectivityResult, NetworkTransport> expected =
        <ConnectivityResult, NetworkTransport>{
          ConnectivityResult.wifi: NetworkTransport.wifi,
          ConnectivityResult.ethernet: NetworkTransport.ethernet,
          ConnectivityResult.mobile: NetworkTransport.mobile,
          ConnectivityResult.vpn: NetworkTransport.vpn,
          ConnectivityResult.bluetooth: NetworkTransport.other,
          ConnectivityResult.satellite: NetworkTransport.other,
          ConnectivityResult.other: NetworkTransport.other,
        };
    for (final ConnectivityResult raw in ConnectivityResult.values) {
      if (raw == ConnectivityResult.none) continue;
      phone.send(raw);
      expect(phone.service.current!.transports, <NetworkTransport>{
        expected[raw]!,
      });
    }
    phone.send(ConnectivityResult.wifi, ConnectivityResult.vpn);
    expect(phone.service.current!.transports, <NetworkTransport>{
      NetworkTransport.wifi,
      NetworkTransport.vpn,
    });
    await tester.pump();
  });

  testWidgets('refresh and a reported request failure read the network again', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    await phone.service.refresh();
    expect(phone.service.current, _wifi);
    phone.onCheck = () async => <ConnectivityResult>[ConnectivityResult.none];
    await phone.service.reportRequestFailure();
    await tester.pump(const Duration(seconds: 2));
    expect(phone.service.current, NetworkState.offline);
  });

  testWidgets('a slow refresh does not overwrite a newer event', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    final Completer<List<ConnectivityResult>> slow =
        Completer<List<ConnectivityResult>>();
    phone.onCheck = () => slow.future;
    final Future<void> refreshing = phone.service.refresh();
    phone.send(ConnectivityResult.mobile);
    slow.complete(<ConnectivityResult>[ConnectivityResult.wifi]);
    await refreshing;
    expect(phone.service.current, _mobile);
    await tester.pump();
  });

  testWidgets('errors keep the last value and log only a code', (
    WidgetTester tester,
  ) async {
    final _Phone phone = _startPhone();
    phone.send(ConnectivityResult.wifi);
    phone.onCheck = () async =>
        throw PlatformException(code: 'x', message: 'HomeWifi 10.0.0.2');
    await phone.service.refresh();
    phone.events.addError(StateError('HomeWifi'));
    await tester.pump();
    expect(phone.service.current, _wifi);
    expect(phone.logger.recentEntries, hasLength(2));
    for (final LogEntry entry in phone.logger.recentEntries) {
      expect('${entry.message} ${entry.fields}', isNot(contains('HomeWifi')));
    }
  });

  testWidgets('nothing is reported after dispose', (WidgetTester tester) async {
    final _Phone phone = _startPhone();
    phone.send(ConnectivityResult.wifi);
    phone.send(ConnectivityResult.none);
    unawaited(phone.service.dispose());
    await tester.pump(const Duration(seconds: 5));
    expect(phone.service.current, _wifi);
  });

  test('the in-memory version keeps the same promises', () async {
    final InMemoryConnectivityService memory = InMemoryConnectivityService();
    final List<NetworkState> seen = <NetworkState>[];
    memory.changes.listen(seen.add);
    expect(memory.current, _wifi);
    memory
      ..setNetwork(_wifi)
      ..setNetwork(NetworkState.offline)
      ..setNetwork(NetworkState.offline)
      ..setNetwork(_mobile);
    await memory.reportRequestFailure();
    await pumpEventQueue();
    expect(seen, <NetworkState>[NetworkState.offline, _mobile]);
    await memory.dispose();
    memory.setNetwork(_wifi);
    expect(memory.current, _mobile);
  });
}
