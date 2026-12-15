import 'images_to_pdf_spec.dart';
import 'pdf_source.dart';

/// Abstraction for PDF tools data & naming helpers.
abstract class PdfToolsRepository {
  List<PdfSource> getSources();
  List<ImageItem> getMockImages();
}

/// Production empty [PdfToolsRepository] returning no preloaded files or images.
class InMemoryPdfToolsRepository implements PdfToolsRepository {
  const InMemoryPdfToolsRepository();

  @override
  List<PdfSource> getSources() => const <PdfSource>[];

  @override
  List<ImageItem> getMockImages() => const <ImageItem>[];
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
