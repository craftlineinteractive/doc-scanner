/// Categories tracked in the Doc Scanner storage breakdown.
enum StorageCategory {
  documents('Documents'),
  ocrLanguages('OCR languages'),
  cache('Cache'),
  trash('Trash'),
  localBackups('Local backups');

  const StorageCategory(this.label);

  final String label;
}

/// Pure storage usage breakdown in megabytes (MB).
class StorageUsage {
  const StorageUsage({
    required this.documentsMb,
    required this.ocrLanguagesMb,
    required this.cacheMb,
    required this.trashMb,
    required this.localBackupsMb,
  });

  static const double lowSpaceThresholdMb = 500.0;

  final double documentsMb;
  final double ocrLanguagesMb;
  final double cacheMb;
  final double trashMb;
  final double localBackupsMb;

  double get totalMb =>
      documentsMb + ocrLanguagesMb + cacheMb + trashMb + localBackupsMb;

  double valueFor(StorageCategory category) {
    switch (category) {
      case StorageCategory.documents:
        return documentsMb;
      case StorageCategory.ocrLanguages:
        return ocrLanguagesMb;
      case StorageCategory.cache:
        return cacheMb;
      case StorageCategory.trash:
        return trashMb;
      case StorageCategory.localBackups:
        return localBackupsMb;
    }
  }

  /// Fraction in `0..1` for [category]; returns `0` when [totalMb] is `0`.
  double fraction(StorageCategory category) {
    final double total = totalMb;
    if (total <= 0) return 0.0;
    return (valueFor(category) / total).clamp(0.0, 1.0);
  }
}

/// Returns true when free device storage is below [StorageUsage.lowSpaceThresholdMb].
/// Unknown free space (`null`) never triggers a low-space warning.
bool isLowSpace(double? freeMb) =>
    freeMb != null && freeMb < StorageUsage.lowSpaceThresholdMb;

/// Returns a copy of [usage] with cache cleared to `0`.
StorageUsage clearCache(StorageUsage usage) {
  return StorageUsage(
    documentsMb: usage.documentsMb < 0 ? 0 : usage.documentsMb,
    ocrLanguagesMb: usage.ocrLanguagesMb < 0 ? 0 : usage.ocrLanguagesMb,
    cacheMb: 0,
    trashMb: usage.trashMb < 0 ? 0 : usage.trashMb,
    localBackupsMb: usage.localBackupsMb < 0 ? 0 : usage.localBackupsMb,
  );
}

/// Formats a size in megabytes into a human-readable string.
String formatSize(double mb) {
  if (mb <= 0) return '0 MB';
  if (mb < 1.0) {
    final int kb = (mb * 1024).round();
    return '$kb KB';
  }
  if (mb >= 1024.0) {
    final double gb = mb / 1024.0;
    return '${gb.toStringAsFixed(1)} GB';
  }
  return '${mb.round()} MB';
}
