import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'failure_messages.dart';

/// Sealed domain failure union for user-facing error handling.
/// Failures never carry stack traces or raw exception messages into the UI.
sealed class AppFailure {
  const AppFailure();

  const factory AppFailure.storageFull() = StorageFullFailure;
  const factory AppFailure.storageUnavailable() = StorageUnavailableFailure;
  const factory AppFailure.permissionDenied() = PermissionDeniedFailure;
  const factory AppFailure.permissionPermanentlyDenied() =
      PermissionPermanentlyDeniedFailure;
  const factory AppFailure.offline() = OfflineFailure;
  const factory AppFailure.timeout() = TimeoutFailure;
  const factory AppFailure.network() = NetworkFailure;
  const factory AppFailure.notFound() = NotFoundFailure;
  const factory AppFailure.invalidData() = InvalidDataFailure;
  const factory AppFailure.validation(String message) = ValidationFailure;
  const factory AppFailure.cancelled() = CancelledFailure;
  const factory AppFailure.unsupported() = UnsupportedFailure;
  const factory AppFailure.unknown() = UnknownFailure;
}

final class StorageFullFailure extends AppFailure {
  const StorageFullFailure();
}

final class StorageUnavailableFailure extends AppFailure {
  const StorageUnavailableFailure();
}

final class PermissionDeniedFailure extends AppFailure {
  const PermissionDeniedFailure();
}

final class PermissionPermanentlyDeniedFailure extends AppFailure {
  const PermissionPermanentlyDeniedFailure();
}

final class OfflineFailure extends AppFailure {
  const OfflineFailure();
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure();
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure();
}

final class InvalidDataFailure extends AppFailure {
  const InvalidDataFailure();
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(this.message);
  final String message;
}

final class CancelledFailure extends AppFailure {
  const CancelledFailure();
}

final class UnsupportedFailure extends AppFailure {
  const UnsupportedFailure();
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure();
}

/// Typed exception wrapping an [AppFailure].
class AppException implements Exception {
  const AppException(this.failure);
  final AppFailure failure;

  @override
  String toString() => 'AppException(${userMessage(failure).code})';
}

/// Maps low-level exceptions into a safe [AppFailure].
///
/// Unwraps Drift isolate/transaction wrappers ([DriftRemoteException],
/// [DriftWrappedException], [CouldNotRollBackException]) before matching
/// [SqliteException] codes or falling back to error message inspection.
AppFailure failureFromError(Object error, [StackTrace? stackTrace]) {
  final Object unwrapped = _unwrapError(error);
  if (unwrapped is AppException) {
    return unwrapped.failure;
  }
  if (unwrapped is AppFailure) {
    return unwrapped;
  }
  if (unwrapped is InvalidDataException) {
    return const AppFailure.invalidData();
  }
  if (unwrapped is SqliteException) {
    return _mapSqliteException(unwrapped);
  }
  if (unwrapped is FileSystemException) {
    final int? code = unwrapped.osError?.errorCode;
    // POSIX ENOSPC = 28, Windows ERROR_DISK_FULL = 112.
    if (code == 28 || code == 112) {
      return const AppFailure.storageFull();
    }
    final String lower = unwrapped.message.toLowerCase();
    if (lower.contains('no space left')) {
      return const AppFailure.storageFull();
    }
    return const AppFailure.storageUnavailable();
  }
  if (unwrapped is PlatformException) {
    return _mapPlatformException(unwrapped);
  }
  if (unwrapped is SocketException) {
    return const AppFailure.offline();
  }
  if (unwrapped is HttpException) {
    return const AppFailure.network();
  }
  if (unwrapped is TimeoutException) {
    return const AppFailure.timeout();
  }
  if (unwrapped is FormatException) {
    return const AppFailure.invalidData();
  }
  final AppFailure? sqliteTextMatch = _mapSqliteTextFallback(
    unwrapped.toString(),
  );
  if (sqliteTextMatch != null) {
    return sqliteTextMatch;
  }
  return const AppFailure.unknown();
}

Object _unwrapError(Object error) {
  Object current = error;
  for (int depth = 0; depth < 8; depth++) {
    if (current is DriftRemoteException) {
      current = current.remoteCause;
      continue;
    }
    if (current is DriftWrappedException && current.cause != null) {
      current = current.cause!;
      continue;
    }
    if (current is CouldNotRollBackException) {
      current = current.cause;
      continue;
    }
    break;
  }
  return current;
}

