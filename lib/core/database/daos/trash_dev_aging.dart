import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../app_database.dart';

/// Development-only helper for aging trashed items backwards so 30-day purge
/// behaviour can be exercised cleanly on debug/dev builds.
abstract final class DevTrashAging {
  /// Subtracts [days] (`days * 86,400,000 ms`) from `deletedAtMs` on all trashed
  /// folders and documents. Throws immediately in release builds.
  static Future<int> ageTrashForDev(
    AppDatabase db, {
    required int days,
  }) async {
    if (kReleaseMode) {
      throw StateError('ageTrashForDev is disabled in release builds');
    }
    if (days <= 0) return 0;
    final int deltaMs = days * Duration.millisecondsPerDay;
    return db.transaction<int>(() async {
      final int updatedDocs = await db.customUpdate(
        'UPDATE documents SET deleted_at_ms = deleted_at_ms - ? WHERE deleted_at_ms IS NOT NULL',
        variables: <Variable<Object>>[Variable<int>(deltaMs)],
        updates: <TableInfo<Table, Object?>>{db.documents},
        updateKind: UpdateKind.update,
      );
      final int updatedFolders = await db.customUpdate(
        'UPDATE folders SET deleted_at_ms = deleted_at_ms - ? WHERE deleted_at_ms IS NOT NULL',
        variables: <Variable<Object>>[Variable<int>(deltaMs)],
        updates: <TableInfo<Table, Object?>>{db.folders},
        updateKind: UpdateKind.update,
      );
      return updatedDocs + updatedFolders;
    });
  }
}
