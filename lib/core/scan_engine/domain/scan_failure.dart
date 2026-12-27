/// Every way the scan engine can fail, without paths, names or raw messages.
enum ScanFailure {
  /// Not an image type the engine reads.
  unsupportedFormat,

  /// HEIC or HEIF: the phone has to convert it first.
  needsPlatformDecoder,

  /// A CMYK or YCCK print image.
  unsupportedColour,

  /// Cut off, damaged or not decodable.
  damaged,

  /// No pixels, or no bytes.
  empty,

  /// More pixels or bytes than the memory budget allows.
  tooLarge,

  /// The file is gone or cannot be read.
  unreadable,

  /// Stopped by the caller, or replaced by a newer request.
  cancelled,

  /// Took longer than its time limit.
  timeout,

  /// Too much background work is waiting already.
  busy,

  /// The worker stopped unexpectedly; the next request starts a new one.
  workerLost,

  /// The image library is missing on this device or could not be loaded.
  engineUnavailable,

  /// Anything else.
  internal,
}

/// Thrown by the scan engine. Carries only the kind of failure.
class ScanException implements Exception {
  const ScanException(this.failure);

  final ScanFailure failure;

  @override
  String toString() => 'ScanException(${failure.name})';
}
