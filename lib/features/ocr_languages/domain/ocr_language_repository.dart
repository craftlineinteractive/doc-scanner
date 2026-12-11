import 'ocr_language.dart';

/// Repository contract for managing offline OCR language models.
abstract interface class OcrLanguageRepository {
  List<OcrLanguage> initialCatalog();
  Future<void> downloadLanguage(String code);
  Future<void> deleteLanguage(String code);
}
