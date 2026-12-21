import 'dart:math' as math;

/// Default device free-space safety reserve in megabytes (50 MB).
const double kDefaultStorageReserveMb = 50.0;

/// Default device free-space safety reserve in bytes (50 MiB).
const int kDefaultStorageReserveBytes = 50 * 1024 * 1024;

/// Interface for querying available device storage in megabytes.
abstract class StorageInfoService {
  Future<double> freeSpaceMb();
}

/// Returns true when [freeMb] covers [requiredMb] plus [reserveMb] (default 50 MB).
///
/// Unknown free space (`null`) never blocks an operation.
bool hasEnoughSpace(
  double requiredMb,
  double? freeMb, {
  double reserveMb = kDefaultStorageReserveMb,
}) {
  if (freeMb == null) return true;
  return freeMb >= (requiredMb + reserveMb);
}

/// Exact-byte check: returns true when [freeBytes] covers [requiredBytes] plus
/// [reserveBytes] (default 50 MiB). Unknown free space (`null`) returns true.
bool hasEnoughSpaceBytes(
  int requiredBytes,
  int? freeBytes, {
  int reserveBytes = kDefaultStorageReserveBytes,
}) {
  if (freeBytes == null) return true;
  return freeBytes >= (requiredBytes + reserveBytes);
}

/// Returns how many more MB are needed (`0` when [hasEnoughSpace] is true or
/// [freeMb] is `null`).
double shortfallMb(
  double requiredMb,
  double? freeMb, {
  double reserveMb = kDefaultStorageReserveMb,
}) {
  if (freeMb == null) return 0;
  return math.max(0, (requiredMb + reserveMb) - freeMb);
}

/// Formats megabytes for dialogs and summaries (e.g. `120 MB` or `1.2 GB`).
String formatMb(double mb) {
  final double safe = mb < 0 ? 0 : mb;
  if (safe >= 1024) {
    return '${(safe / 1024).toStringAsFixed(1)} GB';
  }
  return '${safe.ceil()} MB';
}
