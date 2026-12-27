import 'scan_page.dart';

/// Pages, order and name of the scan that is being made.
class ScanSessionState {
  const ScanSessionState({
    this.pages = const <ScanPage>[],
    this.currentIndex = 0,
    this.docName = 'Scanned Document',
    this.isNamed = false,
    this.showCropAfterCapture = true,
    this.retakeId,
  });

  final List<ScanPage> pages;
  final int currentIndex;
  final String docName;

  /// The user chose [docName]; otherwise it is made when saving.
  final bool isNamed;
  final bool showCropAfterCapture;

  /// Page whose photo the next one replaces. It keeps its old photo until
  /// then.
  final String? retakeId;

  ScanPage? get currentPage =>
      (currentIndex >= 0 && currentIndex < pages.length)
      ? pages[currentIndex]
      : null;

  int get pageCount => pages.length;

  ScanSessionState copyWith({
    List<ScanPage>? pages,
    int? currentIndex,
    String? docName,
    bool? isNamed,
    bool? showCropAfterCapture,
    String? retakeId,
    bool clearRetake = false,
  }) {
    return ScanSessionState(
      pages: pages ?? this.pages,
      currentIndex: currentIndex ?? this.currentIndex,
      docName: docName ?? this.docName,
      isNamed: isNamed ?? this.isNamed,
      showCropAfterCapture: showCropAfterCapture ?? this.showCropAfterCapture,
      retakeId: clearRetake ? null : retakeId ?? this.retakeId,
    );
  }
}
