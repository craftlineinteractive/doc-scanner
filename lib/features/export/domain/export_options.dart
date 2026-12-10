import 'export_format.dart';

/// Supported PDF page dimensions.
enum ExportPageSize {
  a4('A4'),
  letter('Letter'),
  legal('Legal'),
  original('Original');

  const ExportPageSize(this.label);
  final String label;
}

/// PDF compression and visual fidelity presets.
enum ExportQuality {
  low('Low'),
  medium('Medium'),
  high('High');

  const ExportQuality(this.label);
  final String label;
}

/// Page orientation preference for PDF exports.
enum ExportOrientation {
  auto('Auto'),
  portrait('Portrait'),
  landscape('Landscape');

  const ExportOrientation(this.label);
  final String label;
}

/// White margin preset around exported PDF pages.
enum ExportMargin {
  none('None'),
  small('Small'),
  large('Large');

  const ExportMargin(this.label);
  final String label;
}

/// Pixel resolution presets for JPG/PNG image exports.
enum ExportResolution {
  original('Original'),
  high('High'),
  medium('Medium');

  const ExportResolution(this.label);
  final String label;
}

/// Target export action requested by the user.
enum ExportDestination { device, share, drive }

/// Immutable configuration state for an upcoming export operation.
class ExportOptions {
  const ExportOptions({
    this.format = ExportFormat.pdf,
    this.pageSize = ExportPageSize.a4,
    this.quality = ExportQuality.high,
    this.orientation = ExportOrientation.auto,
    this.margin = ExportMargin.small,
    this.imageResolution = ExportResolution.original,
    this.imageQuality = 85,
    this.mergePagesIntoLongImage = false,
    this.passwordEnabled = false,
    this.password,
    this.searchablePdf = false,
    this.includePageSeparators = true,
    this.fileName = 'Rent_Agreement_2026',
  });

  final ExportFormat format;
  final ExportPageSize pageSize;
  final ExportQuality quality;
  final ExportOrientation orientation;
  final ExportMargin margin;
  final ExportResolution imageResolution;
  final int imageQuality;
  final bool mergePagesIntoLongImage;
  final bool passwordEnabled;
  final String? password;
  final bool searchablePdf;
  final bool includePageSeparators;
  final String fileName;

  ExportOptions copyWith({
    ExportFormat? format,
    ExportPageSize? pageSize,
    ExportQuality? quality,
    ExportOrientation? orientation,
    ExportMargin? margin,
    ExportResolution? imageResolution,
    int? imageQuality,
    bool? mergePagesIntoLongImage,
    bool? passwordEnabled,
    String? password,
    bool clearPassword = false,
    bool? searchablePdf,
    bool? includePageSeparators,
    String? fileName,
  }) {
    return ExportOptions(
      format: format ?? this.format,
      pageSize: pageSize ?? this.pageSize,
      quality: quality ?? this.quality,
      orientation: orientation ?? this.orientation,
      margin: margin ?? this.margin,
      imageResolution: imageResolution ?? this.imageResolution,
      imageQuality: imageQuality ?? this.imageQuality,
      mergePagesIntoLongImage:
          mergePagesIntoLongImage ?? this.mergePagesIntoLongImage,
      passwordEnabled: passwordEnabled ?? this.passwordEnabled,
      password: clearPassword ? null : (password ?? this.password),
      searchablePdf: searchablePdf ?? this.searchablePdf,
      includePageSeparators:
          includePageSeparators ?? this.includePageSeparators,
      fileName: fileName ?? this.fileName,
    );
  }
}
