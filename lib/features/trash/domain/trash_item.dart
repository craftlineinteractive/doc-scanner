import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../../../core/widgets/mock/mock_document_page.dart';

/// Represents a deleted document or folder in the trash container.
class TrashItem {
  const TrashItem({
    required this.id,
    required this.title,
    this.isFolder = false,
    this.itemCount,
    this.folderCount = 0,
    this.pageCount,
    this.typeBadge = 'A4 PDF',
    required this.deletedLabel,
    required this.shortDeletedLabel,
    required this.daysLeft,
    this.originalFolderMissing = false,
    this.variant = MockDocumentVariant.invoice,
    this.sourceDocument,
    this.sourceFolder,
    this.sourceFoldersInside,
    this.sourceFolderDocuments,
  });

  final String id;
  final String title;
  final bool isFolder;
  final int? itemCount;

  /// Folders inside a deleted folder; [itemCount] counts its documents.
  final int folderCount;
  final int? pageCount;
  final String typeBadge;
  final String deletedLabel;
  final String shortDeletedLabel;
  final int daysLeft;
  final bool originalFolderMissing;
  final MockDocumentVariant variant;
  final ScanDocument? sourceDocument;
  final ScanFolder? sourceFolder;
  final List<ScanFolder>? sourceFoldersInside;
  final List<ScanDocument>? sourceFolderDocuments;

  TrashItem copyWith({
    String? id,
    String? title,
    bool? isFolder,
    int? itemCount,
    int? folderCount,
    int? pageCount,
    String? typeBadge,
    String? deletedLabel,
    String? shortDeletedLabel,
    int? daysLeft,
    bool? originalFolderMissing,
    MockDocumentVariant? variant,
    ScanDocument? sourceDocument,
    ScanFolder? sourceFolder,
    List<ScanFolder>? sourceFoldersInside,
    List<ScanDocument>? sourceFolderDocuments,
  }) {
    return TrashItem(
      id: id ?? this.id,
      title: title ?? this.title,
      isFolder: isFolder ?? this.isFolder,
      itemCount: itemCount ?? this.itemCount,
      folderCount: folderCount ?? this.folderCount,
      pageCount: pageCount ?? this.pageCount,
      typeBadge: typeBadge ?? this.typeBadge,
      deletedLabel: deletedLabel ?? this.deletedLabel,
      shortDeletedLabel: shortDeletedLabel ?? this.shortDeletedLabel,
      daysLeft: daysLeft ?? this.daysLeft,
      originalFolderMissing:
          originalFolderMissing ?? this.originalFolderMissing,
      variant: variant ?? this.variant,
      sourceDocument: sourceDocument ?? this.sourceDocument,
      sourceFolder: sourceFolder ?? this.sourceFolder,
      sourceFoldersInside: sourceFoldersInside ?? this.sourceFoldersInside,
      sourceFolderDocuments:
          sourceFolderDocuments ?? this.sourceFolderDocuments,
    );
  }
}
