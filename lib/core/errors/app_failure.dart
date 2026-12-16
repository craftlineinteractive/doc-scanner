import 'dart:async';
import 'dart:io';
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
AppFailure failureFromError(Object error, [StackTrace? stackTrace]) {
  if (error is AppException) {
    return error.failure;
  }
  if (error is AppFailure) {
    return error;
  }
  if (error is FileSystemException) {
    final int? code = error.osError?.errorCode;
    // POSIX ENOSPC = 28, Windows ERROR_DISK_FULL = 112.
    if (code == 28 || code == 112) {
      return const AppFailure.storageFull();
    }
    final String lower = error.message.toLowerCase();
    if (lower.contains('no space left')) {
      return const AppFailure.storageFull();
    }
    return const AppFailure.storageUnavailable();
  }
  if (error is PlatformException) {
    return _mapPlatformException(error);
  }
  if (error is SocketException) {
    return const AppFailure.offline();
  }
  if (error is HttpException) {
    return const AppFailure.network();
  }
  if (error is TimeoutException) {
    return const AppFailure.timeout();
  }
  if (error is FormatException) {
    return const AppFailure.invalidData();
  }
  return const AppFailure.unknown();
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
