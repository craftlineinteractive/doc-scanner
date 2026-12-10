import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks first-run progression through onboarding, permissions, and sign-in.
/// In-memory only for the UI phase; persistence arrives in the logic phase.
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

/// Manages in-memory first-run completion flags using Riverpod 3.x Notifier.
class FirstRunNotifier extends Notifier<FirstRunState> {
  @override
  FirstRunState build() => const FirstRunState();

  void markOnboardingDone() {
    state = state.copyWith(onboardingDone: true);
  }

  void markPermissionsHandled() {
    state = state.copyWith(permissionsHandled: true);
  }

  void markSignInHandled() {
    state = state.copyWith(signInHandled: true);
  }

  void reset() {
    state = const FirstRunState();
  }
}

/// Global provider for first-run completion state.
final NotifierProvider<FirstRunNotifier, FirstRunState> firstRunProvider =
    NotifierProvider<FirstRunNotifier, FirstRunState>(FirstRunNotifier.new);
