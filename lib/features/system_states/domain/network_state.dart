/// Kinds of network the phone can be using.
enum NetworkTransport { wifi, ethernet, mobile, vpn, other }

/// The networks in use right now. Several can be reported together, such as a
/// VPN and the Wi-Fi beneath it.
///
/// "Online" means a network is available. It does not mean that the internet
/// was reached: a Wi-Fi network with a login page is online too.
class NetworkState {
  const NetworkState(this.transports);

  static const NetworkState offline = NetworkState(<NetworkTransport>{});

  final Set<NetworkTransport> transports;

  bool get isOnline => transports.isNotEmpty;

  /// Whether using data is normally free. Every network beneath a VPN must be
  /// Wi-Fi or ethernet; a VPN with nothing known beneath it does not count.
  bool get isUnmetered {
    final Set<NetworkTransport> carriers = transports.difference(
      const <NetworkTransport>{NetworkTransport.vpn},
    );
    return carriers.isNotEmpty &&
        carriers.every(
          (NetworkTransport t) =>
              t == NetworkTransport.wifi || t == NetworkTransport.ethernet,
        );
  }

  @override
  bool operator ==(Object other) =>
      other is NetworkState &&
      other.transports.length == transports.length &&
      other.transports.containsAll(transports);

  @override
  int get hashCode => Object.hashAllUnordered(transports);

  @override
  String toString() =>
      'NetworkState(${transports.map((NetworkTransport t) => t.name).join(', ')})';
}
