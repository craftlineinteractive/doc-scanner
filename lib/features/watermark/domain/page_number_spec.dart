/// Page number display styles.
enum PageNumberFormat {
  plain('1'),
  labelled('Page 1'),
  ofTotal('1 / N'),
  labelledOfTotal('Page 1 of N');

  const PageNumberFormat(this.label);
  final String label;

  /// Returns a formatted example such as `"Page 3 of 12"`.
  String example(int number, int total) {
    return switch (this) {
      PageNumberFormat.plain => '$number',
      PageNumberFormat.labelled => 'Page $number',
      PageNumberFormat.ofTotal => '$number / $total',
      PageNumberFormat.labelledOfTotal => 'Page $number of $total',
    };
  }
}

/// Six edge positions supported for page numbering.
enum PageNumberPosition {
  bottomLeft('Bottom left'),
  bottomCenter('Bottom center'),
  bottomRight('Bottom right'),
  topLeft('Top left'),
  topCenter('Top center'),
  topRight('Top right');

  const PageNumberPosition(this.label);
  final String label;
}

/// Immutable page numbering configuration applied to a document.
class PageNumberSpec {
  const PageNumberSpec({
    this.enabled = false,
    this.format = PageNumberFormat.labelledOfTotal,
    this.position = PageNumberPosition.bottomCenter,
    this.startNumber = 1,
    this.skipFirstPage = false,
    this.sizeNorm = 0.035,
  });

  final bool enabled;
  final PageNumberFormat format;
  final PageNumberPosition position;
  final int startNumber;
  final bool skipFirstPage;
  final double sizeNorm;

  PageNumberSpec copyWith({
    bool? enabled,
    PageNumberFormat? format,
    PageNumberPosition? position,
    int? startNumber,
    bool? skipFirstPage,
    double? sizeNorm,
  }) {
    return PageNumberSpec(
      enabled: enabled ?? this.enabled,
      format: format ?? this.format,
      position: position ?? this.position,
      startNumber: startNumber ?? this.startNumber,
      skipFirstPage: skipFirstPage ?? this.skipFirstPage,
      sizeNorm: sizeNorm ?? this.sizeNorm,
    );
  }
}

/// Formats the page number label for 0-based [pageIndex], or returns `null`
/// when [skipFirstPage] omits the cover page (`pageIndex == 0`).
String? formatPageNumber(
  PageNumberFormat format,
  int pageIndex,
  int startNumber,
  int totalPages,
  bool skipFirstPage,
) {
  if (skipFirstPage && pageIndex == 0) {
    return null;
  }
  final int number = startNumber + pageIndex;
  final int total = startNumber + totalPages - 1;
  return format.example(number, total);
}

/// Validates the starting page number (`1 .. 999`).
String? validateStartNumber(String raw) {
  final int? parsed = int.tryParse(raw.trim());
  if (parsed == null || parsed < 1 || parsed > 999) {
    return 'Enter a number from 1 to 999';
  }
  return null;
}
