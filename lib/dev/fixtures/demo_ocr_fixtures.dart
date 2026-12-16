import '../../features/ocr/application/ocr_providers.dart';
import '../../features/ocr/domain/ocr_result.dart';
import '../../features/ocr_languages/data/mock_language_catalog.dart';
import '../../features/ocr_languages/domain/ocr_language.dart';
import '../../features/ocr_languages/domain/ocr_language_repository.dart';

/// Pre-populated consulting agreement text matching 07_ocr mockup.
class DemoOcrResult {
  DemoOcrResult._();

  static const String agreementHeading =
      'MASTER CONSULTING AGREEMENT & STATEMENT OF WORK';

  static const String agreementBody =
      'This Consulting Agreement is entered into on this 14th day of October 2026, by and between Doc Scanner Technologies Inc. ("Client") and the Independent Consultant named below ("Provider").\n\n'
      '1. SCOPE OF SERVICES: Consultant agrees to provide document pipeline analysis, edge machine learning optical character recognition optimization, and localized cloud synchronization security protocols as set forth in Exhibit A.\n\n'
      '2. DELIVERABLES & TIMELINE: All final architecture reports and source artifacts shall be delivered in portable document format (.pdf) compliant with ISO 19005-1 (PDF/A) standards by the scheduled milestone review date.\n\n'
      '3. CONFIDENTIALITY: All processed data, including signature templates and scanned credentials, remain the exclusive property of the Client and are protected under non-disclosure terms.';

  static const String fullDefaultText = '$agreementHeading\n\n$agreementBody';

  static const OcrResult defaultResult = OcrResult(
    title: 'Scanned Document',
    accuracyLabel: '99.4% OCR',
    pageCount: 1,
    language: 'English',
    documentTag: 'IMG_08',
    text: fullDefaultText,
  );
}

class DemoOcrNotifier extends OcrNotifier {
  @override
  OcrState build() => const OcrState(result: DemoOcrResult.defaultResult);
}

/// Demo OCR language repository with Hindi downloaded and Spanish update available.
class DemoOcrLanguageRepository implements OcrLanguageRepository {
  const DemoOcrLanguageRepository();

  @override
  List<OcrLanguage> initialCatalog() {
    return mockLanguageCatalog.map((OcrLanguage lang) {
      if (lang.code == 'hi') {
        return lang.copyWith(
          status: LanguageStatus.downloaded,
          downloadProgress: 1.0,
        );
      }
      if (lang.code == 'es') {
        return lang.copyWith(
          status: LanguageStatus.updateAvailable,
          downloadProgress: 1.0,
        );
      }
      return lang;
    }).toList(growable: false);
  }

  @override
  Future<void> downloadLanguage(String code) async {}

  @override
  Future<void> deleteLanguage(String code) async {}
}
