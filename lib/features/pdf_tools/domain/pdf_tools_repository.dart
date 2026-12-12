import 'images_to_pdf_spec.dart';
import 'pdf_source.dart';

/// Abstraction for PDF tools mock/real data & naming helpers.
abstract class PdfToolsRepository {
  List<PdfSource> getSources();
  List<ImageItem> getMockImages();
}

/// Appends `" (2)"`, `" (3)"`, ... if [base] collides case-insensitively with [existingNames].
String uniqueName(String base, Iterable<String> existingNames) {
  final Set<String> lower = existingNames
      .map((String e) => e.trim().toLowerCase())
      .toSet();
  if (!lower.contains(base.trim().toLowerCase())) {
    return base;
  }
  int index = 2;
  while (lower.contains('$base ($index)'.toLowerCase())) {
    index++;
  }
  return '$base ($index)';
}
