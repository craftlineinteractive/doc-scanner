import 'dart:async';

import '../errors/app_failure.dart';
import 'path_validator.dart';
import 'vault_layout.dart';

/// Per-key FIFO async lock serializing concurrent writes to the same vault
/// relative path without blocking writes to unrelated paths.
class VaultPathLocks {
  final Map<String, Future<void>> _tails = <String, Future<void>>{};

  /// Runs [action] exclusively for [key] after prior queued tasks finish.
  Future<T> synchronized<T>(String key, Future<T> Function() action) {
    final Future<void> previous = _tails[key] ?? Future<void>.value();
    final Completer<void> currentDone = Completer<void>();
    final Future<void> current = previous.whenComplete(() {});
    _tails[key] = currentDone.future;

    return current.then((_) => action()).whenComplete(() {
      if (identical(_tails[key], currentDone.future)) {
        _tails.remove(key);
      }
      if (!currentDone.isCompleted) {
        currentDone.complete();
      }
    });
  }
}

/// Count-only outcome of `Vault.deleteMany`; never carries paths.
class DeleteReport {
  const DeleteReport({
    required this.deleted,
    required this.missing,
    required this.failed,
  });

  final int deleted;
  final int missing;
  final int failed;
}

/// Validates and parses a vault-relative file path (never a document directory).
VaultPath requireVaultFilePath(String relPath) {
  final PathValidationResult validation = validateRelPath(relPath);
  if (!validation.isValid) {
    final PathValidationInvalid bad = validation as PathValidationInvalid;
    throw AppException(AppFailure.validation(bad.reason));
  }
  final VaultPath? parsed = VaultLayout.parse(relPath);
  if (parsed == null || parsed.kind == VaultPathKind.documentDir) {
    throw const AppException(
      AppFailure.validation('Invalid vault file path'),
    );
  }
  return parsed;
}

/// Validates that [relPath] is a caller-writable vault file (not `tmp/` or marker).
VaultPath requireWritableVaultFilePath(String relPath) {
  final VaultPath parsed = requireVaultFilePath(relPath);
  if (parsed.kind == VaultPathKind.tempFile ||
      parsed.kind == VaultPathKind.marker) {
    throw const AppException(
      AppFailure.validation('Path is reserved for internal vault metadata'),
    );
  }
  return parsed;
}
