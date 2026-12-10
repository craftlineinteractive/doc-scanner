import 'backup_snapshot.dart';

/// Contract for Google Drive Backup & Sync operations.
///
/// In the logic phase, the real Google Drive implementation will use the hidden
/// app data folder scope (`drive.appdata`), with no Doc Scanner server storing
/// any document.
abstract interface class BackupRepository {
  /// Starts a simulated upload and returns the created snapshot metadata.
  Future<BackupSnapshot> startBackup();

  /// Lists available snapshots stored in Google Drive app data.
  Future<List<BackupSnapshot>> listSnapshots({required bool hasBackedUp});

  /// Restores documents from the snapshot identified by [snapshotId].
  Future<int> restore(String snapshotId);
}
