import 'dart:io';

/// Scoped temporary directory helper for storage and migration tests.
///
/// Always invoke [dispose] in `tearDown` so test artifacts do not accumulate
/// in the system temp directory.
class TempDirScope {
  TempDirScope._(this.dir);

  /// Creates an isolated temporary directory prefixed with [prefix].
  static Future<TempDirScope> create({
    String prefix = 'doc_scanner_test_',
  }) async {
    final Directory temp = await Directory.systemTemp.createTemp(prefix);
    return TempDirScope._(temp);
  }

  final Directory dir;

  /// Resolves a [File] relative to [dir], creating parent directories when
  /// [createParents] is true.
  File file(String relativePath, {bool createParents = false}) {
    final String joined =
        '${dir.path}${Platform.pathSeparator}${_normalizeRelative(relativePath)}';
    final File target = File(joined);
    if (createParents) {
      target.parent.createSync(recursive: true);
    }
    return target;
  }

  /// Resolves a subdirectory relative to [dir].
  Directory subDir(String relativePath, {bool create = false}) {
    final String joined =
        '${dir.path}${Platform.pathSeparator}${_normalizeRelative(relativePath)}';
    final Directory target = Directory(joined);
    if (create) {
      target.createSync(recursive: true);
    }
    return target;
  }

  /// Deletes the temporary directory recursively if it still exists.
  ///
  /// Windows can hold a just-closed database file for a moment, so a refused
  /// delete is retried for up to two seconds. A handle that stays open still
  /// fails the test.
  Future<void> dispose() async {
    for (int attempt = 0; await dir.exists(); attempt++) {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        if (!Platform.isWindows || attempt >= 20) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  String _normalizeRelative(String relativePath) {
    return relativePath
        .replaceAll('\\', '/')
        .split('/')
        .where((String segment) => segment.isNotEmpty)
        .join(Platform.pathSeparator);
  }
}
