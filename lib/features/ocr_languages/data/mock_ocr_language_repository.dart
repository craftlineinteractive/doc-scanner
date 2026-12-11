import '../data/mock_language_catalog.dart';
import '../domain/ocr_language.dart';
import '../domain/ocr_language_repository.dart';

/// In-memory mock implementation of [OcrLanguageRepository].
class MockOcrLanguageRepository implements OcrLanguageRepository {
  const MockOcrLanguageRepository();

  @override
  List<OcrLanguage> initialCatalog() => mockLanguageCatalog;

  @override
  Future<void> downloadLanguage(String code) async {}

  @override
  Future<void> deleteLanguage(String code) async {}
}
