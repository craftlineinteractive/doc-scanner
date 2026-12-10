/// Immutable metadata for a simulated Google Drive backup snapshot.
class BackupSnapshot {
  const BackupSnapshot({
    required this.id,
    required this.deviceName,
    required this.dateLabel,
    required this.sizeLabel,
    required this.documentCount,
  });

  final String id;
  final String deviceName;
  final String dateLabel;
  final String sizeLabel;
  final int documentCount;
}
