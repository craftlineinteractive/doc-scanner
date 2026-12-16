import 'package:material_symbols_icons/symbols.dart';
import '../../core/models/scan_document.dart';
import '../../core/models/scan_folder.dart';
import '../../core/widgets/mock/mock_document_page.dart';
import '../../features/home/domain/home_repository.dart';
import '../../features/search/domain/search_result.dart';
import '../../features/tags/domain/tag.dart';
import '../../features/trash/domain/trash_item.dart';
import '../../features/trash/domain/trash_repository.dart';
import 'demo_home_folder_docs.dart';

/// Full demo Home repository providing seeded folders and documents.
class DemoHomeRepository implements HomeRepository {
  const DemoHomeRepository();

  @override
  List<ScanFolder> folders() {
    return <ScanFolder>[
      ScanFolder(
        id: 'folder_client_files',
        name: 'Client Files',
        itemCount: 4,
        lastModified: DateTime(2026, 10, 12),
        categoryColorKey: 'indigo',
        icon: Symbols.folder_rounded,
      ),
      ScanFolder(
        id: 'folder_property_docs',
        name: 'Property Docs',
        itemCount: 8,
        lastModified: DateTime(2026, 10, 4),
        categoryColorKey: 'orange',
        icon: Symbols.folder_special_rounded,
      ),
      ScanFolder(
        id: 'folder_personal_ids',
        name: 'Personal IDs',
        itemCount: 3,
        lastModified: DateTime(2026, 9, 28),
        categoryColorKey: 'emerald',
        icon: Symbols.badge_rounded,
      ),
    ];
  }

  @override
  List<ScanDocument> documents() {
    return <ScanDocument>[
      ScanDocument(
        id: 'doc_1',
        title: 'Client_Ledger_2026',
        modifiedAt: DateTime(2026, 11, 2),
        pageCount: 26,
        sizeMb: 4.2,
        isSynced: true,
        thumbnailVariant: MockDocumentVariant.invoice,
      ),
      ScanDocument(
        id: 'doc_2',
        title: 'Doc Scanner 17 Sept 2026 12-02',
        modifiedAt: DateTime(2026, 10, 14),
        pageCount: 1,
        sizeMb: 0.8,
        isSynced: true,
        thumbnailVariant: MockDocumentVariant.contract,
      ),
      ScanDocument(
        id: 'doc_3',
        title: 'Vendor_Invoice_2026',
        modifiedAt: DateTime(2026, 7, 30),
        pageCount: 39,
        sizeMb: 8.5,
        isSynced: true,
        thumbnailVariant: MockDocumentVariant.invoice,
      ),
      ScanDocument(
        id: 'doc_4',
        title: 'Archive_Contract_2026',
        modifiedAt: DateTime(2026, 7, 30),
        pageCount: 16,
        sizeMb: 3.4,
        isSynced: true,
        thumbnailVariant: MockDocumentVariant.contract,
      ),
      ScanDocument(
        id: 'doc_5',
        title: 'Tax_Filing_FY25_Receipt',
        modifiedAt: DateTime(2026, 7, 15),
        pageCount: 4,
        sizeMb: 1.1,
        isSynced: true,
        thumbnailVariant: MockDocumentVariant.receipt,
      ),
      ScanDocument(
        id: 'doc_6',
        title: 'Rent_Agreement_2026',
        modifiedAt: DateTime(2026, 6, 10),
        pageCount: 12,
        sizeMb: 2.9,
        isLocked: true,
        thumbnailVariant: MockDocumentVariant.contract,
      ),
      ScanDocument(
        id: 'doc_7',
        title: 'Passport_Copy',
        modifiedAt: DateTime(2026, 5, 20),
        pageCount: 1,
        sizeMb: 0.5,
        isFavorite: true,
        thumbnailVariant: MockDocumentVariant.idCard,
      ),
    ];
  }

  @override
  List<ScanDocument> folderDocuments() => buildDemoFolderDocuments();
}

const List<Tag> kDemoTags = <Tag>[
  Tag(id: 'tag_invoice', name: 'Invoice', colorKey: 'orange'),
  Tag(id: 'tag_contract', name: 'Contract', colorKey: 'indigo'),
  Tag(id: 'tag_id', name: 'ID', colorKey: 'rose'),
  Tag(id: 'tag_tax', name: 'Tax', colorKey: 'emerald'),
  Tag(id: 'tag_personal', name: 'Personal', colorKey: 'violet'),
  Tag(id: 'tag_work', name: 'Work', colorKey: 'sky'),
];

const Map<String, Set<String>> kDemoDocTagIds = <String, Set<String>>{
  'doc_1': <String>{'tag_invoice', 'tag_work'},
  'doc_2': <String>{'tag_contract', 'tag_work'},
  'doc_3': <String>{'tag_invoice'},
  'doc_4': <String>{'tag_personal'},
  'doc_5': <String>{'tag_tax'},
  'doc_6': <String>{'tag_personal'},
  'doc_7': <String>{'tag_id', 'tag_personal'},
  'doc_cf_1': <String>{'tag_contract', 'tag_work'},
  'doc_cf_2': <String>{'tag_invoice', 'tag_work'},
  'doc_cf_3': <String>{'tag_work'},
  'doc_cf_4': <String>{'tag_tax'},
  'doc_pi_1': <String>{'tag_id'},
  'doc_pi_2': <String>{'tag_id'},
  'doc_pi_3': <String>{'tag_personal'},
};

