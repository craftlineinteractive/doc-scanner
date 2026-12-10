import '../domain/backup_snapshot.dart';

/// Mock Google Drive backup snapshots used when a backup exists.
const List<BackupSnapshot> mockBackupSnapshots = <BackupSnapshot>[
  BackupSnapshot(
    id: 'snap_pixel8_oct10',
    deviceName: 'Pixel 8',
    dateLabel: '10 Oct 2026, 10:42 AM',
    sizeLabel: '420 MB',
    documentCount: 42,
  ),
  BackupSnapshot(
    id: 'snap_pixel8_oct03',
    deviceName: 'Pixel 8',
    dateLabel: '3 Oct 2026, 9:15 AM',
    sizeLabel: '398 MB',
    documentCount: 40,
  ),
];
