import '../data/mock_backup_snapshots.dart';
import '../domain/backup_repository.dart';
import '../domain/backup_snapshot.dart';

/// In-memory mock [BackupRepository] returning fixture snapshots without
/// touching network or Google Drive APIs.
class MockBackupRepository implements BackupRepository {
  const MockBackupRepository();

  @override
  Future<BackupSnapshot> startBackup() async {
    return mockBackupSnapshots.first;
  }

  @override
  Future<List<BackupSnapshot>> listSnapshots({
    required bool hasBackedUp,
  }) async {
    if (!hasBackedUp) return const <BackupSnapshot>[];
    return mockBackupSnapshots;
  }

  @override
  Future<int> restore(String snapshotId) async {
    final BackupSnapshot snapshot = mockBackupSnapshots.firstWhere(
      (BackupSnapshot item) => item.id == snapshotId,
      orElse: () => mockBackupSnapshots.first,
    );
    return snapshot.documentCount;
  }
}
