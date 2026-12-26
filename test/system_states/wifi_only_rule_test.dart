import 'package:docscanner/features/system_states/domain/network_state.dart';
import 'package:docscanner/features/system_states/domain/wifi_only_rule.dart';
import 'package:flutter_test/flutter_test.dart';

const NetworkTransport _wifi = NetworkTransport.wifi;
const NetworkTransport _wired = NetworkTransport.ethernet;
const NetworkTransport _mobile = NetworkTransport.mobile;
const NetworkTransport _vpn = NetworkTransport.vpn;
const NetworkTransport _other = NetworkTransport.other;

void main() {
  const Map<Set<NetworkTransport>, NetworkUse> withWifiOnly =
      <Set<NetworkTransport>, NetworkUse>{
        <NetworkTransport>{}: NetworkUse.offline,
        <NetworkTransport>{_wifi}: NetworkUse.allowed,
        <NetworkTransport>{_wired}: NetworkUse.allowed,
        <NetworkTransport>{_wifi, _wired}: NetworkUse.allowed,
        <NetworkTransport>{_wifi, _vpn}: NetworkUse.allowed,
        <NetworkTransport>{_wired, _vpn}: NetworkUse.allowed,
        <NetworkTransport>{_mobile}: NetworkUse.askFirst,
        <NetworkTransport>{_other}: NetworkUse.askFirst,
        <NetworkTransport>{_vpn}: NetworkUse.askFirst,
        <NetworkTransport>{_mobile, _vpn}: NetworkUse.askFirst,
        <NetworkTransport>{_wifi, _mobile}: NetworkUse.askFirst,
        <NetworkTransport>{_wifi, _mobile, _vpn}: NetworkUse.askFirst,
        <NetworkTransport>{_wifi, _other}: NetworkUse.askFirst,
      };

  for (final MapEntry<Set<NetworkTransport>, NetworkUse> row
      in withWifiOnly.entries) {
    final NetworkState network = NetworkState(row.key);
    test('$network with Wi-Fi only on: ${row.value.name}', () {
      expect(decideNetworkUse(wifiOnly: true, network: network), row.value);
    });
    test('$network with Wi-Fi only off', () {
      expect(
        decideNetworkUse(wifiOnly: false, network: network),
        network.isOnline ? NetworkUse.allowed : NetworkUse.offline,
      );
    });
  }

  test('an unknown network asks first only when Wi-Fi only is on', () {
    expect(
      decideNetworkUse(wifiOnly: true, network: null),
      NetworkUse.askFirst,
    );
    expect(
      decideNetworkUse(wifiOnly: false, network: null),
      NetworkUse.allowed,
    );
  });

  test('network states with the same types are equal in any order', () {
    expect(
      NetworkState(<NetworkTransport>{_wifi, _vpn}),
      NetworkState(<NetworkTransport>{_vpn, _wifi}),
    );
    expect(NetworkState(<NetworkTransport>{_wifi}), isNot(NetworkState.offline));
  });
}
