import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../home/data/mock_home_repository.dart';
import '../domain/search_result.dart';

/// Builds the mock search index from Home folders/documents plus OCR snippets
/// and two additional invoice documents so `"invoice"` yields 5 total results
/// (3 document title/tag hits + 2 OCR text hits).
class MockSearchIndex {
  MockSearchIndex._();

  static const MockHomeRepository _homeRepo = MockHomeRepository();

  static const Map<String, String> _docFolderIds = <String, String>{
    'doc_1': 'folder_client_files',
    'doc_2': 'folder_property_docs',
    'doc_3': 'folder_client_files',
    'doc_4': 'folder_client_files',
    'doc_5': 'folder_property_docs',
    'doc_6': 'folder_property_docs',
    'doc_7': 'folder_personal_ids',
  };

  static const Map<String, List<String>> _docTags = <String, List<String>>{
    'doc_1': <String>['Invoice'],
    'doc_5': <String>['Tax'],
    'doc_7': <String>['Identity'],
  };

  static const Map<String, List<MockOcrSnippet>> _ocrSnippetsByDoc =
      <String, List<MockOcrSnippet>>{
    'doc_5': <MockOcrSnippet>[
      MockOcrSnippet(
        page: 2,
        text:
            '...Total amount due on this invoice is \$165.00 and is payable within 30 days...',
      ),
    ],
    'doc_6': <MockOcrSnippet>[
      MockOcrSnippet(
        page: 4,
        text:
            '...the tenant agrees to pay the monthly invoice before the fifth day...',
      ),
    ],
    'doc_1': <MockOcrSnippet>[
      MockOcrSnippet(
        page: 9,
        text: '...invoice reference 2026-091 attached for your records...',
      ),
    ],
  };

  static List<ScanFolder> folders() => _homeRepo.folders();

  static List<ScanDocument> recentlyOpenedDocuments() {
    final List<ScanDocument> docs = _homeRepo.documents();
    return <ScanDocument>[docs[0], docs[4], docs[6]];
  }

  static List<SearchIndexEntry> buildIndex() {
    final List<ScanFolder> folders = _homeRepo.folders();
    final List<ScanDocument> docs = _homeRepo.documents();

    final Map<String, ScanFolder> folderById = <String, ScanFolder>{
      for (final ScanFolder f in folders) f.id: f,
    };

    final List<SearchIndexEntry> entries = <SearchIndexEntry>[
      // Indexed home folders
      for (final ScanFolder f in folders)
        SearchIndexEntry(
          id: f.id,
          title: f.name,
          folderId: f.id,
          folderName: 'All folders',
          modifiedAt: f.lastModified,
          pageCount: f.itemCount,
          isFolder: true,
        ),

      // Indexed home documents
      for (final ScanDocument doc in docs)
        SearchIndexEntry(
          id: doc.id,
          title: doc.title,
          folderId: _docFolderIds[doc.id] ?? 'folder_client_files',
          folderName: folderById[_docFolderIds[doc.id]]?.name ?? 'Client Files',
          modifiedAt: doc.modifiedAt,
          pageCount: doc.pageCount,
          isIdCard: doc.thumbnailVariant == MockDocumentVariant.idCard,
          isFavorite: doc.isFavorite,
          tags: _docTags[doc.id] ?? const <String>[],
          ocrSnippets: _ocrSnippetsByDoc[doc.id] ?? const <MockOcrSnippet>[],
          variant: doc.thumbnailVariant,
        ),

      // Additional mock documents containing "Invoice" in title
      SearchIndexEntry(
        id: 'doc_inv_oct',
        title: 'Invoice_Oct_Consulting',
        folderId: 'folder_client_files',
        folderName: 'Client Files',
        modifiedAt: DateTime(2026, 11, 4), // Today relative to 2026-11-04
        pageCount: 2,
        variant: MockDocumentVariant.invoice,
      ),
      SearchIndexEntry(
        id: 'doc_inv_elec',
        title: 'Electricity_Invoice_Sep',
        folderId: 'folder_property_docs',
        folderName: 'Property Docs',
        modifiedAt: DateTime(2026, 10, 30), // Within last 7 days
        pageCount: 1,
        variant: MockDocumentVariant.receipt,
      ),
    ];

    return entries;
  }
}
