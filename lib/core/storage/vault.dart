import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../errors/app_failure.dart';
import '../logging/app_logger.dart';
import '../utils/id_generator.dart';
import '../utils/storage_check.dart';
import 'app_directories.dart';
import 'free_space_source.dart';
import 'vault_file_ops.dart';
import 'vault_layout.dart';
import 'vault_locks.dart';

/// Maximum file size permitted per vault read or write (64 MiB).
const int kDefaultMaxVaultFileBytes = 64 * 1024 * 1024;

/// Single encryption-ready entry point for all private files inside `vault/`.
///
/// Logs counts and failure codes only — never logs paths, filenames, or doc IDs.
class Vault {
  Vault({
    required AppDirectories directories,
    required this._freeSpaceSource,
    VaultFileOps fileOps = const RealFileOps(),
    IdGenerator? idGenerator,
  }) : _dirs = directories,
       _ops = fileOps,
       _ids = idGenerator ?? IdGenerator();

  final AppDirectories _dirs;
  final FreeSpaceSource _freeSpaceSource;
  final VaultFileOps _ops;
  final IdGenerator _ids;
  final VaultPathLocks _locks = VaultPathLocks();

  bool _warnedUnknownFreeSpace = false;

  /// Atomic write from memory bytes.
  Future<void> writeBytes(
    String relPath,
    Uint8List bytes, {
    int maxBytes = kDefaultMaxVaultFileBytes,
  }) {
    return writeStream(
      relPath,
      Stream<List<int>>.value(bytes),
      maxBytes: maxBytes,
      expectedBytes: bytes.length,
    );
  }

  /// Atomic stream write staged via `vault/tmp/<random>.part`, flushed, then
  /// renamed onto [relPath]. Serialized per target path.
  Future<void> writeStream(
    String relPath,
    Stream<List<int>> stream, {
    int maxBytes = kDefaultMaxVaultFileBytes,
    int? expectedBytes,
  }) async {
    final VaultPath parsed = requireWritableVaultFilePath(relPath);
    if (maxBytes < 0 ||
        (expectedBytes != null &&
            (expectedBytes < 0 || expectedBytes > maxBytes))) {
      throw const AppException(
        AppFailure.validation('File exceeds maximum allowed size'),
      );
    }

    await _checkFreeSpace(expectedBytes ?? 0);
    await _dirs.ensureVaultInitialized();

    await _locks.synchronized<void>(parsed.relPath, () async {
      final File targetFile = _dirs.resolveVaultFile(parsed.relPath);
      final File tempFile = _dirs.resolveVaultFile(
        VaultLayout.tempPath(_ids.nextId()),
      );

      VaultWriteHandle? handle;
      int writtenBytes = 0;
      try {
        handle = await _ops.openTempWrite(tempFile);
        await for (final List<int> chunk in stream) {
          writtenBytes += chunk.length;
          if (writtenBytes > maxBytes) {
            throw const AppException(
              AppFailure.validation('File exceeds maximum allowed size'),
            );
          }
          if (chunk.isNotEmpty) await handle.add(chunk);
        }
        if (expectedBytes != null && writtenBytes != expectedBytes) {
          throw const AppException(
            AppFailure.validation('Stream length does not match expectedBytes'),
          );
        }
        await handle.flush();
        await handle.close();
        handle = null;

        await _ops.ensureDir(targetFile.parent);
        await _ops.rename(tempFile, targetFile);
      } catch (error, stackTrace) {
        if (handle != null) {
          try {
            await handle.close();
          } catch (_) {}
        }
        try {
          await _ops.deleteFile(tempFile);
        } catch (_) {}
        final AppFailure failure = failureFromError(error, stackTrace);
        AppLogger.instance.w(
          'Vault write aborted',
          <String, Object?>{'failure': userMessage(failure).code},
        );
        throw AppException(failure);
      }
    });
  }

  /// Reads all bytes from [relPath], failing with [NotFoundFailure] if absent.
  Future<Uint8List> readBytes(
    String relPath, {
    int maxBytes = kDefaultMaxVaultFileBytes,
  }) async {
    final VaultPath parsed = requireVaultFilePath(relPath);
    final File file = _dirs.resolveVaultFile(parsed.relPath);
    final VaultFileStat? st = await _ops.statFile(file);
    if (st == null) throw const AppException(AppFailure.notFound());
    if (st.sizeBytes > maxBytes) {
      throw const AppException(
        AppFailure.validation('File exceeds maximum allowed read size'),
      );
    }
    try {
      return await _ops.readAll(file);
    } catch (error, stackTrace) {
      throw AppException(failureFromError(error, stackTrace));
    }
  }

  /// Streams [relPath], checking existence and [maxBytes] bounds.
  Stream<List<int>> openRead(
    String relPath, {
    int maxBytes = kDefaultMaxVaultFileBytes,
  }) async* {
    final VaultPath parsed = requireVaultFilePath(relPath);
    final File file = _dirs.resolveVaultFile(parsed.relPath);
    final VaultFileStat? st = await _ops.statFile(file);
    if (st == null) throw const AppException(AppFailure.notFound());
    if (st.sizeBytes > maxBytes) {
      throw const AppException(
        AppFailure.validation('File exceeds maximum allowed read size'),
      );
    }
    int total = 0;
    try {
      await for (final List<int> chunk in _ops.openRead(file)) {
        total += chunk.length;
        if (total > maxBytes) {
          throw const AppException(
            AppFailure.validation('File exceeds maximum allowed read size'),
          );
        }
        yield chunk;
      }
    } catch (error, stackTrace) {
      throw AppException(failureFromError(error, stackTrace));
    }
  }

