import '../../../core/models/scan_document.dart';
import '../../home/domain/sort_option.dart';

/// Returns favourite documents in [sort] order, newest first by default.
List<ScanDocument> favouriteDocuments(
  List<ScanDocument> allDocuments, {
  SortOption sort = SortOption.dateNewest,
}) => sortDocuments(
  allDocuments.where((ScanDocument d) => d.isFavorite).toList(),
  sort,
);
