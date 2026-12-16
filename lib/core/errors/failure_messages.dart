/// User-facing failure copy ready for future localization.
class FailureMessage {
  const FailureMessage({
    required this.title,
    required this.body,
    required this.code,
  });

  final String title;
  final String body;
  final String code;
}

/// Centralized English strings for [AppFailure] presentation.
abstract final class FailureMessages {
  static const FailureMessage storageFull = FailureMessage(
    title: 'Not enough storage',
    body: 'Free up space on your device and try again.',
    code: 'ERR_STORAGE_FULL',
  );

  static const FailureMessage storageUnavailable = FailureMessage(
    title: 'Storage unavailable',
    body: 'Could not read or save files on your device.',
    code: 'ERR_STORAGE_IO',
  );

  static const FailureMessage permissionDenied = FailureMessage(
    title: 'Permission needed',
    body: 'Allow access when prompted so Doc Scanner can continue.',
    code: 'ERR_PERMISSION_DENIED',
  );

  static const FailureMessage permissionPermanentlyDenied = FailureMessage(
    title: 'Permission disabled',
    body: 'Enable access in system Settings to continue.',
    code: 'ERR_PERMISSION_BLOCKED',
  );

  static const FailureMessage offline = FailureMessage(
    title: 'You are offline',
    body: 'Check your internet connection and try again.',
    code: 'ERR_OFFLINE',
  );

  static const FailureMessage timeout = FailureMessage(
    title: 'Request timed out',
    body: 'This took longer than expected. Please try again.',
    code: 'ERR_TIMEOUT',
  );

  static const FailureMessage network = FailureMessage(
    title: 'Connection error',
    body: 'Could not complete the request. Please try again.',
    code: 'ERR_NETWORK',
  );

  static const FailureMessage notFound = FailureMessage(
    title: 'Item not found',
    body: 'The requested item is no longer available.',
    code: 'ERR_NOT_FOUND',
  );

  static const FailureMessage invalidData = FailureMessage(
    title: 'Unsupported or damaged data',
    body: 'This file or data could not be read.',
    code: 'ERR_INVALID_DATA',
  );

  static const String validationTitle = 'Check your input';
  static const String validationCode = 'ERR_VALIDATION';

  static const FailureMessage cancelled = FailureMessage(
    title: 'Action cancelled',
    body: 'The operation was cancelled before finishing.',
    code: 'ERR_CANCELLED',
  );

  static const FailureMessage unsupported = FailureMessage(
    title: 'Not supported',
    body: 'This action is not supported on this device.',
    code: 'ERR_UNSUPPORTED',
  );

  static const FailureMessage unknown = FailureMessage(
    title: 'Something went wrong',
    body: 'An unexpected error occurred. Please try again.',
    code: 'ERR_UNKNOWN',
  );
}
