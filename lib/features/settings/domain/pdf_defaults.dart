enum PdfDefaultPageSize { a4, letter, legal, original }

extension PdfDefaultPageSizeMeta on PdfDefaultPageSize {
  String get label {
    switch (this) {
      case PdfDefaultPageSize.a4:
        return 'A4';
      case PdfDefaultPageSize.letter:
        return 'Letter';
      case PdfDefaultPageSize.legal:
        return 'Legal';
      case PdfDefaultPageSize.original:
        return 'Original';
    }
  }
}

enum PdfDefaultOrientation { auto, portrait, landscape }

extension PdfDefaultOrientationMeta on PdfDefaultOrientation {
  String get label {
    switch (this) {
      case PdfDefaultOrientation.auto:
        return 'Auto';
      case PdfDefaultOrientation.portrait:
        return 'Portrait';
      case PdfDefaultOrientation.landscape:
        return 'Landscape';
    }
  }
}

enum PdfDefaultMargin { none, small, large }

extension PdfDefaultMarginMeta on PdfDefaultMargin {
  String get label {
    switch (this) {
      case PdfDefaultMargin.none:
        return 'None';
      case PdfDefaultMargin.small:
        return 'Small';
      case PdfDefaultMargin.large:
        return 'Large';
    }
  }
}

enum PdfDefaultQuality { low, medium, high }

extension PdfDefaultQualityMeta on PdfDefaultQuality {
  String get label {
    switch (this) {
      case PdfDefaultQuality.low:
        return 'Low';
      case PdfDefaultQuality.medium:
        return 'Medium';
      case PdfDefaultQuality.high:
        return 'High';
    }
  }

  String get hint {
    switch (this) {
      case PdfDefaultQuality.low:
        return 'Smaller files';
      case PdfDefaultQuality.medium:
        return 'Balanced';
      case PdfDefaultQuality.high:
        return 'Best quality';
    }
  }
}

/// Default PDF export and page-size configuration managed in Settings.
class PdfDefaults {
  const PdfDefaults({
    this.pageSize = PdfDefaultPageSize.a4,
    this.orientation = PdfDefaultOrientation.auto,
    this.margin = PdfDefaultMargin.small,
    this.quality = PdfDefaultQuality.high,
    this.searchableByDefault = false,
  });

  final PdfDefaultPageSize pageSize;
  final PdfDefaultOrientation orientation;
  final PdfDefaultMargin margin;
  final PdfDefaultQuality quality;
  final bool searchableByDefault;

  PdfDefaults copyWith({
    PdfDefaultPageSize? pageSize,
    PdfDefaultOrientation? orientation,
    PdfDefaultMargin? margin,
    PdfDefaultQuality? quality,
    bool? searchableByDefault,
  }) {
    return PdfDefaults(
      pageSize: pageSize ?? this.pageSize,
      orientation: orientation ?? this.orientation,
      margin: margin ?? this.margin,
      quality: quality ?? this.quality,
      searchableByDefault: searchableByDefault ?? this.searchableByDefault,
    );
  }
}
