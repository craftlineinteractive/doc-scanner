import 'backup_snapshot.dart';

/// Contract for Google Drive Backup & Sync operations.
///
/// In the logic phase, the real Google Drive implementation will use the hidden
/// app data folder scope (`drive.appdata`), with no Doc Scanner server storing
/// any document.
abstract interface class BackupRepository {
  /// Synchronous view of current snapshots in memory/cache.
  List<BackupSnapshot> snapshots({required bool hasBackedUp});

  /// Starts a simulated upload and returns the created snapshot metadata.
  Future<BackupSnapshot> startBackup();

  /// Lists available snapshots stored in Google Drive app data.
  Future<List<BackupSnapshot>> listSnapshots({required bool hasBackedUp});

  /// Restores documents from the snapshot identified by [snapshotId].
  Future<int> restore(String snapshotId);
}

/// Production empty [BackupRepository] starting with no cloud snapshots.
class InMemoryBackupRepository implements BackupRepository {
  const InMemoryBackupRepository();

  @override
  List<BackupSnapshot> snapshots({required bool hasBackedUp}) =>
      const <BackupSnapshot>[];

  @override
  Future<BackupSnapshot> startBackup() async {
    return const BackupSnapshot(
      id: 'snap_latest',
      deviceName: 'This device',
      dateLabel: 'Just now',
      sizeLabel: '0 B',
      documentCount: 0,
    );
  }

  @override
  Future<List<BackupSnapshot>> listSnapshots({required bool hasBackedUp}) async =>
      const <BackupSnapshot>[];

  @override
  Future<int> restore(String snapshotId) async => 0;
}
