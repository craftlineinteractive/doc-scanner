import '../../errors/app_failure.dart';
import 'scan_failure.dart';

/// Turns an engine failure into the app's own failure, so screens show the same
/// kind of message as everywhere else.
AppFailure appFailureFor(ScanFailure failure) => switch (failure) {
  ScanFailure.unsupportedFormat => const AppFailure.validation(
    'This file is not a JPEG, PNG or WebP image.',
  ),
  ScanFailure.needsPlatformDecoder => const AppFailure.validation(
    'HEIC photos cannot be opened yet. Save the photo as JPEG and try again.',
  ),
  ScanFailure.unsupportedColour => const AppFailure.validation(
    'This image uses print colours (CMYK). Save it as a normal JPEG first.',
  ),
  ScanFailure.damaged || ScanFailure.empty => const AppFailure.validation(
    'This image is damaged or incomplete.',
  ),
  ScanFailure.tooLarge => const AppFailure.validation(
    'This image is too large to open on this phone.',
  ),
  ScanFailure.engineUnavailable => const AppFailure.validation(
    'Image tools are not available on this phone.',
  ),
  ScanFailure.unreadable => const AppFailure.notFound(),
  ScanFailure.cancelled => const AppFailure.cancelled(),
  ScanFailure.timeout => const AppFailure.timeout(),
  ScanFailure.busy ||
  ScanFailure.workerLost ||
  ScanFailure.internal => const AppFailure.unknown(),
};
