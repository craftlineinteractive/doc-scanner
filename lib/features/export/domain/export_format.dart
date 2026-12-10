/// Supported export file formats for scanned documents.
enum ExportFormat {
  pdf(label: 'PDF', extension: 'pdf', isPremium: false),
  jpg(label: 'JPG', extension: 'jpg', isPremium: false),
  png(label: 'PNG', extension: 'png', isPremium: false),
  word(label: 'Word', extension: 'docx', isPremium: true),
  txt(label: 'TXT', extension: 'txt', isPremium: false);

  const ExportFormat({
    required this.label,
    required this.extension,
    required this.isPremium,
  });

  final String label;
  final String extension;
  final bool isPremium;

  String get dotExtension => '.$extension';

  bool get isImage => this == ExportFormat.jpg || this == ExportFormat.png;
}
