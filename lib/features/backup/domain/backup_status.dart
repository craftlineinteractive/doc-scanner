/// Error categories for simulated Google Drive backup failures.
enum BackupErrorKind {
  driveFull,
  waitingForWifi,
  signInExpired,
  unknown;

  /// Human-readable banner title matching the backup error specification.
  String get message => switch (this) {
    BackupErrorKind.driveFull => 'Google Drive storage is full',
    BackupErrorKind.waitingForWifi => 'Waiting for Wi-Fi',
    BackupErrorKind.signInExpired => 'Sign-in expired',
    BackupErrorKind.unknown => 'Backup failed',
  };

  /// Primary action button label shown on the error banner.
  String get actionLabel => switch (this) {
    BackupErrorKind.driveFull => 'Manage storage',
    BackupErrorKind.waitingForWifi => 'Use mobile data',
    BackupErrorKind.signInExpired => 'Sign in again',
    BackupErrorKind.unknown => 'Try again',
  };

  /// Whether this error represents a recoverable pause rather than hard failure.
  bool get isWarning => this == BackupErrorKind.waitingForWifi;
}

/// Sealed-style state machine for the simulated Backup & Sync flow.
sealed class BackupState {
  const BackupState();
}

/// User is signed out of Google Drive; shows the sign-in gate.
final class BackupSignedOut extends BackupState {
  const BackupSignedOut();
}

/// User is signed in but has never run a backup yet.
final class BackupNeverBackedUp extends BackupState {
  const BackupNeverBackedUp({this.docCount = 42, this.sizeLabel = '420 MB'});

  final int docCount;
  final String sizeLabel;
}

/// Backup is actively uploading files.
final class BackupRunning extends BackupState {
  const BackupRunning({
    required this.progress,
    required this.done,
    required this.total,
    required this.overWifi,
  });

  final double progress;
  final int done;
  final int total;
  final bool overWifi;

  int get percent => (progress * 100).round().clamp(0, 100);
}

/// Backup upload was paused by the user.
final class BackupPaused extends BackupState {
  const BackupPaused({
    required this.done,
    required this.total,
    required this.overWifi,
  });

  final int done;
  final int total;
  final bool overWifi;

  double get progress => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);
}

/// Backup finished successfully and snapshots exist on Drive.
final class BackupComplete extends BackupState {
  const BackupComplete({
    this.lastBackupLabel = '',
    this.lastBackupAt,
    required this.docCount,
    required this.sizeLabel,
  });


  /// Shown only when [lastBackupAt] is unknown.
  final String lastBackupLabel;
  final DateTime? lastBackupAt;
  final int docCount;
  final String sizeLabel;
}

/// Backup stopped due to an error or Wi-Fi wait condition.
final class BackupError extends BackupState {
  const BackupError(
    this.kind, {
    this.docCount = 42,
    this.sizeLabel = '420 MB',
    this.hasCompletedBackup = false,
    this.lastBackupLabel = 'Never',
    this.lastBackupAt,
  });

  final BackupErrorKind kind;
  final int docCount;
  final String sizeLabel;
  final bool hasCompletedBackup;

  /// Shown only when [lastBackupAt] is unknown.
  final String lastBackupLabel;
  final DateTime? lastBackupAt;
}