class DemoTagsRepository implements TagsRepository {
  const DemoTagsRepository();

  @override
  List<Tag> loadInitialTags() => kDemoTags;

  @override
  Map<String, Set<String>> loadInitialDocTags() => kDemoDocTagIds;
}

final List<TrashItem> demoTrashItems = <TrashItem>[
  const TrashItem(
    id: 'folder_old_client_files',
    title: 'Old Client Files',
    isFolder: true,
    itemCount: 4,
    typeBadge: 'FOLDER',
    deletedLabel: 'Deleted 2 hours ago',
    shortDeletedLabel: 'Deleted 2h ago',
    daysLeft: 29,
  ),
  const TrashItem(
    id: 'doc_1',
    title: 'Doc Scanner 10 Oct 2026 7-49 pm',
    isFolder: false,
    pageCount: 3,
    typeBadge: 'A4 PDF',
    deletedLabel: 'Deleted 35 minutes ago',
    shortDeletedLabel: 'Deleted 35m ago',
    daysLeft: 28,
    variant: MockDocumentVariant.invoice,
  ),
  const TrashItem(
    id: 'doc_2',
    title: 'Vendor_Invoice_2026',
    isFolder: false,
    pageCount: 1,
    typeBadge: 'ID JPG',
    deletedLabel: 'Deleted 4 hours ago',
    shortDeletedLabel: 'Deleted 4h ago',
    daysLeft: 29,
    variant: MockDocumentVariant.idCard,
  ),
  const TrashItem(
    id: 'doc_3',
    title: 'Archive_Contract_2026',
    isFolder: false,
    pageCount: 2,
    typeBadge: 'DOC PDF',
    deletedLabel: 'Deleted Yesterday',
    shortDeletedLabel: 'Deleted Yesterday',
    daysLeft: 27,
    originalFolderMissing: true,
    variant: MockDocumentVariant.contract,
  ),
  const TrashItem(
    id: 'doc_4',
    title: 'CDP',
    isFolder: false,
    pageCount: 5,
    typeBadge: 'A4 PDF',
    deletedLabel: 'Deleted Yesterday',
    shortDeletedLabel: 'Deleted Yesterday',
    daysLeft: 26,
    variant: MockDocumentVariant.invoice,
  ),
  const TrashItem(
    id: 'doc_5',
    title: 'Tax_Filing_FY25_Receipt',
    isFolder: false,
    pageCount: 4,
    typeBadge: 'TAX PDF',
    deletedLabel: 'Deleted Yesterday',
    shortDeletedLabel: 'Deleted Yesterday',
    daysLeft: 25,
    variant: MockDocumentVariant.receipt,
  ),
  const TrashItem(
    id: 'doc_6',
    title: 'Scan_Receipt_Oct',
    isFolder: false,
    pageCount: 1,
    typeBadge: 'REC JPG',
    deletedLabel: 'Deleted Yesterday',
    shortDeletedLabel: 'Deleted Yesterday',
    daysLeft: 2,
    variant: MockDocumentVariant.receipt,
  ),
];

class DemoTrashRepository implements TrashRepository {
  const DemoTrashRepository({this.items});

  final List<TrashItem>? items;

  @override
  List<TrashItem> getTrashItems() => items ?? demoTrashItems;
}

class DemoSearchIndex {
  DemoSearchIndex._();

  static const List<String> recentSearches = <String>[
    'Invoice',
    'Passport',
    'Rent agreement',
    'Tax receipt',
  ];

  static const DemoHomeRepository _homeRepo = DemoHomeRepository();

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

  static const Map<String, List<MockOcrSnippet>> ocrSnippetsByDoc =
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

    return <SearchIndexEntry>[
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
      for (final ScanDocument doc in docs)
        SearchIndexEntry(
          id: doc.id,
          title: doc.title,
          folderId: _docFolderIds[doc.id] ?? 'folder_client_files',
          folderName:
              folderById[_docFolderIds[doc.id]]?.name ?? 'Client Files',
          modifiedAt: doc.modifiedAt,
          pageCount: doc.pageCount,
          isIdCard: doc.thumbnailVariant == MockDocumentVariant.idCard,
          isFavorite: doc.isFavorite,
          tags: _docTags[doc.id] ?? const <String>[],
          ocrSnippets: ocrSnippetsByDoc[doc.id] ?? const <MockOcrSnippet>[],
          variant: doc.thumbnailVariant,
        ),
      SearchIndexEntry(
        id: 'doc_inv_oct',
        title: 'Invoice_Oct_Consulting',
        folderId: 'folder_client_files',
        folderName: 'Client Files',
        modifiedAt: DateTime(2026, 11, 4),
        pageCount: 2,
        variant: MockDocumentVariant.invoice,
      ),
      SearchIndexEntry(
        id: 'doc_inv_elec',
        title: 'Electricity_Invoice_Sep',
        folderId: 'folder_property_docs',
        folderName: 'Property Docs',
        modifiedAt: DateTime(2026, 10, 30),
        pageCount: 1,
        variant: MockDocumentVariant.receipt,
      ),
    ];
  }
}
