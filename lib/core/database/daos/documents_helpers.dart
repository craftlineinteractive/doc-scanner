import 'package:drift/drift.dart';

import '../../errors/app_failure.dart';
import '../../storage/vault_layout.dart';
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

/// Returns `true` when page relative paths match the strict v1 [VaultLayout].
bool isValidPageRelPaths({
  String? originalRelPath,
  String? processedRelPath,
  String? thumbRelPath,
}) {
  if (originalRelPath != null) {
    final VaultPath? parsed = VaultLayout.parse(originalRelPath);
    if (parsed == null || parsed.kind != VaultPathKind.pageOriginal) {
      return false;
    }
  }
  if (processedRelPath != null) {
    final VaultPath? parsed = VaultLayout.parse(processedRelPath);
    if (parsed == null || parsed.kind != VaultPathKind.pageProcessed) {
      return false;
    }
  }
  if (thumbRelPath != null) {
    final VaultPath? parsed = VaultLayout.parse(thumbRelPath);
    if (parsed == null || parsed.kind != VaultPathKind.pageThumb) {
      return false;
    }
  }
  return true;
}

/// Validates page relative paths and throws [AppException] ([InvalidDataFailure])
/// on any non-vault or hostile path.
void assertValidPageRelPaths({
  String? originalRelPath,
  String? processedRelPath,
  String? thumbRelPath,
}) {
  if (!isValidPageRelPaths(
    originalRelPath: originalRelPath,
    processedRelPath: processedRelPath,
    thumbRelPath: thumbRelPath,
  )) {
    throw const AppException(AppFailure.invalidData());
  }
}
