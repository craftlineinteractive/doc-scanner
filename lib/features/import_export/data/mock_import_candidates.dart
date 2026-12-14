import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/import_rules.dart';

class MockImportRepository implements ImportRepository {
  const MockImportRepository();

  @override
  List<ImportCandidate> loadCandidates() => const <ImportCandidate>[
    ImportCandidate(id: 'imp_1', name: 'Contract_Signed.pdf', sizeMb: 2.4),
    ImportCandidate(id: 'imp_2', name: 'Receipt_Scan.jpg', sizeMb: 1.2),
    ImportCandidate(id: 'imp_3', name: 'Archive_Bundle.zip', sizeMb: 5.0),
    ImportCandidate(
      id: 'imp_4',
      name: 'Architectural_Drawings.pdf',
      sizeMb: 250.0,
    ),
    ImportCandidate(id: 'imp_5', name: 'ID_Front.png', sizeMb: 0.8),
    ImportCandidate(id: 'imp_6', name: 'Contract_Signed.pdf', sizeMb: 1.9),
  ];
}

class EmptyImportRepository implements ImportRepository {
  const EmptyImportRepository();

  @override
  List<ImportCandidate> loadCandidates() => const <ImportCandidate>[];
}

final Provider<ImportRepository> importRepositoryProvider =
    Provider<ImportRepository>((Ref ref) => const MockImportRepository());
