import 'package:drift/drift.dart';

import '../../storage/vault_layout.dart';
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
    String? id,
    required String name,
    required String colorKey,
    required String iconKey,
    String? parentId,
    int? nowMs,
  }) async {
    if (id != null && !VaultLayout.isValidHexId(id)) {
      return const DbWriteResult.invalidInput('Invalid folder id');
    }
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
      if (parentId != null && !await _isActive(parentId)) {
        return const DbWriteResult.notFound();
      }
      final FolderRow? clash = await _findActiveByKey(key, parentId);
      if (clash != null) {
        return const DbWriteResult.duplicateName();
      }
      final String folderId = id ?? _idGenerator.nextId();
      await into(folders).insert(
        FoldersCompanion.insert(
          id: folderId,
          name: trimmed,
          nameKey: key,
          colorKey: colorKey,
          iconKey: iconKey,
          createdAtMs: ts,
          modifiedAtMs: ts,
          parentId: Value<String?>(parentId),
        ),
      );
      final FolderRow created = await (select(
        folders,
      )..where((Folders t) => t.id.equals(folderId))).getSingle();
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
          existing.parentId,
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

  /// Atomically updates an active folder's name, color, and icon.
  Future<DbWriteResult<FolderRow>> updateStyle(
    String folderId, {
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
    final String newKey = normalizeNameKey(trimmed);
    final int ts = nowMs ?? _clockMs();

    return transaction<DbWriteResult<FolderRow>>(() async {
      final FolderRow? existing = await (select(folders)
            ..where(
              (Folders t) => t.id.equals(folderId) & t.deletedAtMs.isNull(),
            ))
          .getSingleOrNull();
      if (existing == null) return const DbWriteResult.notFound();
      if (newKey != existing.nameKey) {
        final FolderRow? clash = await _findActiveByKey(
          newKey,
          existing.parentId,
          excludeId: folderId,
        );
        if (clash != null) return const DbWriteResult.duplicateName();
      }
      await (update(folders)..where((Folders t) => t.id.equals(folderId)))
          .write(
            FoldersCompanion(
              name: Value<String>(trimmed),
              nameKey: Value<String>(newKey),
              colorKey: Value<String>(colorKey),
              iconKey: Value<String>(iconKey),
              modifiedAtMs: Value<int>(ts),
            ),
          );
      return DbWriteResult.ok((await getById(folderId))!);
    });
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

  /// Reactive stream matching [listActive].
  Stream<List<FolderRow>> watchActive() {
    return (select(folders)
          ..where((Folders t) => t.deletedAtMs.isNull())
          ..orderBy(<OrderingTerm Function(Folders)>[
            (Folders t) => OrderingTerm.asc(t.createdAtMs),
            (Folders t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  /// Fetches a folder row by [folderId] regardless of trash status.
  Future<FolderRow?> getById(String folderId) {
    return (select(
      folders,
    )..where((Folders t) => t.id.equals(folderId))).getSingleOrNull();
  }

  /// Returns active document counts keyed by `folderId` via one aggregate query.
  Future<Map<String, int>> itemCounts() async {
    final List<TypedResult> rows = await _itemCountsQuery().get();
    return _mapItemCounts(rows);
  }

  /// Reactive stream of active document counts keyed by `folderId`.
  Stream<Map<String, int>> watchItemCounts() {
    return _itemCountsQuery().watch().map(_mapItemCounts);
  }

  JoinedSelectStatement<HasResultSet, dynamic> _itemCountsQuery() {
    final Expression<int> countCol = documents.id.count();
    return selectOnly(documents)
      ..addColumns(<Expression<Object>>[documents.folderId, countCol])
      ..where(documents.deletedAtMs.isNull() & documents.folderId.isNotNull())
      ..groupBy(<Expression<Object>>[documents.folderId]);
  }

  Map<String, int> _mapItemCounts(List<TypedResult> rows) {
    final Expression<int> countCol = documents.id.count();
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

  /// Hard-deletes dev/test-seeded folders whose ID starts with an 8-char lowercase
  /// hex [hexPrefix] (never affects user folders with random 32-hex IDs).
  Future<int> deleteByPrefix(String hexPrefix) {
    if (!RegExp(r'^[0-9a-f]{8}$').hasMatch(hexPrefix)) {
      throw ArgumentError.value(
        hexPrefix,
        'hexPrefix',
        'Must be an 8-char lowercase hex prefix',
      );
    }
    return (delete(
      folders,
    )..where((Folders t) => t.id.like('$hexPrefix%'))).go();
  }

  /// Puts [folderId] into [parentId], or at the top. A folder never goes into
  /// itself or into a folder inside it.
  Future<DbWriteResult<FolderRow>> move(
    String folderId,
    String? parentId, {
    int? nowMs,
  }) => transaction<DbWriteResult<FolderRow>>(() async {
    final FolderRow? folder = await getById(folderId);
    if (folder == null || folder.deletedAtMs != null) {
      return const DbWriteResult.notFound();
    }
    if (folder.parentId == parentId) return DbWriteResult.ok(folder);
    if (parentId != null) {
      if (!await _isActive(parentId)) return const DbWriteResult.notFound();
      final List<FolderRow> inside = await _withFoldersInside(folderId);
      if (inside.any((FolderRow f) => f.id == parentId)) {
        return const DbWriteResult.invalidInput(
          'A folder cannot go into itself',
        );
      }
    }
    if (await _findActiveByKey(folder.nameKey, parentId) != null) {
      return const DbWriteResult.duplicateName();
    }
    await (update(folders)..where((Folders t) => t.id.equals(folderId))).write(
      FoldersCompanion(
        parentId: Value<String?>(parentId),
        modifiedAtMs: Value<int>(nowMs ?? _clockMs()),
      ),
    );
    return DbWriteResult.ok((await getById(folderId))!);
  });

  /// [folderId] and every active folder below it, at any depth.
  Future<List<FolderRow>> _withFoldersInside(String folderId) async {
    final List<FolderRow> active = await listActive();
    final Set<String> ids = <String>{folderId};
    bool grew = true;
    while (grew) {
      grew = false;
      for (final FolderRow f in active) {
        if (ids.contains(f.parentId) && ids.add(f.id)) grew = true;
      }
    }
    return active.where((FolderRow f) => ids.contains(f.id)).toList();
  }

  /// Moves [folderId] with everything in it, at any depth, to the Trash.
  /// Returns how many documents went.
  Future<int> softDelete(String folderId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<int>(() async {
      if (!await _isActive(folderId)) return 0;
      final List<String> ids = <String>[
        for (final FolderRow f in await _withFoldersInside(folderId)) f.id,
      ];
      final Value<int> now = Value<int>(ts);
      await (update(folders)..where((Folders t) => t.id.isIn(ids))).write(
        FoldersCompanion(
          deletedAtMs: now,
          modifiedAtMs: now,
          deletedWithFolderId: Value<String?>(folderId),
        ),
      );
      await (update(folders)..where((Folders t) => t.id.equals(folderId)))
          .write(
            const FoldersCompanion(deletedWithFolderId: Value<String?>(null)),
          );
      return (update(
        documents,
      )..where((Documents t) => t.folderId.isIn(ids) & t.deletedAtMs.isNull()))
          .write(
            DocumentsCompanion(
              deletedAtMs: now,
              deletedWithFolderId: Value<String>(folderId),
              modifiedAtMs: now,
            ),
          );
    });
  }

  /// Brings a trashed folder back with everything that went with it. It goes
  /// to the top when the folder it was in is not there any more.
  Future<FolderRestoreOutcome> restore(String folderId, {int? nowMs}) async {
    final int ts = nowMs ?? _clockMs();
    return transaction<FolderRestoreOutcome>(() async {
      final FolderRow? trashed = await getById(folderId);
      if (trashed == null || trashed.deletedAtMs == null) {
        return const FolderRestoreNotFound();
      }
      final String? old = trashed.parentId;
      final String? parent = old != null && await _isActive(old) ? old : null;
      final FolderRow? clash = await _findActiveByKey(trashed.nameKey, parent);
      if (clash != null) {
        return FolderRestoreConflict(conflictingName: clash.name);
      }

      const Value<int?> notDeleted = Value<int?>(null);
      const Value<String?> withNobody = Value<String?>(null);
      await (update(folders)..where((Folders t) => t.id.equals(folderId)))
          .write(
            FoldersCompanion(
              deletedAtMs: notDeleted,
              deletedWithFolderId: withNobody,
              parentId: Value<String?>(parent),
              modifiedAtMs: Value<int>(ts),
            ),
          );
      await (update(
        folders,
      )..where((Folders t) => t.deletedWithFolderId.equals(folderId))).write(
        const FoldersCompanion(
          deletedAtMs: notDeleted,
          deletedWithFolderId: withNobody,
        ),
      );
      final List<DocumentRow> docsToRestore =
          await (select(documents)..where(
                (Documents t) =>
                    t.deletedWithFolderId.equals(folderId) &
                    t.deletedAtMs.isNotNull(),
              ))
              .get();
      await (update(
        documents,
      )..where((Documents t) => t.deletedWithFolderId.equals(folderId))).write(
        DocumentsCompanion(
          deletedAtMs: notDeleted,
          deletedWithFolderId: withNobody,
          modifiedAtMs: Value<int>(ts),
        ),
      );
      return FolderRestoreOk(
        restoredDocumentIds: docsToRestore
            .map((DocumentRow d) => d.id)
            .toList(),
      );
    });
  }

  Future<bool> _isActive(String folderId) async {
    final FolderRow? row = await getById(folderId);
    return row != null && row.deletedAtMs == null;
  }

  /// Names are unique among the folders in one place.
  Future<FolderRow?> _findActiveByKey(
    String key,
    String? parentId, {
    String? excludeId,
  }) {
    return (select(folders)
          ..where((Folders t) {
            Expression<bool> pred =
                t.deletedAtMs.isNull() &
                t.nameKey.equals(key) &
                (parentId == null
                    ? t.parentId.isNull()
                    : t.parentId.equals(parentId));
            if (excludeId != null) {
              pred = pred & t.id.equals(excludeId).not();
            }
            return pred;
          })
          ..limit(1))
        .getSingleOrNull();
  }
}
