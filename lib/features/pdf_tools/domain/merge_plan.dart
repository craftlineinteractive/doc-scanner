import 'pdf_source.dart';
import 'tool_limits.dart';

/// Validation and summary result for merging multiple PDFs.
class MergeValidationResult {
  const MergeValidationResult({
    required this.isValid,
    required this.totalPages,
    required this.estimatedSizeMb,
    this.error,
  });

  final bool isValid;
  final int totalPages;
  final double estimatedSizeMb;
  final String? error;
}

int totalMergePages(List<PdfSource> items) {
  int sum = 0;
  for (final PdfSource item in items) {
    sum += item.pageCount;
  }
  return sum;
}

double estimatedMergeSizeMb(List<PdfSource> items) {
  double sum = 0.0;
  for (final PdfSource item in items) {
    sum += item.sizeMb;
  }
  return sum * 0.98;
}

/// Validates merge constraints: >=2 files, <=20 files, <=500 pages, unlocked.
MergeValidationResult validateMerge(
  List<PdfSource> items,
  Set<String> unlockedIds,
) {
  final int pages = totalMergePages(items);
  final double sizeMb = estimatedMergeSizeMb(items);

  if (items.length < 2) {
    return MergeValidationResult(
      isValid: false,
      totalPages: pages,
      estimatedSizeMb: sizeMb,
      error: 'Add at least 2 PDFs',
    );
  }
  if (items.length > PdfToolLimits.maxMergeFiles) {
    return MergeValidationResult(
      isValid: false,
      totalPages: pages,
      estimatedSizeMb: sizeMb,
      error: 'You can merge up to 20 files at a time',
    );
  }
  if (pages > PdfToolLimits.maxMergedPages) {
    return MergeValidationResult(
      isValid: false,
      totalPages: pages,
      estimatedSizeMb: sizeMb,
      error: 'Merged file would exceed 500 pages',
    );
  }
  for (final PdfSource item in items) {
    if (item.isEncrypted && !unlockedIds.contains(item.id)) {
      return MergeValidationResult(
        isValid: false,
        totalPages: pages,
        estimatedSizeMb: sizeMb,
        error: '${item.name} is locked. Unlock it first.',
      );
    }
  }
  return MergeValidationResult(
    isValid: true,
    totalPages: pages,
    estimatedSizeMb: sizeMb,
  );
}
