import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';

/// Tracks first-run progression through onboarding, permissions, and sign-in.
class FirstRunState {
  const FirstRunState({
    this.onboardingDone = false,
    this.permissionsHandled = false,
    this.signInHandled = false,
  });

  final bool onboardingDone;
  final bool permissionsHandled;
  final bool signInHandled;

  FirstRunState copyWith({
    bool? onboardingDone,
    bool? permissionsHandled,
    bool? signInHandled,
  }) {
    return FirstRunState(
      onboardingDone: onboardingDone ?? this.onboardingDone,
      permissionsHandled: permissionsHandled ?? this.permissionsHandled,
      signInHandled: signInHandled ?? this.signInHandled,
    );
  }
}

/// Manages persistent first-run completion flags via [SettingsCoordinator].
class FirstRunNotifier extends Notifier<FirstRunState> {
  @override
  FirstRunState build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeFirstRunState();
  }

  void markOnboardingDone() {
    state = state.copyWith(onboardingDone: true);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.firstRunOnboardingDone,
          SettingsCodec.writeBool(true),
          debounce: Duration.zero,
        );
  }

  void markPermissionsHandled() {
    state = state.copyWith(permissionsHandled: true);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.firstRunPermissionsHandled,
          SettingsCodec.writeBool(true),
          debounce: Duration.zero,
        );
  }

  void markSignInHandled() {
    state = state.copyWith(signInHandled: true);
    ref
        .read(settingsCoordinatorProvider)
        .scheduleWrite(
          SettingKeys.firstRunSignInHandled,
          SettingsCodec.writeBool(true),
          debounce: Duration.zero,
        );
  }

  void reset() {
    state = const FirstRunState();
    ref.read(settingsCoordinatorProvider).scheduleBatch(<String, String>{
      SettingKeys.firstRunOnboardingDone: SettingsCodec.writeBool(false),
      SettingKeys.firstRunPermissionsHandled: SettingsCodec.writeBool(false),
      SettingKeys.firstRunSignInHandled: SettingsCodec.writeBool(false),
    }, debounce: Duration.zero);
  }
}

/// Global provider for first-run completion state.
final NotifierProvider<FirstRunNotifier, FirstRunState> firstRunProvider =
    NotifierProvider<FirstRunNotifier, FirstRunState>(FirstRunNotifier.new);
