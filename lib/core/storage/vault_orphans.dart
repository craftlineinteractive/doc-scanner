import 'vault_layout.dart';

/// Default grace period before unreferenced page files become orphans (1 hour).
const int kDefaultOrphanGraceMs = 3600000;

/// Metadata for a file observed on disk inside `vault/` (POSIX `relPath`).
class DiskFile {
  const DiskFile({
    required this.relPath,
    required this.sizeBytes,
    required this.modifiedAtMs,
  });

  final String relPath;
  final int sizeBytes;
  final int modifiedAtMs;
}

/// Pure orphan filter over [onDisk] files under `docs/` and `thumbs/`.
///
/// Never marks files referenced by [referenced] (which includes trashed docs),
/// files younger than [graceMs], non-page files, or unknown paths as orphans.
List<DiskFile> computeOrphans(
  List<DiskFile> onDisk,
  Set<String> referenced,
  int nowMs, {
  int graceMs = kDefaultOrphanGraceMs,
}) {
  final List<DiskFile> orphans = <DiskFile>[];
  for (final DiskFile file in onDisk) {
    final VaultPath? parsed = VaultLayout.parse(file.relPath);
    if (parsed == null || !parsed.isPageFile) {
      continue;
    }
    if (referenced.contains(parsed.relPath)) {
      continue;
    }
    final int ageMs = nowMs - file.modifiedAtMs;
    if (ageMs >= graceMs) {
      orphans.add(file);
    }
  }
  return orphans;
}

/// Pure detection of database-referenced paths missing from [onDiskPaths].
///
/// Detection only: callers must never delete or mutate DB rows from this list.
List<String> findDangling(
  Set<String> referenced,
  Set<String> onDiskPaths,
) {
  final List<String> missing = <String>[];
  for (final String rel in referenced) {
    if (!onDiskPaths.contains(rel)) {
      missing.add(rel);
    }
  }
  missing.sort();
  return missing;
}
