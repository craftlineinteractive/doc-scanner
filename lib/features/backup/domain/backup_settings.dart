/// Schedule options for simulated automatic Google Drive backups.
enum AutoBackupFrequency {
  daily,
  weekly,
  monthly,
  manualOnly;

  String get label => switch (this) {
    AutoBackupFrequency.daily => 'Daily',
    AutoBackupFrequency.weekly => 'Weekly',
    AutoBackupFrequency.monthly => 'Monthly',
    AutoBackupFrequency.manualOnly => 'Manual only',
  };
}

/// Immutable user preferences for Backup & Sync.
class BackupSettings {
  const BackupSettings({
    this.wifiOnly = true,
    this.frequency = AutoBackupFrequency.weekly,
  });

  final bool wifiOnly;
  final AutoBackupFrequency frequency;

  BackupSettings copyWith({bool? wifiOnly, AutoBackupFrequency? frequency}) {
    return BackupSettings(
      wifiOnly: wifiOnly ?? this.wifiOnly,
      frequency: frequency ?? this.frequency,
    );
  }
}
