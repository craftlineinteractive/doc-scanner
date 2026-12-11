import 'ocr_language.dart';

/// Pure domain rules for OCR language management.
class LanguageRules {
  LanguageRules._();

  /// Whether [language] is installed locally and selectable for OCR.
  static bool isDownloaded(OcrLanguage language) {
    return language.status == LanguageStatus.downloaded ||
        language.status == LanguageStatus.updateAvailable;
  }

  /// Bundled languages (English) and the active default cannot be deleted.
  static bool canDelete(OcrLanguage language, String defaultCode) {
    if (language.isBundled) return false;
    if (language.code == defaultCode) return false;
    return isDownloaded(language);
  }

  /// Sums storage used by downloaded and updating language packs in MB.
  static int storageUsedMb(List<OcrLanguage> languages) {
    int total = 0;
    for (final OcrLanguage lang in languages) {
      if (isDownloaded(lang)) {
        total += lang.sizeMb;
      }
    }
    return total;
  }

  /// Returns whether a download requires mobile-data confirmation first.
  static bool needsMobileDataWarning({
    required bool isMobileData,
    required bool wifiOnlyEnabled,
  }) {
    return isMobileData && wifiOnlyEnabled;
  }
}