AppFailure _mapSqliteException(SqliteException error) {
  final int code = error.extendedResultCode != 0
      ? (error.extendedResultCode & 0xFF)
      : (error.resultCode & 0xFF);
  return switch (code) {
    13 => const AppFailure.storageFull(), // SQLITE_FULL
    10 || 14 => const AppFailure.storageUnavailable(), // SQLITE_IOERR / CANTOPEN
    11 || 26 || 19 => const AppFailure.invalidData(), // CORRUPT / NOTADB / CONSTRAINT
    5 || 6 => const AppFailure.timeout(), // SQLITE_BUSY / SQLITE_LOCKED
    _ => _mapSqliteTextFallback(error.message) ?? const AppFailure.unknown(),
  };
}

AppFailure? _mapSqliteTextFallback(String rawMessage) {
  final String lower = rawMessage.toLowerCase();
  if (!lower.contains('sqlite')) {
    return null;
  }
  final RegExpMatch? codeMatch = RegExp(
    r'sqlite\w*exception\s*\((\d+)\)',
  ).firstMatch(lower);
  if (codeMatch != null) {
    final int? parsed = int.tryParse(codeMatch.group(1)!);
    if (parsed != null) {
      final int primary = parsed & 0xFF;
      switch (primary) {
        case 13:
          return const AppFailure.storageFull();
        case 10:
        case 14:
          return const AppFailure.storageUnavailable();
        case 11:
        case 26:
        case 19:
          return const AppFailure.invalidData();
        case 5:
        case 6:
          return const AppFailure.timeout();
      }
    }
  }
  if (lower.contains('database or disk is full') ||
      lower.contains('sqlite_full')) {
    return const AppFailure.storageFull();
  }
  if (lower.contains('unable to open database') ||
      lower.contains('sqlite_cantopen') ||
      lower.contains('sqlite_ioerr')) {
    return const AppFailure.storageUnavailable();
  }
  if (lower.contains('not a database') ||
      lower.contains('database disk image is malformed') ||
      lower.contains('constraint failed') ||
      lower.contains('sqlite_constraint') ||
      lower.contains('sqlite_corrupt') ||
      lower.contains('sqlite_notadb')) {
    return const AppFailure.invalidData();
  }
  if (lower.contains('database is locked') ||
      lower.contains('database table is locked') ||
      lower.contains('sqlite_busy') ||
      lower.contains('sqlite_locked')) {
    return const AppFailure.timeout();
  }
  return null;
}

AppFailure _mapPlatformException(PlatformException error) {
  final String code = error.code.trim().toLowerCase();
  return switch (code) {
    'permission_permanently_denied' ||
    'permanently_denied' => const AppFailure.permissionPermanentlyDenied(),
    'permission_denied' ||
    'camera_access_denied' ||
    'photo_access_denied' ||
    'security_exception' => const AppFailure.permissionDenied(),
    'not_found' ||
    'enoent' ||
    'file_not_found' ||
    'document_not_found' => const AppFailure.notFound(),
    'enospc' ||
    'storage_full' ||
    'insufficient_storage' => const AppFailure.storageFull(),
    'timeout' || 'timed_out' => const AppFailure.timeout(),
    'cancelled' || 'canceled' || 'user_cancelled' => const AppFailure.cancelled(),
    'unsupported' || 'unimplemented' => const AppFailure.unsupported(),
    _ => const AppFailure.unknown(),
  };
}

/// Resolves localized-ready [FailureMessage] for any [AppFailure].
FailureMessage userMessage(AppFailure failure) {
  return switch (failure) {
    StorageFullFailure() => FailureMessages.storageFull,
    StorageUnavailableFailure() => FailureMessages.storageUnavailable,
    PermissionDeniedFailure() => FailureMessages.permissionDenied,
    PermissionPermanentlyDeniedFailure() =>
      FailureMessages.permissionPermanentlyDenied,
    OfflineFailure() => FailureMessages.offline,
    TimeoutFailure() => FailureMessages.timeout,
    NetworkFailure() => FailureMessages.network,
    NotFoundFailure() => FailureMessages.notFound,
    InvalidDataFailure() => FailureMessages.invalidData,
    ValidationFailure(:final String message) => FailureMessage(
      title: FailureMessages.validationTitle,
      body: message,
      code: FailureMessages.validationCode,
    ),
    CancelledFailure() => FailureMessages.cancelled,
    UnsupportedFailure() => FailureMessages.unsupported,
    UnknownFailure() => FailureMessages.unknown,
  };
}
