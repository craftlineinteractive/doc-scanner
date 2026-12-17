import 'package:drift/drift.dart';

import '../../utils/name_validator.dart';
import '../database_models.dart';
import '../tables/documents_table.dart';

/// Chooses a unique `" (copy)"` / `" (copy N)"` title fitting [kMaxDatabaseNameLength].
String pickUniqueCopyTitle(String baseTitle, Set<String> usedKeys) {
  String fitTitle(String suffix) {
    final int maxBase = kMaxDatabaseNameLength - suffix.length;
    final String stem = baseTitle.length > maxBase
        ? baseTitle.substring(0, maxBase).trimRight()
        : baseTitle;
    return '$stem$suffix';
  }

  String candidate = fitTitle(' (copy)');
  int counter = 2;
  while (usedKeys.contains(normalizeNameKey(candidate))) {
    candidate = fitTitle(' (copy $counter)');
    counter++;
  }
  return candidate;
}

/// Evaluates folder scope equality (`folderId IS NULL` vs `folderId = ?`).
Expression<bool> folderScopePredicate(Documents t, String? folderId) =>
    folderId == null ? t.folderId.isNull() : t.folderId.equals(folderId);
