import 'pin_rules.dart';

enum BiometricAvailability { available, notEnrolled, notSupported }

extension BiometricAvailabilityMessage on BiometricAvailability {
  String? get unavailableMessage {
    switch (this) {
      case BiometricAvailability.available:
        return null;
      case BiometricAvailability.notEnrolled:
        return 'Set up fingerprint or face unlock in your phone settings first.';
      case BiometricAvailability.notSupported:
        return "This device doesn't support fingerprint or face unlock.";
    }
  }
}

/// Returns true when biometric unlock can be offered on the lock screen.
bool shouldOfferBiometric({
  required bool enabled,
  required bool biometricEnabled,
  required BiometricAvailability availability,
  required int consecutiveBiometricFailures,
  required bool pinExists,
}) {
  return enabled &&
      biometricEnabled &&
      availability == BiometricAvailability.available &&
      pinExists &&
      consecutiveBiometricFailures < 3;
}

/// Interface for PIN storage and constant-time verification.
abstract class PinVault {
  bool get hasPin;
  Future<void> setPin(String pin);
  Future<bool> verify(String pin);
  Future<void> clear();
}

/// UI-phase in-memory PIN vault.
/// Logic phase must replace this with a salted slow hash stored in platform secure storage
/// and never store the plaintext PIN.
class InMemoryPinVault implements PinVault {
  InMemoryPinVault({String? initialPin}) : _pin = initialPin;

  String? _pin;

  @override
  bool get hasPin => _pin != null && _pin!.isNotEmpty;

  @override
  Future<void> setPin(String pin) async {
    _pin = pin;
  }

  @override
  Future<bool> verify(String pin) async {
    final String? stored = _pin;
    if (stored == null || stored.isEmpty) return false;
    return constantTimeEquals(stored, pin);
  }

  @override
  Future<void> clear() async {
    _pin = null;
  }
}

/// Interface for OS biometric authentication.
abstract class BiometricAuthenticator {
  Future<BiometricAvailability> availability();
  Future<bool> authenticate(String reason);
}

/// Mock biometric authenticator used in UI phase.
class MockBiometricAuthenticator implements BiometricAuthenticator {
  const MockBiometricAuthenticator({
    this.mockAvailability = BiometricAvailability.available,
    this.mockResult = true,
    this.delay = const Duration(milliseconds: 250),
  });

  final BiometricAvailability mockAvailability;
  final bool mockResult;
  final Duration delay;

  @override
  Future<BiometricAvailability> availability() async => mockAvailability;

  @override
  Future<bool> authenticate(String reason) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return mockResult;
  }
}
