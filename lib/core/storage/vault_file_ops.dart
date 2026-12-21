import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Metadata snapshot returned by [VaultFileOps.statFile].
class VaultFileStat {
  const VaultFileStat({
    required this.sizeBytes,
    required this.modifiedAtMs,
  });

  final int sizeBytes;
  final int modifiedAtMs;
}

/// Recursive directory walk entry returned by [VaultFileOps.listFilesRecursive].
class VaultListedFile {
  const VaultListedFile({
    required this.relPath,
    required this.sizeBytes,
    required this.modifiedAtMs,
  });

  final String relPath;
  final int sizeBytes;
  final int modifiedAtMs;
}

/// Open writable handle for streaming into a staging file.
abstract class VaultWriteHandle {
  Future<void> add(List<int> bytes);
  Future<void> flush();
  Future<void> close();
}

/// Low-level file operations boundary allowing fault injection in unit tests.
abstract class VaultFileOps {
  Future<VaultWriteHandle> openTempWrite(File tempFile);
  Future<void> rename(File source, File target);
  Future<void> deleteFile(File file);
  Future<void> ensureDir(Directory dir);
  Future<void> deleteDirIfEmpty(Directory dir);
  Future<VaultFileStat?> statFile(File file);
  Future<Uint8List> readAll(File file);
  Stream<List<int>> openRead(File file);
  Future<List<VaultListedFile>> listFilesRecursive(
    Directory rootDir, {
    required String relPrefix,
  });
}

class _IoWriteHandle implements VaultWriteHandle {
  _IoWriteHandle(this._raf);

  final RandomAccessFile _raf;
  bool _closed = false;

  @override
  Future<void> add(List<int> bytes) => _raf.writeFrom(bytes);

  @override
  Future<void> flush() => _raf.flush();

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _raf.close();
  }
}

/// Production `dart:io` implementation of [VaultFileOps]. Never follows symlinks.
class RealFileOps implements VaultFileOps {
  const RealFileOps();

  @override
  Future<VaultWriteHandle> openTempWrite(File tempFile) async {
    if (!await tempFile.parent.exists()) {
      await tempFile.parent.create(recursive: true);
    }
    final RandomAccessFile raf = await tempFile.open(mode: FileMode.writeOnly);
    return _IoWriteHandle(raf);
  }

  @override
  Future<void> rename(File source, File target) async {
    await source.rename(target.path);
  }

  @override
  Future<void> deleteFile(File file) async {
    final FileSystemEntityType kind = await FileSystemEntity.type(
      file.path,
      followLinks: false,
    );
    if (kind == FileSystemEntityType.notFound) return;
    if (kind == FileSystemEntityType.link) return;
    await file.delete();
  }

  @override
  Future<void> ensureDir(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
  }

  @override
  Future<void> deleteDirIfEmpty(Directory dir) async {
    final FileSystemEntityType kind = await FileSystemEntity.type(
      dir.path,
      followLinks: false,
    );
    if (kind != FileSystemEntityType.directory) return;
    if (await dir.list(followLinks: false).isEmpty) {
      await dir.delete();
    }
  }

  @override
  Future<VaultFileStat?> statFile(File file) async {
    final FileSystemEntityType kind = await FileSystemEntity.type(
      file.path,
      followLinks: false,
    );
    if (kind != FileSystemEntityType.file) return null;
    final FileStat st = await file.stat();
    if (st.type != FileSystemEntityType.file) return null;
    return VaultFileStat(
      sizeBytes: st.size,
      modifiedAtMs: st.modified.toUtc().millisecondsSinceEpoch,
    );
  }

  @override
  Future<Uint8List> readAll(File file) => file.readAsBytes();

  @override
  Stream<List<int>> openRead(File file) => file.openRead();

  @override
  Future<List<VaultListedFile>> listFilesRecursive(
    Directory rootDir, {
    required String relPrefix,
  }) async {
    final FileSystemEntityType rootType = await FileSystemEntity.type(
      rootDir.path,
      followLinks: false,
    );
    if (rootType != FileSystemEntityType.directory) {
      return const <VaultListedFile>[];
    }

    final List<VaultListedFile> results = <VaultListedFile>[];
    Future<void> walk(Directory dir, String currentRel) async {
      await for (final FileSystemEntity entity in dir.list(
        recursive: false,
        followLinks: false,
      )) {
        final FileSystemEntityType type = await FileSystemEntity.type(
          entity.path,
          followLinks: false,
        );
        if (type == FileSystemEntityType.link) {
          continue;
        }
        final String name = p.basename(entity.path);
        final String nextRel = currentRel.isEmpty ? name : '$currentRel/$name';
        if (type == FileSystemEntityType.directory && entity is Directory) {
          await walk(entity, nextRel);
        } else if (type == FileSystemEntityType.file && entity is File) {
          final FileStat st = await entity.stat();
          results.add(
            VaultListedFile(
              relPath: nextRel,
              sizeBytes: st.size,
              modifiedAtMs: st.modified.toUtc().millisecondsSinceEpoch,
            ),
          );
        }
      }
    }

    await walk(rootDir, relPrefix);
    return results;
  }
}
