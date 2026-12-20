import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../errors/app_failure.dart';
import 'vault_layout.dart';

/// Application-private directories backing the file vault and OS cache.
///
/// Always obtained through [resolveProduction] in the composition root or
/// [AppDirectories.fromRoots] with `TempDirScope` in tests.
class AppDirectories {
  AppDirectories._({
    required this.supportDir,
    required this.cacheDir,
  }) : vaultDir = Directory(p.join(supportDir.path, kVaultFolderName)),
       markerFile = File(
         p.join(supportDir.path, kVaultFolderName, kVaultMarkerFileName),
       );

  /// Creates an isolated [AppDirectories] rooted at explicit test directories.
  factory AppDirectories.fromRoots({
    required Directory supportDir,
    required Directory cacheDir,
  }) {
    return AppDirectories._(supportDir: supportDir, cacheDir: cacheDir);
  }

  /// Resolves OS-private support and cache directories lazily via `path_provider`.
  static Future<AppDirectories> resolveProduction() async {
    final List<Directory> dirs = await Future.wait<Directory>(<Future<Directory>>[
      getApplicationSupportDirectory(),
      getApplicationCacheDirectory(),
    ]);
    return AppDirectories._(supportDir: dirs[0], cacheDir: dirs[1]);
  }

  final Directory supportDir;
  final Directory cacheDir;
  final Directory vaultDir;
  final File markerFile;

  bool _initialized = false;
  Future<void>? _initFuture;

  /// Resolves a vault-relative POSIX path to a child [File] inside [vaultDir].
  File resolveVaultFile(String relPath) {
    final List<String> segments = relPath.split('/');
    return File(p.joinAll(<String>[vaultDir.path, ...segments]));
  }

  /// Resolves a vault-relative POSIX path to a child [Directory] inside [vaultDir].
  Directory resolveVaultDir(String relPath) {
    if (relPath.isEmpty) return vaultDir;
    final List<String> segments = relPath.split('/');
    return Directory(p.joinAll(<String>[vaultDir.path, ...segments]));
  }

  /// Lazily creates `vault/` and atomically writes `.vault-v1` on first use.
  ///
  /// Concurrent calls coalesce onto a single in-flight future so callers never
  /// observe a partially written marker file. Throws [AppException] with
  /// [UnsupportedFailure] if an unrecognized layout marker version exists.
  Future<void> ensureVaultInitialized() async {
    if (_initialized && await markerFile.exists()) return;
    final Future<void>? inFlight = _initFuture;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final Future<void> run = _doInitialize();
    _initFuture = run;
    try {
      await run;
    } finally {
      if (identical(_initFuture, run)) {
        _initFuture = null;
      }
    }
  }

  Future<void> _doInitialize() async {
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    if (!await markerFile.exists()) {
      final File staged = File('${markerFile.path}.init');
      await staged.writeAsString(kVaultLayoutVersionText, flush: true);
      await staged.rename(markerFile.path);
    } else {
      final String raw = (await markerFile.readAsString()).trim();
      if (raw != kVaultLayoutVersionText) {
        throw const AppException(AppFailure.unsupported());
      }
    }
    _initialized = true;
  }
}
