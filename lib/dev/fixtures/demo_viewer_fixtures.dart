import '../../core/widgets/mock/mock_document_page.dart';
import '../../features/document_viewer/application/viewer_providers.dart';
import '../../features/document_viewer/domain/saved_document.dart';
import '../../features/document_viewer/domain/viewer_page.dart';
import '../../features/scan_review/application/scan_session_provider.dart';
import '../../features/scan_review/domain/crop_quad.dart';
import '../../features/scan_review/domain/scan_filter.dart';
import '../../features/scan_review/domain/scan_page.dart';

/// Gallery fixture IDs preserved for M5 viewer previews in demo mode.
const Set<String> kDemoFixtureDocIds = <String>{
  'doc_post_scan',
  'doc_saved_5',
  'doc_multi_4',
};

/// Predefined realistic demo documents matching all Document Viewer specifications.
class DemoSavedDocuments {
  DemoSavedDocuments._();

  static final SavedDocument postScanDoc = SavedDocument(
    id: 'doc_post_scan',
    title: 'Doc Scanner 10 Oct 2026 12-02',
    sizeMb: 1.4,
    scannedLabel: 'Scanned today',
    isFavorite: false,
    isSynced: false,
    pages: const <ViewerPage>[
      ViewerPage(
        id: 'p1',
        variant: MockDocumentVariant.invoice,
        filter: ScanFilter.vividLight,
        filterLabel: 'Auto Enhanced',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p2',
        variant: MockDocumentVariant.contract,
        filter: ScanFilter.vividLight,
        filterLabel: 'Vivid Light',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p3',
        variant: MockDocumentVariant.receipt,
        filter: ScanFilter.vividLight,
        filterLabel: 'Original',
        crop: CropQuad.standard(),
      ),
    ],
  );

  static final SavedDocument savedViewerDoc = SavedDocument(
    id: 'doc_saved_5',
    title: 'Doc Scanner 10 Oct 2026 7-52 pm',
    sizeMb: 2.1,
    scannedLabel: '7:52 PM',
    isFavorite: true,
    isSynced: true,
    pages: const <ViewerPage>[
      ViewerPage(
        id: 'p1',
        variant: MockDocumentVariant.invoice,
        filter: ScanFilter.vividLight,
        filterLabel: 'Auto Enhanced',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p2',
        variant: MockDocumentVariant.contract,
        filter: ScanFilter.vividLight,
        filterLabel: 'Vivid Light',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p3',
        variant: MockDocumentVariant.receipt,
        filter: ScanFilter.vividLight,
        filterLabel: 'Vivid Light',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p4',
        variant: MockDocumentVariant.idCard,
        filter: ScanFilter.vividLight,
        filterLabel: 'Original',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p5',
        variant: MockDocumentVariant.invoice,
        filter: ScanFilter.vividLight,
        filterLabel: 'Auto Enhanced',
        crop: CropQuad.standard(),
      ),
    ],
  );

  static final SavedDocument multiPageDoc = SavedDocument(
    id: 'doc_multi_4',
    title: 'Doc Scanner 10 Oct 2026 12-02',
    sizeMb: 1.8,
    scannedLabel: '12:02 PM',
    isFavorite: false,
    isSynced: true,
    pages: const <ViewerPage>[
      ViewerPage(
        id: 'p1',
        variant: MockDocumentVariant.invoice,
        filter: ScanFilter.autoEnhance,
        filterLabel: 'Auto Enhanced',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p2',
        variant: MockDocumentVariant.contract,
        filter: ScanFilter.vividLight,
        filterLabel: 'Vivid Light',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p3',
        variant: MockDocumentVariant.receipt,
        filter: ScanFilter.vividLight,
        filterLabel: 'Vivid Light',
        crop: CropQuad.standard(),
      ),
      ViewerPage(
        id: 'p4',
        variant: MockDocumentVariant.contract,
        filter: ScanFilter.original,
        filterLabel: 'Original',
        crop: CropQuad.standard(),
      ),
    ],
  );

  static Map<String, SavedDocument> initialMap() => <String, SavedDocument>{
    postScanDoc.id: postScanDoc,
    savedViewerDoc.id: savedViewerDoc,
    multiPageDoc.id: multiPageDoc,
  };
}

class DemoSavedDocumentsNotifier extends SavedDocumentsNotifier {
  @override
  Map<String, SavedDocument> build() => DemoSavedDocuments.initialMap();
}

List<ScanPage> buildDemoScanPages() {
  return <ScanPage>[
    ScanPage(
      id: 'page_1',
      variant: MockDocumentVariant.invoice,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    ),
    ScanPage(
      id: 'page_2',
      variant: MockDocumentVariant.contract,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    ),
    ScanPage(
      id: 'page_3',
      variant: MockDocumentVariant.receipt,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    ),
    ScanPage(
      id: 'page_4',
      variant: MockDocumentVariant.idCard,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    ),
    ScanPage(
      id: 'page_5',
      variant: MockDocumentVariant.invoice,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    ),
  ];
}

class DemoScanSessionNotifier extends ScanSessionNotifier {
  @override
  ScanSessionState build() {
    return ScanSessionState(
      pages: buildDemoScanPages(),
      currentIndex: 1,
      docName: 'Doc Scanner 10 Oct 2026 7-49 pm',
      showCropAfterCapture: true,
    );
  }
}
