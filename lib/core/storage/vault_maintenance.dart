import 'dart:io';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import 'app_directories.dart';
import 'vault.dart';
import 'vault_file_ops.dart';
import 'vault_layout.dart';
import 'vault_maintenance_models.dart';
import 'vault_orphans.dart';

export 'vault_maintenance_models.dart';

/// Safe background maintenance operations on the vault and OS cache directory.
class VaultMaintenance {
  VaultMaintenance({
    required AppDirectories directories,
    required this._vault,
    ReferencedPathsSource referencedPathsSource =
        const EmptyReferencedPathsSource(),
    VaultFileOps fileOps = const RealFileOps(),
    int Function()? clockMs,
  }) : _dirs = directories,
       _referencedSource = referencedPathsSource,
       _ops = fileOps,
       _clockMs = clockMs ?? _defaultClockMs;

  static int _defaultClockMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

  final AppDirectories _dirs;
  final Vault _vault;
  final ReferencedPathsSource _referencedSource;
  final VaultFileOps _ops;
  final int Function() _clockMs;

  /// Deletes entries inside `vault/tmp` with age `>= maxAgeMs` (default 24h).
  /// Never throws; logs counts only.
  Future<TempCleanupReport> cleanStaleTemp({
    DateTime? now,
    int maxAgeMs = kDefaultStaleTempMaxAgeMs,
  }) async {
    final int nowMs = now?.toUtc().millisecondsSinceEpoch ?? _clockMs();
    int deleted = 0;
    int failed = 0;
    try {
      final List<VaultListedFile> tmpFiles = await _vault.listAreaFiles(
        kVaultTmpDir,
      );
      for (final VaultListedFile f in tmpFiles) {
        if ((nowMs - f.modifiedAtMs) >= maxAgeMs) {
          try {
            await _ops.deleteFile(_dirs.resolveVaultFile(f.relPath));
            deleted++;
          } catch (_) {
            failed++;
          }
        }
      }
    } catch (_) {
      failed++;
    }
    if (deleted > 0 || failed > 0) {
      AppLogger.instance.i('Vault temp cleanup complete', <String, Object?>{
        'deleted': deleted,
        'failed': failed,
      });
    }
    return TempCleanupReport(deleted: deleted, failed: failed);
  }

  /// Deletes CONTENTS of `_dirs.cacheDir` (preserving the directory itself).
  Future<CacheClearReport> clearCache() async {
    int deletedBytes = 0;
    int deletedFiles = 0;
    int failedFiles = 0;
    try {
      final Directory cache = _dirs.cacheDir;
      if (!await cache.exists()) {
        return const CacheClearReport(
          deletedBytes: 0,
          deletedFiles: 0,
          failedFiles: 0,
          succeeded: true,
        );
      }

      Future<void> clearDir(Directory dir, {required bool deleteDir}) async {
        await for (final FileSystemEntity entity in dir.list(
          recursive: false,
          followLinks: false,
        )) {
          final FileSystemEntityType type = await FileSystemEntity.type(
            entity.path,
            followLinks: false,
          );
          if (type == FileSystemEntityType.link) continue;
          if (type == FileSystemEntityType.directory && entity is Directory) {
            await clearDir(entity, deleteDir: true);
          } else if (type == FileSystemEntityType.file && entity is File) {
            try {
              final int len = await entity.length();
              await entity.delete();
              deletedBytes += len;
              deletedFiles++;
            } catch (_) {
              failedFiles++;
            }
          }
        }
        if (deleteDir) {
          try {
            await _ops.deleteDirIfEmpty(dir);
          } catch (_) {
            failedFiles++;
          }
        }
      }

      await clearDir(cache, deleteDir: false);
    } catch (error, stackTrace) {
      final AppFailure failure = failureFromError(error, stackTrace);
      AppLogger.instance.w('Cache clear failed', <String, Object?>{
        'failure': userMessage(failure).code,
      });
      return const CacheClearReport(
        deletedBytes: 0,
        deletedFiles: 0,
        failedFiles: 1,
        succeeded: false,
      );
    }

    return CacheClearReport(
      deletedBytes: deletedBytes,
      deletedFiles: deletedFiles,
      failedFiles: failedFiles,
      succeeded: failedFiles == 0,
    );
  }

