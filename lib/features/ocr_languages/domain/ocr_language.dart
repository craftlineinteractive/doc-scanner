/// Download/availability lifecycle for an on-device OCR language pack.
enum LanguageStatus {
  notDownloaded,
  downloading,
  downloaded,
  updateAvailable,
  failed,
}

/// Immutable descriptor for an OCR language pack.
class OcrLanguage {
  const OcrLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.sizeMb,
    required this.status,
    this.isBundled = false,
    this.downloadProgress = 0.0,
  });

  final String code;
  final String englishName;
  final String nativeName;
  final int sizeMb;
  final LanguageStatus status;
  final bool isBundled;
  final double downloadProgress;

  OcrLanguage copyWith({LanguageStatus? status, double? downloadProgress}) {
    return OcrLanguage(
      code: code,
      englishName: englishName,
      nativeName: nativeName,
      sizeMb: sizeMb,
      status: status ?? this.status,
      isBundled: isBundled,
      downloadProgress: downloadProgress ?? this.downloadProgress,
    );
  }
}
