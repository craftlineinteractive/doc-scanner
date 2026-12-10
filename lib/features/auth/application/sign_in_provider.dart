import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_durations.dart';
import '../../drawer/application/drawer_providers.dart';
import '../../onboarding/application/first_run_provider.dart';

/// UI states for the mock Google sign-in screen.
enum SignInUiState { idle, loading, error }

/// Manages simulated Google Drive sign-in transitions without network calls.
class SignInNotifier extends Notifier<SignInUiState> {
  static const Duration _extraMockDelay = Duration(milliseconds: 250);

  @override
  SignInUiState build() => SignInUiState.idle;

  /// Simulates sign-in with a short mock delay, sets the mock signed-in user,
  /// marks first-run sign-in handled, and returns whether it completed mounted.
  Future<bool> signIn() async {
    if (state == SignInUiState.loading) return false;
    state = SignInUiState.loading;

    await Future<void>.delayed(AppDurations.slow + _extraMockDelay);
    if (!ref.mounted) return false;

    ref.read(drawerUserProvider.notifier).signIn();
    ref.read(firstRunProvider.notifier).markSignInHandled();
    state = SignInUiState.idle;
    return true;
  }

  /// Marks sign-in handled while leaving the user signed out.
  void skip() {
    ref.read(drawerUserProvider.notifier).signOut();
    ref.read(firstRunProvider.notifier).markSignInHandled();
    state = SignInUiState.idle;
  }

  void setLoading() => state = SignInUiState.loading;
  void setError() => state = SignInUiState.error;
  void reset() => state = SignInUiState.idle;
}

/// Provider exposing the active [SignInUiState].
final NotifierProvider<SignInNotifier, SignInUiState> signInProvider =
    NotifierProvider<SignInNotifier, SignInUiState>(SignInNotifier.new);
