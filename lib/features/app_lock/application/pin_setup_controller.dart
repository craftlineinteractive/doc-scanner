import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/pin_rules.dart';
import 'app_lock_providers.dart';

enum PinSetupStep { create, confirm }

class PinSetupState {
  const PinSetupState({
    this.step = PinSetupStep.create,
    this.enteredDigits = '',
    this.firstEntry = '',
    this.mismatchCount = 0,
    this.error,
  });

  final PinSetupStep step;
  final String enteredDigits;
  final String firstEntry;
  final int mismatchCount;
  final String? error;

  bool get hasAnyInput =>
      enteredDigits.isNotEmpty || step == PinSetupStep.confirm;

  bool get canSubmit => enteredDigits.length >= 4;

  PinSetupState copyWith({
    PinSetupStep? step,
    String? enteredDigits,
    String? firstEntry,
    int? mismatchCount,
    String? error,
    bool clearError = false,
  }) {
    return PinSetupState(
      step: step ?? this.step,
      enteredDigits: enteredDigits ?? this.enteredDigits,
      firstEntry: firstEntry ?? this.firstEntry,
      mismatchCount: mismatchCount ?? this.mismatchCount,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Manages PIN creation & confirmation; clears all entered digits on dispose.
class PinSetupController extends Notifier<PinSetupState> {
  @override
  PinSetupState build() {
    ref.onDispose(() {
      state = const PinSetupState();
    });
    return const PinSetupState();
  }

  void appendDigit(String digit) {
    if (state.enteredDigits.length >= 6) return;
    state = state.copyWith(
      enteredDigits: '${state.enteredDigits}$digit',
      clearError: true,
    );
  }

  void backspace() {
    if (state.enteredDigits.isEmpty) return;
    state = state.copyWith(
      enteredDigits: state.enteredDigits.substring(
        0,
        state.enteredDigits.length - 1,
      ),
      clearError: true,
    );
  }

  /// Returns `true` when PIN setup completes and is saved in the vault.
  Future<bool> submit() async {
    if (state.step == PinSetupStep.create) {
      final PinValidationResult res = validatePin(state.enteredDigits);
      if (!res.isValid) {
        state = state.copyWith(enteredDigits: '', error: res.error);
        return false;
      }
      state = PinSetupState(
        step: PinSetupStep.confirm,
        firstEntry: state.enteredDigits,
      );
      return false;
    }

    if (constantTimeEquals(state.enteredDigits, state.firstEntry)) {
      final String chosen = state.enteredDigits;
      await ref.read(appLockSettingsProvider.notifier).enableWithPin(chosen);
      state = const PinSetupState();
      return true;
    }

    final int nextMismatches = state.mismatchCount + 1;
    if (nextMismatches >= 3) {
      state = const PinSetupState(
        step: PinSetupStep.create,
        error: "Let's start again",
      );
      return false;
    }

    state = state.copyWith(
      enteredDigits: '',
      mismatchCount: nextMismatches,
      error: "PINs don't match",
    );
    return false;
  }

  void reset() {
    state = const PinSetupState();
  }
}

final pinSetupProvider = NotifierProvider.autoDispose<PinSetupController, PinSetupState>(
  PinSetupController.new,
);
