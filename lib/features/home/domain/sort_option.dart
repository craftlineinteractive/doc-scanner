import '../../../core/models/scan_document.dart';
import '../../../core/utils/name_validator.dart';
import '../../../core/utils/natural_compare.dart';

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

/// Returns a sorted copy of [docs]. Equal values are ordered by title, then
/// id, so the result never depends on the input order.
List<ScanDocument> sortDocuments(
  List<ScanDocument> docs,
  SortOption option,
) {
  final List<ScanDocument> copy = List<ScanDocument>.from(docs);
  copy.sort((ScanDocument a, ScanDocument b) => compareDocuments(a, b, option));
  return copy;
}

/// Compares two documents for [option]. The database query in
/// `documents_query_helper.dart` uses the same order.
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
      primary = _compareTitles(a, b);
      break;
    case SortOption.nameDesc:
      primary = _compareTitles(b, a);
      break;
    case SortOption.sizeLargest:
      primary = b.sizeMb.compareTo(a.sizeMb);
      break;
    case SortOption.pagesMost:
      primary = b.pageCount.compareTo(a.pageCount);
      break;
  }
  if (primary != 0) return primary;
  final int byTitle = _compareTitles(a, b);
  return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
}

int _compareTitles(ScanDocument a, ScanDocument b) =>
    compareNatural(normalizeNameKey(a.title), normalizeNameKey(b.title));
