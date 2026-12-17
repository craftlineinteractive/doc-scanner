import 'package:drift/drift.dart';

import '../../utils/id_generator.dart';
import '../../utils/name_validator.dart';
import '../app_database.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';
import '../tables/folders_table.dart';

part 'folders_dao.g.dart';

/// Transactional data access for folder CRUD, item counts, soft-delete & restore.
@DriftAccessor(tables: <Type>[Folders, Documents])
class FoldersDao extends DatabaseAccessor<AppDatabase> with _$FoldersDaoMixin {
  FoldersDao(
    super.attachedDatabase, {
    ClockMs? clockMs,
    IdGenerator? idGenerator,
  }) : _clockMs = clockMs ?? attachedDatabase.defaultClockMs,
       _idGenerator = idGenerator ?? attachedDatabase.idGenerator;

  final ClockMs _clockMs;
  final IdGenerator _idGenerator;

  /// Creates an active folder, enforcing case-insensitive uniqueness in scope.
  Future<DbWriteResult<FolderRow>> create({
    required String name,
    required String colorKey,
    required String iconKey,
    int? nowMs,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a folder name');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Folder name too long');
    }
    final String key = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<FolderRow>>(() async {
      final FolderRow? clash = await _findActiveByKey(key);
      if (clash != null) {
        return const DbWriteResult.duplicateName();
      }
      final String id = _idGenerator.nextId();
      await into(folders).insert(
        FoldersCompanion.insert(
          id: id,
          name: trimmed,
          nameKey: key,
          colorKey: colorKey,
          iconKey: iconKey,
          createdAtMs: ts,
          modifiedAtMs: ts,
        ),
      );
      final FolderRow created = await (select(
        folders,
      )..where((Folders t) => t.id.equals(id))).getSingle();
      return DbWriteResult.ok(created);
    });
  }

  /// Renames an active folder, allowing idempotent rename to the same key.
  Future<DbWriteResult<FolderRow>> rename(
    String folderId,
    String newName, {
    int? nowMs,
  }) async {
    final String trimmed = newName.trim();
    if (trimmed.isEmpty) {
      return const DbWriteResult.invalidInput('Enter a folder name');
    }
    if (trimmed.length > kMaxDatabaseNameLength) {
      return const DbWriteResult.invalidInput('Folder name too long');
    }
    final String newKey = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<FolderRow>>(() async {
      final FolderRow? existing = await (select(folders)
            ..where(
              (Folders t) => t.id.equals(folderId) & t.deletedAtMs.isNull(),
            ))
          .getSingleOrNull();
      if (existing == null) {
        return const DbWriteResult.notFound();
      }
      if (newKey != existing.nameKey) {
        final FolderRow? clash = await _findActiveByKey(
          newKey,
          excludeId: folderId,
        );
        if (clash != null) {
          return const DbWriteResult.duplicateName();
        }
      }
      await (update(folders)..where((Folders t) => t.id.equals(folderId)))
          .write(
            FoldersCompanion(
              name: Value<String>(trimmed),
              nameKey: Value<String>(newKey),
              modifiedAtMs: Value<int>(ts),
            ),
          );
      final FolderRow updated = await (select(
        folders,
      )..where((Folders t) => t.id.equals(folderId))).getSingle();
      return DbWriteResult.ok(updated);
    });
  }

  /// Updates an active folder's [colorKey] and/or [iconKey].
  Future<FolderRow?> restyle(
    String folderId, {
    String? colorKey,
    String? iconKey,
    int? nowMs,
  }) async {
    final int ts = nowMs ?? _clockMs();
    final int changed = await (update(folders)
          ..where((Folders t) => t.id.equals(folderId) & t.deletedAtMs.isNull()))
        .write(
          FoldersCompanion(
            colorKey: colorKey != null
                ? Value<String>(colorKey)
                : const Value<String>.absent(),
            iconKey: iconKey != null
                ? Value<String>(iconKey)
                : const Value<String>.absent(),
            modifiedAtMs: Value<int>(ts),
          ),
        );
    if (changed == 0) return null;
    return getById(folderId);
  }

  /// Returns active folders ordered by creation timestamp, ties broken by ID.
  Future<List<FolderRow>> listActive() {
    return (select(folders)
          ..where((Folders t) => t.deletedAtMs.isNull())
          ..orderBy(<OrderingTerm Function(Folders)>[
            (Folders t) => OrderingTerm.asc(t.createdAtMs),
            (Folders t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  /// Fetches a folder row by [folderId] regardless of trash status.
  Future<FolderRow?> getById(String folderId) {
    return (select(
      folders,
    )..where((Folders t) => t.id.equals(folderId))).getSingleOrNull();
  }

  /// Returns active document counts keyed by `folderId` via one aggregate query.
  Future<Map<String, int>> itemCounts() async {
    final Expression<int> countCol = documents.id.count();
    final JoinedSelectStatement<HasResultSet, dynamic> query =
        selectOnly(documents)
          ..addColumns(<Expression<Object>>[documents.folderId, countCol])
          ..where(documents.deletedAtMs.isNull() & documents.folderId.isNotNull())
          ..groupBy(<Expression<Object>>[documents.folderId]);

    final List<TypedResult> rows = await query.get();
    final Map<String, int> counts = <String, int>{};
    for (final TypedResult row in rows) {
      final String? folderId = row.read(documents.folderId);
      final int? count = row.read(countCol);
      if (folderId != null && count != null) {
        counts[folderId] = count;
      }
    }
    return counts;
  }

  /// Soft-deletes [folderId] and all active documents inside it atomically.
  Future<int> softDelete(String folderId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<int>(() async {
      final int folderUpdated = await (update(folders)
            ..where(
              (Folders t) => t.id.equals(folderId) & t.deletedAtMs.isNull(),
            ))
          .write(
            FoldersCompanion(
              deletedAtMs: Value<int>(ts),
              modifiedAtMs: Value<int>(ts),
            ),
          );
      if (folderUpdated == 0) return 0;

      return (update(documents)
            ..where(
              (Documents t) =>
                  t.folderId.equals(folderId) & t.deletedAtMs.isNull(),
            ))
          .write(
            DocumentsCompanion(
              deletedAtMs: Value<int>(ts),
              deletedWithFolderId: Value<String>(folderId),
              modifiedAtMs: Value<int>(ts),
            ),
          );
    });
  }

  /// Restores a trashed folder and documents marked with `deletedWithFolderId`.
  Future<FolderRestoreOutcome> restore(String folderId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<FolderRestoreOutcome>(() async {
      final FolderRow? trashed = await (select(folders)
            ..where(
              (Folders t) => t.id.equals(folderId) & t.deletedAtMs.isNotNull(),
            ))
          .getSingleOrNull();
      if (trashed == null) {
        return const FolderRestoreNotFound();
      }

      final FolderRow? clash = await _findActiveByKey(trashed.nameKey);
      if (clash != null) {
        return FolderRestoreConflict(conflictingName: clash.name);
      }

      await (update(folders)..where((Folders t) => t.id.equals(folderId)))
          .write(
            FoldersCompanion(
              deletedAtMs: const Value<int?>(null),
              modifiedAtMs: Value<int>(ts),
            ),
          );

      final List<DocumentRow> docsToRestore = await (select(documents)
            ..where(
              (Documents t) =>
                  t.deletedWithFolderId.equals(folderId) &
                  t.deletedAtMs.isNotNull(),
            ))
          .get();

      if (docsToRestore.isNotEmpty) {
        await (update(documents)
              ..where(
                (Documents t) =>
                    t.deletedWithFolderId.equals(folderId) &
                    t.deletedAtMs.isNotNull(),
              ))
            .write(
              DocumentsCompanion(
                deletedAtMs: const Value<int?>(null),
                deletedWithFolderId: const Value<String?>(null),
                modifiedAtMs: Value<int>(ts),
              ),
            );
      }

      return FolderRestoreOk(
        restoredDocumentIds: docsToRestore.map((DocumentRow d) => d.id).toList(),
      );
    });
  }

  Future<FolderRow?> _findActiveByKey(String key, {String? excludeId}) {
    return (select(folders)
          ..where((Folders t) {
            Expression<bool> pred =
                t.deletedAtMs.isNull() & t.nameKey.equals(key);
            if (excludeId != null) {
              pred = pred & t.id.equals(excludeId).not();
            }
            return pred;
          })
          ..limit(1))
        .getSingleOrNull();
  }
}
