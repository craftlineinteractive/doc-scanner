import '../../pdf_tools/domain/pdf_tools_repository.dart';

const int kMaxImportBatchFiles = 100;
const double kMaxImportFileMb = 200.0;
const Set<String> kAllowedImportExtensions = <String>{
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'heif',
  'avif',
};

/// File candidate selected for import.
class ImportCandidate {
  const ImportCandidate({
    required this.id,
    required this.name,
    required this.sizeMb,
    this.mime,
  });

  final String id;
  final String name;
  final double sizeMb;

  /// Type told by the other app; it counts more than the name.
  final String? mime;
}

/// Validated candidate ready to add to the library.
class AcceptedImport {
  const AcceptedImport({
    required this.finalTitle,
    required this.sourceName,
    required this.sizeMb,
    required this.isImage,
    this.id = '',
  });

  /// [ImportCandidate.id] it came from.
  final String id;

  final String finalTitle;
  final String sourceName;
  final double sizeMb;
  final bool isImage;
}

/// Rejected candidate with user-facing failure reason.
class RejectedImport {
  const RejectedImport({required this.name, required this.reason});

  final String name;
  final String reason;
}

/// Result of validating an import batch.
class ImportBatchPlan {
  const ImportBatchPlan({required this.accepted, required this.rejected});

  final List<AcceptedImport> accepted;
  final List<RejectedImport> rejected;
}

/// Validates [candidates] for type, size, count limit (100), and deduplicates
/// accepted base names inside the batch via [uniqueName].
ImportBatchPlan validateImportBatch(List<ImportCandidate> candidates) {
  final List<AcceptedImport> accepted = <AcceptedImport>[];
  final List<RejectedImport> rejected = <RejectedImport>[];
  final List<String> seenTitles = <String>[];

  for (int i = 0; i < candidates.length; i++) {
    final ImportCandidate item = candidates[i];
    if (i >= kMaxImportBatchFiles) {
      rejected.add(
        RejectedImport(name: item.name, reason: 'Too many files (max 100)'),
      );
      continue;
    }

    if (item.sizeMb <= 0) {
      rejected.add(RejectedImport(name: item.name, reason: 'Empty file'));
      continue;
    }

    if (item.sizeMb > kMaxImportFileMb) {
      rejected.add(
        RejectedImport(name: item.name, reason: 'File is larger than 200 MB'),
      );
      continue;
    }

    final int dotIdx = item.name.lastIndexOf('.');
    final String ext =
        dotIdx > 0 && dotIdx < item.name.length - 1
            ? item.name.substring(dotIdx + 1).toLowerCase()
            : '';
    final String mime = item.mime ?? '';
    if (!kAllowedImportExtensions.contains(ext) &&
        mime != 'application/pdf' &&
        !mime.startsWith('image/')) {
      rejected.add(
        RejectedImport(name: item.name, reason: 'Unsupported file type'),
      );
      continue;
    }

    final String base = dotIdx > 0 ? item.name.substring(0, dotIdx) : item.name;
    final String finalTitle = uniqueName(base, seenTitles);
    seenTitles.add(finalTitle);

    accepted.add(
      AcceptedImport(
        finalTitle: finalTitle,
        sourceName: item.name,
        sizeMb: item.sizeMb,
        isImage: ext != 'pdf' && mime != 'application/pdf',
        id: item.id,
      ),
    );
  }

  return ImportBatchPlan(
    accepted: List<AcceptedImport>.unmodifiable(accepted),
    rejected: List<RejectedImport>.unmodifiable(rejected),
  );
}

/// Summary text displayed in the import confirmation dialog.
String summaryText(ImportBatchPlan plan) {
  final int ok = plan.accepted.length;
  final String fileWord = ok == 1 ? 'file' : 'files';
  return '$ok $fileWord will be imported, ${plan.rejected.length} skipped';
}

/// Repository abstraction providing import candidates.
abstract class ImportRepository {
  List<ImportCandidate> loadCandidates();
}

/// Production empty [ImportRepository].
class EmptyImportRepository implements ImportRepository {
  const EmptyImportRepository();

  @override
  List<ImportCandidate> loadCandidates() => const <ImportCandidate>[];
}
