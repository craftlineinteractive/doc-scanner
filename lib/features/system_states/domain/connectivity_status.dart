enum ConnectionStatus { wifi, mobile, offline }

/// Interface for observing current network connectivity.
abstract class ConnectivityService {
  ConnectionStatus currentStatus();
}
