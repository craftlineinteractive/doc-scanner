import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../drawer/application/drawer_providers.dart';
import '../../drawer/domain/drawer_user.dart';
import '../../export/application/export_options_provider.dart';
import '../domain/account_rules.dart';

final accountRepositoryProvider = Provider<AccountRepository>((Ref ref) {
  return const MockAccountRepository();
});

final accountUserProvider = Provider<AccountUser?>((Ref ref) {
  final DrawerUser? user = ref.watch(drawerUserProvider);
  if (user == null) return null;
  final bool isPro = ref.watch(isPremiumProvider);
  return AccountUser(
    name: user.name,
    email: user.email,
    plan: isPro ? AccountPlan.pro : AccountPlan.free,
  );
});

/// Injectable step duration for tests (default 450 ms per step).
final deleteStepDurationProvider = Provider<Duration>((Ref ref) {
  return const Duration(milliseconds: 450);
});

/// Optional step index (0-based) to force a simulated failure in tests/gallery.
final deleteFailAtStepProvider = Provider<int?>((Ref ref) => null);

enum DeleteAccountPhase { idle, running, failed, done }

class DeleteAccountState {
  const DeleteAccountState({
    this.phase = DeleteAccountPhase.idle,
    this.stepIndex = 0,
    this.steps = const <String>[],
    this.failureReason,
    this.options = const DeleteAccountOptions(),
  });

  final DeleteAccountPhase phase;
  final int stepIndex;
  final List<String> steps;
  final String? failureReason;
  final DeleteAccountOptions options;

  DeleteAccountState copyWith({
    DeleteAccountPhase? phase,
    int? stepIndex,
    List<String>? steps,
    String? failureReason,
    bool clearFailure = false,
    DeleteAccountOptions? options,
  }) {
    return DeleteAccountState(
      phase: phase ?? this.phase,
      stepIndex: stepIndex ?? this.stepIndex,
      steps: steps ?? this.steps,
      failureReason: clearFailure
          ? null
          : (failureReason ?? this.failureReason),
      options: options ?? this.options,
    );
  }
}

class DeleteAccountController extends Notifier<DeleteAccountState> {
  Timer? _timer;

  @override
  DeleteAccountState build() {
    ref.onDispose(_cancelTimer);
    return const DeleteAccountState();
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void startDeletion(DeleteAccountOptions options) {
    _cancelTimer();
    final List<String> steps = buildDeletionSteps(options);
    state = DeleteAccountState(
      phase: DeleteAccountPhase.running,
      stepIndex: 0,
      steps: steps,
      options: options,
    );
    _scheduleNextStep(failOverrideAllowed: true);
  }

  void retry() {
    if (state.phase != DeleteAccountPhase.failed) return;
    _cancelTimer();
    state = state.copyWith(
      phase: DeleteAccountPhase.running,
      clearFailure: true,
    );
    _scheduleNextStep(failOverrideAllowed: false);
  }

  void _scheduleNextStep({required bool failOverrideAllowed}) {
    final Duration stepDuration = ref.read(deleteStepDurationProvider);
    _timer = Timer(stepDuration, () async {
      final int? failAt = failOverrideAllowed
          ? ref.read(deleteFailAtStepProvider)
          : null;
      if (failAt != null && state.stepIndex == failAt) {
        state = state.copyWith(
          phase: DeleteAccountPhase.failed,
          failureReason: 'Could not reach account server. Please try again.',
        );
        return;
      }

      final int nextIndex = state.stepIndex + 1;
      if (nextIndex < state.steps.length) {
        state = state.copyWith(stepIndex: nextIndex);
        _scheduleNextStep(failOverrideAllowed: failOverrideAllowed);
      } else {
        await ref
            .read(accountRepositoryProvider)
            .deleteAccount(state.options);
        ref.read(drawerUserProvider.notifier).signOut();
        ref.read(isPremiumProvider.notifier).setPremium(false);
        state = state.copyWith(
          phase: DeleteAccountPhase.done,
          stepIndex: state.steps.length,
        );
      }
    });
  }

  void reset() {
    _cancelTimer();
    state = const DeleteAccountState();
  }
}

final deleteAccountControllerProvider =
    NotifierProvider<DeleteAccountController, DeleteAccountState>(
      DeleteAccountController.new,
    );
