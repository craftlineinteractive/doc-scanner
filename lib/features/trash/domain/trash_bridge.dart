import '../../home/domain/library_types.dart';
import 'trash_item.dart';

/// Persistent bridge connecting [TrashNotifier] to the SQLite database without
/// importing `data/` from `application/` or triggering F-013 hard-delete.
abstract class TrashBridge {
  bool get isPersistent;

  /// Reactive stream of visible top-level trashed items (folders + docs).
  Stream<List<TrashItem>> watchTrashedItems();

  /// Restores a single trashed folder or document.
  Future<LibraryRestoreResult> restoreItem(TrashItem item);

  /// Restores all supplied trashed items cleanly.
  Future<LibraryRestoreResult> restoreAll(List<TrashItem> items);

  /// Reverts a previous restore (`Undo` after restoring from Trash).
  Future<void> revertRestore({
    required List<String> restoredDocIds,
    required List<String> restoredFolderIds,
  });

  Future<void> dispose();
}
