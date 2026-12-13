/// Returns lockout duration after [failedAttempts] consecutive wrong PINs.
Duration lockoutFor(int failedAttempts) {
  if (failedAttempts < 5) return Duration.zero;
  if (failedAttempts == 5) return const Duration(seconds: 30);
  if (failedAttempts == 6) return const Duration(minutes: 1);
  if (failedAttempts == 7) return const Duration(minutes: 5);
  return const Duration(minutes: 15);
}

/// Returns how many attempts remain before the 5-attempt lockout, or null once locked.
int? attemptsBeforeLockout(int failedAttempts) {
  if (failedAttempts >= 5) return null;
  return 5 - failedAttempts;
}

/// Returns remaining lockout time from [now] until [lockedUntil], or [Duration.zero].
Duration remainingLockout(DateTime? lockedUntil, DateTime now) {
  if (lockedUntil == null) return Duration.zero;
  if (!lockedUntil.isAfter(now)) return Duration.zero;
  return lockedUntil.difference(now);
}

/// Formats a lockout countdown as `M:SS` (e.g. `0:30`, `4:59`, `15:00`).
String formatCountdown(Duration duration) {
  final int totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final int minutes = totalSeconds ~/ 60;
  final int seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
