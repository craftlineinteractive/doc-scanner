import '../../../core/models/scan_document.dart';

/// Sort modes supported on Home and Folder Detail document lists.
enum SortOption {
  dateNewest(
    label: 'Date modified (newest first)',
    shortLabel: 'Date',
  ),
  dateOldest(
    label: 'Date modified (oldest first)',
    shortLabel: 'Date',
  ),
  nameAsc(
    label: 'Name A to Z',
    shortLabel: 'Name',
  ),
  nameDesc(
    label: 'Name Z to A',
    shortLabel: 'Name',
  ),
  sizeLargest(
    label: 'Size (largest first)',
    shortLabel: 'Size',
  ),
  pagesMost(
    label: 'Page count',
    shortLabel: 'Pages',
  );

  const SortOption({required this.label, required this.shortLabel});

  final String label;
  final String shortLabel;
}

/// Returns a sorted copy of [docs] according to [option], preserving relative
/// stability via secondary comparison on title/id when primary keys tie.
List<ScanDocument> sortDocuments(
  List<ScanDocument> docs,
  SortOption option,
) {
  final List<ScanDocument> copy = List<ScanDocument>.from(docs);
  copy.sort((ScanDocument a, ScanDocument b) => compareDocuments(a, b, option));
  return copy;
}

/// Pure comparator between two [ScanDocument] instances for [option].
int compareDocuments(ScanDocument a, ScanDocument b, SortOption option) {
  final int primary;
  switch (option) {
    case SortOption.dateNewest:
      primary = b.modifiedAt.compareTo(a.modifiedAt);
      break;
    case SortOption.dateOldest:
      primary = a.modifiedAt.compareTo(b.modifiedAt);
      break;
    case SortOption.nameAsc:
      primary = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      break;
    case SortOption.nameDesc:
      primary = b.title.toLowerCase().compareTo(a.title.toLowerCase());
      break;
    case SortOption.sizeLargest:
      primary = b.sizeMb.compareTo(a.sizeMb);
      break;
    case SortOption.pagesMost:
      primary = b.pageCount.compareTo(a.pageCount);
      break;
  }
  if (primary != 0) return primary;
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}
