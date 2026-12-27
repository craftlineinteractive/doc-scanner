import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../camera/application/camera_mode.dart';
import '../../camera/application/camera_settings.dart';
import '../../camera/application/camera_settings_provider.dart';
import '../../camera/application/live_camera_provider.dart' show captureFilter;
import '../../home/application/home_providers.dart';
import '../../home/domain/library_types.dart';
import '../../scan_review/application/save_scan.dart' show sizeForQuality;
import '../domain/document_importer.dart';
import '../domain/import_rules.dart';

/// Provider supplying importable file candidates (empty in production).
final Provider<ImportRepository> importRepositoryProvider =
    Provider<ImportRepository>((Ref ref) => const EmptyImportRepository());

/// Real [DocumentImporter], overridden only in `productionOverrides`.
final Provider<DocumentImporter?> productionDocumentImporterProvider =
    Provider<DocumentImporter?>((Ref ref) => null);

/// Imports real files, or `null` in demo mode.
final Provider<DocumentImporter?> documentImporterProvider =
    Provider<DocumentImporter?>(
      (Ref ref) => ref.watch(libraryUseDemoModeProvider)
          ? null
          : ref.watch(productionDocumentImporterProvider),
    );

/// How imports are treated, from the camera settings.
ImportSettings importSettingsOf(
  CameraSettings settings, {
  String? folderId,
}) => ImportSettings(
  folderId: folderId,
  autoCrop: settings.autoCrop,
  filter: captureFilter(CameraMode.document, settings),
  size: sizeForQuality(settings.scanQuality),
);

/// How far an import is; `null` while none runs.
typedef ImportProgress = ({int file, int files, double part});

/// What became of a batch.
class ImportReport {
  const ImportReport({
    required this.saved,
    required this.failed,
    this.isCancelled = false,
  });

  final List<ScanDocument> saved;
  final List<RejectedImport> failed;
  final bool isCancelled;
}

/// Imports files one after the other. A bad file never stops the others.
class ImportRunner extends Notifier<ImportProgress?> {
  @override
  ImportProgress? build() => null;

  Future<ImportReport> run(
    List<AcceptedImport> items, {
    required CancellationToken cancel,
    String? folderId,
  }) async {
    final DocumentImporter? importer = ref.read(documentImporterProvider);
    final List<ScanDocument> saved = <ScanDocument>[];
    final List<RejectedImport> failed = <RejectedImport>[];
    if (importer == null || state != null) {
      return ImportReport(saved: saved, failed: failed, isCancelled: true);
    }
    final ImportSettings settings = importSettingsOf(
      ref.read(cameraSettingsProvider),
      folderId: folderId,
    );
    try {
      for (int i = 0; i < items.length; i++) {
        final AcceptedImport item = items[i];
        state = (file: i, files: items.length, part: 0);
        try {
          saved.add(
            await importer.import(
              item,
              settings,
              cancel: cancel,
              onProgress: (int done, int all) {
                if (ref.mounted) {
                  state = (file: i, files: items.length, part: done / all);
                }
              },
            ),
          );
        } on ImportNotPossible catch (e) {
          failed.add(RejectedImport(name: item.sourceName, reason: e.reason));
        } on AppException catch (e) {
          if (e.failure is CancelledFailure) {
            return ImportReport(
              saved: saved,
              failed: failed,
              isCancelled: true,
            );
          }
          final bool isFull = e.failure is StorageFullFailure;
          // The rest would fail the same way.
          for (final AcceptedImport rest in isFull
              ? items.sublist(i)
              : <AcceptedImport>[item]) {
            failed.add(
              RejectedImport(
                name: rest.sourceName,
                reason: userMessage(e.failure).title,
              ),
            );
          }
          if (isFull) break;
        }
      }
      return ImportReport(saved: saved, failed: failed);
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

final NotifierProvider<ImportRunner, ImportProgress?> importRunnerProvider =
    NotifierProvider<ImportRunner, ImportProgress?>(ImportRunner.new);
