/// Abstraction supplying all vault-relative paths referenced by DB rows
/// (including soft-deleted documents in Trash).
abstract class ReferencedPathsSource {
  Future<Set<String>> allReferencedRelPaths();
}

/// Empty fallback [ReferencedPathsSource] when database wiring is absent.
class EmptyReferencedPathsSource implements ReferencedPathsSource {
  const EmptyReferencedPathsSource();

  @override
  Future<Set<String>> allReferencedRelPaths() async => const <String>{};
}

enum SweepMode { dryRun, delete }

enum SweepStatus { completed, suspicious, capped }

const int kSuspiciousEmptyRefThreshold = 20;
const int kDefaultSweepDeleteCap = 200;
const int kDefaultStaleTempMaxAgeMs = 24 * 60 * 60 * 1000;

/// Count-only outcome of `VaultMaintenance.cleanStaleTemp`.
class TempCleanupReport {
  const TempCleanupReport({required this.deleted, required this.failed});
  final int deleted;
  final int failed;
}

/// Count-only outcome of `VaultMaintenance.clearCache`.
class CacheClearReport {
  const CacheClearReport({
    required this.deletedBytes,
    required this.deletedFiles,
    required this.failedFiles,
    required this.succeeded,
  });

  final int deletedBytes;
  final int deletedFiles;
  final int failedFiles;
  final bool succeeded;
}

/// Count- and byte-only summary of `VaultMaintenance.sweepOrphans`.
class SweepReport {
  const SweepReport({
    required this.status,
    required this.orphanCount,
    required this.orphanBytes,
    required this.deletedCount,
    required this.deletedBytes,
    required this.skippedRaceCount,
    required this.failedCount,
    required this.danglingCount,
  });

  final SweepStatus status;
  final int orphanCount;
  final int orphanBytes;
  final int deletedCount;
  final int deletedBytes;
  final int skippedRaceCount;
  final int failedCount;
  final int danglingCount;
}
