import '../../../core/models/scan_document.dart';
import '../../../core/models/scan_folder.dart';
import '../domain/home_repository.dart';

/// Production default [HomeRepository] starting empty until local storage loads.
class InMemoryHomeRepository implements HomeRepository {
  const InMemoryHomeRepository();

  @override
  List<ScanFolder> folders() => const <ScanFolder>[];

  @override
  List<ScanDocument> documents() => const <ScanDocument>[];

  @override
  List<ScanDocument> folderDocuments() => const <ScanDocument>[];
}
