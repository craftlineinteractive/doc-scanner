import '../../../core/constants/app_limits.dart';

/// Computes whole days remaining before automatic Trash purge (`0..30`).
int computeTrashDaysLeft(int deletedAtMs, int nowMs) {
  final int deltaMs = nowMs - deletedAtMs;
  final int elapsedDays = deltaMs <= 0
      ? 0
      : (deltaMs ~/ Duration.millisecondsPerDay);
  return (AppLimits.trashRetentionDays - elapsedDays).clamp(
    0,
    AppLimits.trashRetentionDays,
  );
}

/// Formats full and short relative deletion labels from [deletedAtMs] vs [nowMs].
(String fullLabel, String shortLabel) formatTrashDeletedLabels(
  int deletedAtMs,
  int nowMs,
) {
  final int deltaMs = nowMs - deletedAtMs;
  if (deltaMs <= 0) {
    return ('Deleted just now', 'Just now');
  }
  final Duration diff = Duration(milliseconds: deltaMs);
  if (diff.inMinutes < 1) {
    return ('Deleted just now', 'Just now');
  }
  if (diff.inHours < 1) {
    final int m = diff.inMinutes;
    return ('Deleted ${m}m ago', '${m}m ago');
  }
  if (diff.inDays < 1) {
    final int h = diff.inHours;
    return ('Deleted ${h}h ago', '${h}h ago');
  }
  if (diff.inDays == 1) {
    return ('Deleted yesterday', 'Yesterday');
  }
  final int d = diff.inDays;
  return ('Deleted $d days ago', '${d}d ago');
}
