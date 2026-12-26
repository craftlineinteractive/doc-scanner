import 'network_state.dart';

/// Whether a large transfer may start now.
enum NetworkUse { allowed, askFirst, offline }

/// The one rule behind every "Wi-Fi only" setting: OCR language downloads and
/// backup both use it. [network] is `null` while it is not known yet, which
/// asks first rather than risk spending mobile data.
NetworkUse decideNetworkUse({
  required bool wifiOnly,
  required NetworkState? network,
}) {
  if (network != null && !network.isOnline) return NetworkUse.offline;
  if (!wifiOnly) return NetworkUse.allowed;
  return network != null && network.isUnmetered
      ? NetworkUse.allowed
      : NetworkUse.askFirst;
}
