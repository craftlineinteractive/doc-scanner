/// Metadata for a mock PDF document available to PDF Tools.
class PdfSource {
  const PdfSource({
    required this.id,
    required this.name,
    required this.pageCount,
    required this.sizeMb,
    this.isEncrypted = false,
  });

  final String id;
  final String name;
  final int pageCount;
  final double sizeMb;
  final bool isEncrypted;

  String get sizeLabel {
    if (sizeMb < 1.0) {
      return '${(sizeMb * 1024).round()} KB';
    }
    return '${sizeMb.toStringAsFixed(1)} MB';
  }

  String get pageCountLabel =>
      pageCount == 1 ? '1 page' : '$pageCount pages';

  String get summaryLabel => '$pageCountLabel • $sizeLabel';

  String get baseName {
    if (name.toLowerCase().endsWith('.pdf')) {
      return name.substring(0, name.length - 4);
    }
    return name;
  }
}
