import 'export_options.dart';

/// Size of a PDF page and where its picture goes, in points (1/72 inch), from
/// the lower left corner.
class PdfPageLayout {
  const PdfPageLayout({
    required this.pageWidth,
    required this.pageHeight,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  /// Fits a picture of [w] by [h] pixels into the paper the user chose, as
  /// large as possible and never stretched.
  factory PdfPageLayout.of(int w, int h, ExportOptions options) {
    final bool isWide = w > h;
    double margin = switch (options.margin) {
      ExportMargin.none => 0,
      ExportMargin.small => 18,
      ExportMargin.large => 36,
    };
    double pw, ph;
    if (options.pageSize == ExportPageSize.original) {
      // The page's own shape, as long as a sheet of A4.
      const double long = 841.89;
      final double inner = long - 2 * margin;
      final double scale = inner / (isWide ? w : h);
      pw = w * scale + 2 * margin;
      ph = h * scale + 2 * margin;
    } else {
      (pw, ph) = switch (options.pageSize) {
        ExportPageSize.letter => (612, 792),
        ExportPageSize.legal => (612, 1008),
        _ => (595.28, 841.89),
      };
      final bool lies = switch (options.orientation) {
        ExportOrientation.auto => isWide,
        ExportOrientation.portrait => false,
        ExportOrientation.landscape => true,
      };
      if (lies) (pw, ph) = (ph, pw);
    }
    final double roomW = pw - 2 * margin, roomH = ph - 2 * margin;
    final double scale = roomW / w < roomH / h ? roomW / w : roomH / h;
    return PdfPageLayout(
      pageWidth: pw,
      pageHeight: ph,
      x: (pw - w * scale) / 2,
      y: (ph - h * scale) / 2,
      width: w * scale,
      height: h * scale,
    );
  }

  final double pageWidth;
  final double pageHeight;
  final double x;
  final double y;
  final double width;
  final double height;
}
