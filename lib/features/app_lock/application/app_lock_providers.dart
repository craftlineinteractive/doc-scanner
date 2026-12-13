import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_lock_settings.dart';
import '../domain/auto_lock_policy.dart';
import '../domain/biometric_policy.dart';
import '../domain/lockout_policy.dart';

/// Overridable clock provider for deterministic lockout and auto-lock tests.
final Provider<DateTime Function()> clockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// Overridable in-memory PIN vault (replaced by secure storage in logic phase).
final Provider<PinVault> pinVaultProvider = Provider<PinVault>(
  (Ref ref) => InMemoryPinVault(),
);

/// Overridable biometric authenticator (replaced by local_auth in logic phase).
final Provider<BiometricAuthenticator> biometricProvider =
    Provider<BiometricAuthenticator>(
      (Ref ref) => const MockBiometricAuthenticator(),
    );

/// Manages normalised [AppLockSettings].
class AppLockSettingsNotifier extends Notifier<AppLockSettings> {
  @override
  AppLockSettings build() {
    final bool hasPin = ref.watch(pinVaultProvider).hasPin;
    return normaliseAppLockSettings(
      const AppLockSettings(),
      hasPin: hasPin,
    );
  }

  Future<void> enableWithPin(String pin) async {
    await ref.read(pinVaultProvider).setPin(pin);
    state = normaliseAppLockSettings(
      state.copyWith(enabled: true),
      hasPin: true,
    );
  }

  Future<void> turnOff({bool clearPin = true}) async {
    if (clearPin) {
      await ref.read(pinVaultProvider).clear();
    }
    state = normaliseAppLockSettings(
      state.copyWith(enabled: false, biometricEnabled: false),
      hasPin: ref.read(pinVaultProvider).hasPin,
    );
    ref.read(lockStateProvider.notifier).resetAll();
    ref.read(sessionUnlockedDocumentsProvider.notifier).clear();
  }

  void setBiometricEnabled(bool value) {
    final bool hasPin = ref.read(pinVaultProvider).hasPin;
    state = normaliseAppLockSettings(
      state.copyWith(biometricEnabled: value),
      hasPin: hasPin,
    );
  }

  void setTimeout(AutoLockTimeout timeout) {
    state = state.copyWith(timeout: timeout);
  }

  void setHideRecentPreview(bool value) {
    state = state.copyWith(hideRecentPreview: value);
  }
}

final NotifierProvider<AppLockSettingsNotifier, AppLockSettings>
appLockSettingsProvider =
    NotifierProvider<AppLockSettingsNotifier, AppLockSettings>(
      AppLockSettingsNotifier.new,
    );

/// Immutable lock screen state.
class LockState {
  const LockState({
    this.locked = false,
    this.failedAttempts = 0,
    this.lockedUntil,
    this.consecutiveBiometricFailures = 0,
    this.backgroundedAt,
  });

  final bool locked;
  final int failedAttempts;
  final DateTime? lockedUntil;
  final int consecutiveBiometricFailures;
  final DateTime? backgroundedAt;

  LockState copyWith({
    bool? locked,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearLockedUntil = false,
    int? consecutiveBiometricFailures,
    DateTime? backgroundedAt,
    bool clearBackgroundedAt = false,
  }) {
    return LockState(
      locked: locked ?? this.locked,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: clearLockedUntil ? null : (lockedUntil ?? this.lockedUntil),
      consecutiveBiometricFailures:
          consecutiveBiometricFailures ?? this.consecutiveBiometricFailures,
      backgroundedAt: clearBackgroundedAt
          ? null
          : (backgroundedAt ?? this.backgroundedAt),
    );
  }
}

/// Manages lock/unlock transitions, failed PIN attempts, lockout, and lifecycle auto-lock.
class LockStateNotifier extends Notifier<LockState> {
  @override
  LockState build() => const LockState();

  DateTime _now() => ref.read(clockProvider)();

  Future<bool> unlockWithPin(String pin) async {
    final DateTime now = _now();
    if (remainingLockout(state.lockedUntil, now) > Duration.zero) {
      return false;
    }
    final bool ok = await ref.read(pinVaultProvider).verify(pin);
    if (ok) {
      state = const LockState();
      return true;
    }
    final int nextFailed = state.failedAttempts + 1;
    final Duration penalty = lockoutFor(nextFailed);
    state = state.copyWith(
      failedAttempts: nextFailed,
      lockedUntil: penalty > Duration.zero ? now.add(penalty) : null,
      clearLockedUntil: penalty == Duration.zero,
    );
    return false;
  }

  Future<bool> unlockWithBiometric({
    String reason = 'Unlock Doc Scanner',
  }) async {
    final bool ok = await ref.read(biometricProvider).authenticate(reason);
    if (ok) {
      state = const LockState();
      return true;
    }
    state = state.copyWith(
      consecutiveBiometricFailures: state.consecutiveBiometricFailures + 1,
    );
    return false;
  }

  void lockNow() {
    final AppLockSettings settings = ref.read(appLockSettingsProvider);
    if (!settings.enabled || !ref.read(pinVaultProvider).hasPin) return;
    ref.read(sessionUnlockedDocumentsProvider.notifier).clear();
    state = state.copyWith(locked: true, clearBackgroundedAt: true);
  }

  void onBackgrounded() {
    state = state.copyWith(backgroundedAt: _now());
  }

  void onResumed({bool firstLaunch = false}) {
    final AppLockSettings settings = ref.read(appLockSettingsProvider);
    if (!settings.enabled || !ref.read(pinVaultProvider).hasPin) {
      state = state.copyWith(clearBackgroundedAt: true);
      return;
    }
    final bool lock = shouldLock(
      timeout: settings.timeout,
      backgroundedAt: state.backgroundedAt,
      now: _now(),
      firstLaunch: firstLaunch,
    );
    if (lock) {
      ref.read(sessionUnlockedDocumentsProvider.notifier).clear();
    }
    state = state.copyWith(
      locked: state.locked || lock,
      clearBackgroundedAt: true,
    );
  }

  void resetAll() {
    state = const LockState();
  }
}

final NotifierProvider<LockStateNotifier, LockState> lockStateProvider =
    NotifierProvider<LockStateNotifier, LockState>(LockStateNotifier.new);

/// Document IDs temporarily unlocked in the current unlocked session.
class SessionUnlockedDocumentsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void unlock(String id) {
    state = <String>{...state, id};
  }

  void unlockAll(Iterable<String> ids) {
    state = <String>{...state, ...ids};
  }

  void clear() {
    if (state.isNotEmpty) {
      state = const <String>{};
    }
  }
}

final NotifierProvider<SessionUnlockedDocumentsNotifier, Set<String>>
sessionUnlockedDocumentsProvider =
    NotifierProvider<SessionUnlockedDocumentsNotifier, Set<String>>(
      SessionUnlockedDocumentsNotifier.new,
    );