  /// Scans `docs/` and `thumbs/` for unreferenced files older than [graceMs].
  Future<SweepReport> sweepOrphans({
    SweepMode mode = SweepMode.dryRun,
    bool allowLarge = false,
    int graceMs = kDefaultOrphanGraceMs,
    int suspiciousThreshold = kSuspiciousEmptyRefThreshold,
    int maxDeleteCount = kDefaultSweepDeleteCap,
  }) async {
    final int scanNowMs = _clockMs();
    final List<VaultListedFile> rawListed = <VaultListedFile>[
      ...await _vault.listAreaFiles(kVaultDocsDir),
      ...await _vault.listAreaFiles(kVaultThumbsDir),
    ];

    final List<DiskFile> onDisk = rawListed
        .map(
          (VaultListedFile f) => DiskFile(
            relPath: f.relPath,
            sizeBytes: f.sizeBytes,
            modifiedAtMs: f.modifiedAtMs,
          ),
        )
        .toList();
    final Set<String> onDiskPaths =
        onDisk.map((DiskFile d) => d.relPath).toSet();
    final Set<String> referenced =
        await _referencedSource.allReferencedRelPaths();

    final List<DiskFile> orphans = computeOrphans(
      onDisk,
      referenced,
      scanNowMs,
      graceMs: graceMs,
    );
    final int orphanBytes = orphans.fold<int>(
      0,
      (int sum, DiskFile f) => sum + f.sizeBytes,
    );
    final int danglingCount = findDangling(referenced, onDiskPaths).length;

    SweepReport buildSummary(
      SweepStatus status, {
      int deletedCount = 0,
      int deletedBytes = 0,
      int skippedRaceCount = 0,
      int failedCount = 0,
    }) => SweepReport(
      status: status,
      orphanCount: orphans.length,
      orphanBytes: orphanBytes,
      deletedCount: deletedCount,
      deletedBytes: deletedBytes,
      skippedRaceCount: skippedRaceCount,
      failedCount: failedCount,
      danglingCount: danglingCount,
    );

    if (mode == SweepMode.dryRun) return buildSummary(SweepStatus.completed);

    if (referenced.isEmpty && onDisk.length >= suspiciousThreshold) {
      AppLogger.instance.w(
        'Orphan sweep aborted by suspicious empty-ref guard',
        <String, Object?>{'onDiskCount': onDisk.length},
      );
      return buildSummary(SweepStatus.suspicious);
    }

    if (!allowLarge && orphans.length > maxDeleteCount) {
      AppLogger.instance.w('Orphan sweep stopped by batch cap', <String, Object?>{
        'orphanCount': orphans.length,
        'cap': maxDeleteCount,
      });
      return buildSummary(SweepStatus.capped);
    }

    int deletedCount = 0;
    int deletedBytes = 0;
    int skippedRaceCount = 0;
    int failedCount = 0;

    for (final DiskFile candidate in orphans) {
      final VaultPath? parsed = VaultLayout.parse(candidate.relPath);
      if (parsed == null || !parsed.isPageFile) continue;
      if (referenced.contains(parsed.relPath)) continue;

      final VaultFileStat? fresh = await _ops.statFile(
        _dirs.resolveVaultFile(parsed.relPath),
      );
      if (fresh == null || (_clockMs() - fresh.modifiedAtMs) < graceMs) {
        skippedRaceCount++;
        continue;
      }
      try {
        if (await _vault.delete(parsed.relPath)) {
          deletedCount++;
          deletedBytes += fresh.sizeBytes;
        }
      } catch (_) {
        failedCount++;
      }
    }

    return buildSummary(
      SweepStatus.completed,
      deletedCount: deletedCount,
      deletedBytes: deletedBytes,
      skippedRaceCount: skippedRaceCount,
      failedCount: failedCount,
    );
  }
}
