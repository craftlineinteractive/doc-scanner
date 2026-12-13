import 'auto_lock_policy.dart';

class AppLockSettings {
  const AppLockSettings({
    this.enabled = false,
    this.biometricEnabled = false,
    this.timeout = AutoLockTimeout.after1Minute,
    this.hideRecentPreview = true,
  });

  final bool enabled;
  final bool biometricEnabled;
  final AutoLockTimeout timeout;
  final bool hideRecentPreview;

  AppLockSettings copyWith({
    bool? enabled,
    bool? biometricEnabled,
    AutoLockTimeout? timeout,
    bool? hideRecentPreview,
  }) {
    return AppLockSettings(
      enabled: enabled ?? this.enabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      timeout: timeout ?? this.timeout,
      hideRecentPreview: hideRecentPreview ?? this.hideRecentPreview,
    );
  }
}

/// Enforces invariants: [enabled] requires a PIN, [biometricEnabled] requires [enabled].
AppLockSettings normaliseAppLockSettings(
  AppLockSettings settings, {
  required bool hasPin,
}) {
  final bool nextEnabled = settings.enabled && hasPin;
  final bool nextBiometric = settings.biometricEnabled && nextEnabled;
  return settings.copyWith(
    enabled: nextEnabled,
    biometricEnabled: nextBiometric,
  );
}
