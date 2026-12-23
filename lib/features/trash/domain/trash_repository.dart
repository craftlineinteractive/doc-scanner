import '../../../core/constants/app_limits.dart';
import '../../home/domain/library_types.dart';
import 'trash_item.dart';

/// Abstract contract for fetching trash items (kept stable for demo fixtures).
abstract class TrashRepository {
  List<TrashItem> getTrashItems();
}

/// Production empty [TrashRepository] starting with no trashed items.
class InMemoryTrashRepository implements TrashRepository {
  const InMemoryTrashRepository();

  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];
}

/// Outcome of an automatic or manual 30-day Trash purge run.
class TrashPurgeResult {
  const TrashPurgeResult({
    this.deletedFolders = 0,
    this.deletedDocuments = 0,
    this.deletedFiles = 0,
    this.vaultFailures = 0,
    this.remainingExpired = 0,
    this.skippedDueToClock = false,
  });

  final int deletedFolders;
  final int deletedDocuments;
  final int deletedFiles;
  final int vaultFailures;
  final int remainingExpired;
  final bool skippedDueToClock;

  bool get hasDeletedAnything => deletedFolders > 0 || deletedDocuments > 0;
}

/// Outcome of explicit permanent Trash deletion or Empty trash.
class TrashDeleteResult {
  const TrashDeleteResult.ok({
    this.deletedFolders = 0,
    this.deletedDocuments = 0,
    this.deletedFiles = 0,
    this.vaultFailures = 0,
  }) : refused = false;

  const TrashDeleteResult.refused()
    : deletedFolders = 0,
      deletedDocuments = 0,
      deletedFiles = 0,
      vaultFailures = 0,
      refused = true;

  final int deletedFolders;
  final int deletedDocuments;
  final int deletedFiles;
  final int vaultFailures;
  final bool refused;
}

/// Persistent Trash repository contract extending [TrashRepository].
abstract class PersistentTrashRepository extends TrashRepository {
  bool get isPersistent;

  Stream<List<TrashItem>> watchTrashedItems();

  Future<LibraryRestoreResult> restoreItem(TrashItem item);

  Future<LibraryRestoreResult> restoreAll(List<TrashItem> items);

  Future<void> revertRestore({
    required List<String> restoredDocIds,
    required List<String> restoredFolderIds,
  });

  Future<TrashDeleteResult> hardDeleteItems(List<TrashItem> items);

  Future<TrashDeleteResult> emptyTrash();

  Future<TrashPurgeResult> purgeExpiredBatch({
    required int nowMs,
    int retentionDays = AppLimits.trashRetentionDays,
    int batchSize = 100,
  });

  Future<int> countExpired(
    int nowMs, {
    int retentionDays = AppLimits.trashRetentionDays,
  });

  Future<int> maxKnownTimestampMs();

  Future<void> dispose();
}
