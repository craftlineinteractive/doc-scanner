import 'dart:math' as math;

/// Interface for querying available device storage in megabytes.
abstract class StorageInfoService {
  Future<double> freeSpaceMb();
}

/// Returns true when [freeMb] covers [requiredMb] plus [reserveMb] (default 50 MB).
bool hasEnoughSpace(
  double requiredMb,
  double freeMb, {
  double reserveMb = 50,
}) {
  return freeMb >= (requiredMb + reserveMb);
}

/// Returns how many more MB are needed (`0` when [hasEnoughSpace] is true).
double shortfallMb(
  double requiredMb,
  double freeMb, {
  double reserveMb = 50,
}) {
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
