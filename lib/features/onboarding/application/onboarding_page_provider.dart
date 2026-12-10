import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Manages the active onboarding carousel page index (0..2).
class OnboardingPageNotifier extends Notifier<int> {
  static const int totalPages = 3;

  @override
  int build() => 0;

  void setPage(int index) {
    final int clamped = index.clamp(0, totalPages - 1);
    if (state != clamped) {
      state = clamped;
    }
  }

  void nextPage() {
    if (state < totalPages - 1) {
      state = state + 1;
    }
  }

  void previousPage() {
    if (state > 0) {
      state = state - 1;
    }
  }

  void reset() {
    state = 0;
  }
}

/// Provider exposing the active 0-based onboarding page index.
final NotifierProvider<OnboardingPageNotifier, int> onboardingPageProvider =
    NotifierProvider<OnboardingPageNotifier, int>(OnboardingPageNotifier.new);
