import '../../../core/constants/app_limits.dart';

/// Automatic 30-day Trash purge policy constants and pure predicates.
abstract final class TrashPurgePolicy {
  static const int maxDocumentsPerRun = 100;
  static const int batchSize = 25;
  static const Duration resumeCooldown = Duration(hours: 6);
  static const Duration triggerDedupWindow = Duration(seconds: 60);

  /// Safe backward-clock guard: if the device clock is earlier than the largest
  /// timestamp stored in SQLite, skip auto-purge rather than falsely expiring
  /// items (the full fix uses a monotonic clock in F-042).
  static bool isClockBehind({
    required int nowMs,
    required int maxKnownTimestampMs,
  }) {
    return maxKnownTimestampMs > 0 && nowMs < maxKnownTimestampMs;
  }

  /// True strictly when `nowMs - deletedAtMs >= retentionDays * 86,400,000 ms`.
  /// Items deleted at a timestamp in the future (`deletedAtMs > nowMs`) never
  /// count as expired.
  static bool isExpired({
    required int? deletedAtMs,
    required int nowMs,
    int retentionDays = AppLimits.trashRetentionDays,
  }) {
    if (deletedAtMs == null || deletedAtMs > nowMs) return false;
    return nowMs - deletedAtMs >= retentionDays * Duration.millisecondsPerDay;
  }

  /// Returns true when another foreground-resume purge ran within [cooldown].
  static bool shouldSkipResume({
    required int nowMs,
    required int? lastResumeMs,
    Duration cooldown = resumeCooldown,
  }) {
    if (lastResumeMs == null) return false;
    return nowMs - lastResumeMs < cooldown.inMilliseconds;
  }

  /// De-duplicates rapid triggers (e.g. repeated Trash screen opens) within
  /// [dedupWindow] or while a purge is already active.
  static bool shouldSkipTrigger({
    required bool isRunning,
    required int nowMs,
    required int? lastStartedMs,
    Duration dedupWindow = triggerDedupWindow,
  }) {
    if (isRunning) return true;
    if (lastStartedMs == null) return false;
    return nowMs - lastStartedMs < dedupWindow.inMilliseconds;
  }
}