  Future<bool> exists(String relPath) async {
    final VaultPath parsed = requireVaultFilePath(relPath);
    return await _ops.statFile(_dirs.resolveVaultFile(parsed.relPath)) != null;
  }

  Future<int?> lengthOf(String relPath) async {
    final VaultPath parsed = requireVaultFilePath(relPath);
    return (await _ops.statFile(
      _dirs.resolveVaultFile(parsed.relPath),
    ))?.sizeBytes;
  }

  /// Deletes a single file (missing is not an error) and prunes empty parent
  /// directories under `docs/` or `thumbs/`. Never removes vault root folders.
  Future<bool> delete(String relPath) async {
    final VaultPath parsed = requireVaultFilePath(relPath);
    return _locks.synchronized<bool>(parsed.relPath, () async {
      final File file = _dirs.resolveVaultFile(parsed.relPath);
      if (await _ops.statFile(file) == null) return false;
      await _ops.deleteFile(file);
      if (parsed.isPageFile) {
        await _ops.deleteDirIfEmpty(file.parent);
      }
      return true;
    });
  }

  /// Validates all [relPaths] upfront, deletes each, and returns counts only.
  Future<DeleteReport> deleteMany(List<String> relPaths) async {
    for (final String p in relPaths) {
      requireVaultFilePath(p);
    }
    int deleted = 0;
    int missing = 0;
    int failed = 0;
    for (final String p in relPaths) {
      try {
        if (await delete(p)) {
          deleted++;
        } else {
          missing++;
        }
      } catch (error, stackTrace) {
        failed++;
        AppLogger.instance.w(
          'Vault batch delete skipped file',
          <String, Object?>{
            'failure': userMessage(failureFromError(error, stackTrace)).code,
          },
        );
      }
    }
    return DeleteReport(deleted: deleted, missing: missing, failed: failed);
  }

  /// Deletes `docs/<docId>` and `thumbs/<docId>` contents safely without removing roots.
  Future<void> deleteDocumentDir(String docId) async {
    if (!VaultLayout.isValidHexId(docId)) {
      throw const AppException(AppFailure.validation('Invalid document id'));
    }
    for (final String dirRel in <String>[
      VaultLayout.documentDir(docId),
      VaultLayout.documentThumbDir(docId),
    ]) {
      final Directory dir = _dirs.resolveVaultDir(dirRel);
      final List<VaultListedFile> files = await _ops.listFilesRecursive(
        dir,
        relPrefix: dirRel,
      );
      for (final VaultListedFile f in files) {
        await delete(f.relPath);
      }
      await _ops.deleteDirIfEmpty(dir);
    }
  }

  /// Copies [fromRel] onto [toRel] atomically via staging temp file.
  Future<void> copyFile(
    String fromRel,
    String toRel, {
    int maxBytes = kDefaultMaxVaultFileBytes,
  }) async {
    final VaultPath srcParsed = requireVaultFilePath(fromRel);
    final VaultPath dstParsed = requireWritableVaultFilePath(toRel);
    if (srcParsed.relPath == dstParsed.relPath) {
      throw const AppException(
        AppFailure.validation('Source and destination paths must differ'),
      );
    }
    final File srcFile = _dirs.resolveVaultFile(srcParsed.relPath);
    final VaultFileStat? st = await _ops.statFile(srcFile);
    if (st == null) throw const AppException(AppFailure.notFound());
    if (st.sizeBytes > maxBytes) {
      throw const AppException(
        AppFailure.validation('File exceeds maximum allowed size'),
      );
    }
    await writeStream(
      dstParsed.relPath,
      _ops.openRead(srcFile),
      maxBytes: maxBytes,
      expectedBytes: st.sizeBytes,
    );
  }

  /// Copies multiple files and rolls back created destinations if any fails.
  Future<void> copyMany(
    List<(String fromRel, String toRel)> pairs, {
    int maxBytes = kDefaultMaxVaultFileBytes,
  }) async {
    for (final (String fromRel, String toRel) in pairs) {
      final VaultPath s = requireVaultFilePath(fromRel);
      final VaultPath d = requireWritableVaultFilePath(toRel);
      if (s.relPath == d.relPath) {
        throw const AppException(
          AppFailure.validation('Source and destination paths must differ'),
        );
      }
    }
    final List<String> createdDestinations = <String>[];
    try {
      for (final (String fromRel, String toRel) in pairs) {
        await copyFile(fromRel, toRel, maxBytes: maxBytes);
        createdDestinations.add(toRel);
      }
    } catch (_) {
      for (final String dst in createdDestinations.reversed) {
        try {
          await delete(dst);
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Returns the underlying [File] strictly for native SDK or isolate callers.
  ///
  /// SECURITY: Never log, persist, or display the returned path string.
  File absoluteFile(String relPath) =>
      _dirs.resolveVaultFile(requireVaultFilePath(relPath).relPath);

  /// Lists all non-symlink files inside [areaDirRel] (`docs`, `thumbs`, `tmp`, etc.).
  Future<List<VaultListedFile>> listAreaFiles(String areaDirRel) =>
      _ops.listFilesRecursive(_dirs.resolveVaultDir(areaDirRel), relPrefix: areaDirRel);

  Future<void> _checkFreeSpace(int requiredBytes) async {
    int? free;
    try {
      free = await _freeSpaceSource.freeBytes();
    } catch (_) {
      free = null;
    }
    if (free == null) {
      if (!_warnedUnknownFreeSpace) {
        _warnedUnknownFreeSpace = true;
        AppLogger.instance.w('Device free storage unknown; write allowed');
      }
      return;
    }
    if (!hasEnoughSpaceBytes(requiredBytes, free)) {
      throw const AppException(AppFailure.storageFull());
    }
  }
}
