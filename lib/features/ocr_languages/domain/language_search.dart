import 'ocr_language.dart';

/// Filters [catalog] against [query] on both native and English names.
List<OcrLanguage> filterLanguages(List<OcrLanguage> catalog, String query) {
  final String normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return catalog;
  return catalog
      .where(
        (OcrLanguage lang) =>
            lang.englishName.toLowerCase().contains(normalized) ||
            lang.nativeName.toLowerCase().contains(normalized),
      )
      .toList(growable: false);
}
