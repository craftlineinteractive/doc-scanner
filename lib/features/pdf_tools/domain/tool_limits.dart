/// Pure numeric limits and thresholds for M16 PDF tools.
abstract final class PdfToolLimits {
  static const int maxMergeFiles = 20;
  static const int maxMergedPages = 500;
  static const int maxImagesToPdf = 100;
  static const int maxTextChars = 20000;
  static const int maxSplitOutputs = 100;
  static const double minCustomPageMm = 50.0;
  static const double maxCustomPageMm = 1000.0;
  static const int minCompressSavingPercent = 5;
  static const int minPasswordLength = 6;
  static const int maxPageEditHistory = 30;
}
