import 'dart:io';
import 'dart:isolate';

import 'app_directories.dart';
import 'vault_layout.dart';

const List<String> _kVaultStatAreas = <String>[
  kVaultDocsDir,
  kVaultThumbsDir,
  kVaultTmpDir,
  kVaultExportsDir,
  kVaultBackupsDir,
];

/// Byte & file-count metrics for a single vault directory area.
class VaultAreaStats {
  const VaultAreaStats({required this.bytes, required this.fileCount});

  final int bytes;
  final int fileCount;
}

/// Snapshot produced by [VaultStats.measure] in a background isolate.
class VaultStatsReport {
  const VaultStatsReport({
    required this.areas,
    required this.cacheBytes,
    required this.cacheFileCount,
    required this.isPartial,
    required this.workerIsolateName,
  });

  final Map<String, VaultAreaStats> areas;
  final int cacheBytes;
  final int cacheFileCount;
  final bool isPartial;
  final String? workerIsolateName;

  int get totalVaultBytes => areas.values.fold<int>(
    0,
    (int sum, VaultAreaStats s) => sum + s.bytes,
  );

  int get totalVaultFiles => areas.values.fold<int>(
    0,
    (int sum, VaultAreaStats s) => sum + s.fileCount,
  );
}

/// Walks the private vault and OS cache directories off the main isolate
/// without following symlinks and bounded by a time budget.
class VaultStats {
  const VaultStats._();

  static const Duration defaultTimeBudget = Duration(seconds: 5);

  /// Measures every vault area and cache directory inside [Isolate.run].
  ///
  /// [sendableClockMs] is an optional top-level/static clock function (must be
  /// isolate-sendable) used to test the [timeBudget] cutoff deterministically.
  static Future<VaultStatsReport> measure(
    AppDirectories dirs, {
    Duration timeBudget = defaultTimeBudget,
    int Function()? sendableClockMs,
  }) {
    final String vaultRootPath = dirs.vaultDir.path;
    final String cacheRootPath = dirs.cacheDir.path;
    final int budgetMs = timeBudget.inMilliseconds;

    return Isolate.run<VaultStatsReport>(() {
      int nowMs() =>
          sendableClockMs?.call() ??
          DateTime.now().toUtc().millisecondsSinceEpoch;
      final int startMs = nowMs();
      bool partial = false;

      bool expired() {
        if ((nowMs() - startMs) >= budgetMs) {
          partial = true;
          return true;
        }
        return false;
      }

      ({int bytes, int files}) walkSync(Directory dir) {
        final FileSystemEntityType rootType = FileSystemEntity.typeSync(
          dir.path,
          followLinks: false,
        );
        if (rootType != FileSystemEntityType.directory) {
          return (bytes: 0, files: 0);
        }

        int totalBytes = 0;
        int totalFiles = 0;
        final List<Directory> stack = <Directory>[dir];

        while (stack.isNotEmpty) {
          if (expired()) break;
          final Directory current = stack.removeLast();
          final List<FileSystemEntity> children;
          try {
            children = current.listSync(recursive: false, followLinks: false);
          } catch (_) {
            partial = true;
            continue;
          }

          for (final FileSystemEntity entity in children) {
            if (expired()) break;
            final FileSystemEntityType kind = FileSystemEntity.typeSync(
              entity.path,
              followLinks: false,
            );
            if (kind == FileSystemEntityType.link) continue;
            if (kind == FileSystemEntityType.directory && entity is Directory) {
              stack.add(entity);
            } else if (kind == FileSystemEntityType.file && entity is File) {
              try {
                totalBytes += entity.lengthSync();
                totalFiles++;
              } catch (_) {
                partial = true;
              }
            }
          }
        }
        return (bytes: totalBytes, files: totalFiles);
      }

      final Map<String, VaultAreaStats> areas = <String, VaultAreaStats>{};
      for (final String area in _kVaultStatAreas) {
        if (partial) {
          areas[area] = const VaultAreaStats(bytes: 0, fileCount: 0);
          continue;
        }
        final Directory areaDir = Directory(
          '$vaultRootPath${Platform.pathSeparator}$area',
        );
        final ({int bytes, int files}) res = walkSync(areaDir);
        areas[area] = VaultAreaStats(bytes: res.bytes, fileCount: res.files);
      }

      int cacheBytes = 0;
      int cacheFiles = 0;
      if (!partial) {
        final ({int bytes, int files}) cacheRes = walkSync(
          Directory(cacheRootPath),
        );
        cacheBytes = cacheRes.bytes;
        cacheFiles = cacheRes.files;
      }

      return VaultStatsReport(
        areas: Map<String, VaultAreaStats>.unmodifiable(areas),
        cacheBytes: cacheBytes,
        cacheFileCount: cacheFiles,
        isPartial: partial,
        workerIsolateName: Isolate.current.debugName,
      );
    });
  }
}
