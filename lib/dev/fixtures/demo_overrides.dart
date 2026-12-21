import 'package:flutter_riverpod/misc.dart' show Override;
import '../../app/providers/vault_providers.dart';
import '../../features/backup/application/backup_controller.dart';
import '../../features/document_viewer/application/viewer_providers.dart';
import '../../features/drawer/application/drawer_providers.dart';
import '../../features/export/application/export_options_provider.dart';
import '../../features/home/application/home_providers.dart';
import '../../features/home/domain/home_repository.dart';
import '../../features/import_export/application/import_providers.dart';
import '../../features/local_backup/application/local_backup_providers.dart';
import '../../features/ocr/application/ocr_providers.dart';
import '../../features/ocr_languages/application/ocr_language_providers.dart';
import '../../features/pdf_tools/application/pdf_viewer_providers.dart';
import '../../features/pdf_tools/application/tool_source_providers.dart';
import '../../features/qr/application/qr_history_provider.dart';
import '../../features/scan_review/application/scan_session_provider.dart';
import '../../features/search/application/search_providers.dart';
import '../../features/settings/application/settings_sub_providers.dart';
import '../../features/signature/application/saved_signatures_provider.dart';
import '../../features/storage/application/storage_providers.dart';
import '../../features/storage/application/storage_telemetry_provider.dart';
import '../../features/tags/application/tags_store.dart';
import '../../features/trash/application/trash_providers.dart';
import '../demo_data_scope.dart';
import 'demo_backup_settings_fixtures.dart';
import 'demo_home_fixtures.dart';
import 'demo_lock_fixtures.dart';
import 'demo_ocr_fixtures.dart';
import 'demo_pdf_fixtures.dart';
import 'demo_qr_signature_fixtures.dart';
import 'demo_viewer_fixtures.dart';

class _DemoHomeRepositoryNotifier extends HomeRepositoryNotifier {
  @override
  HomeRepository build() => const DemoHomeRepository();
}

/// Complete list of Riverpod provider overrides enabling rich demo data for
/// UI Gallery previews and widget tests. Never applied in release builds.
List<Override> demoOverrides() {
  return <Override>[
    demoDataProvider.overrideWithValue(true),
    homeRepositoryProvider.overrideWith(_DemoHomeRepositoryNotifier.new),
    tagsRepositoryProvider.overrideWithValue(const DemoTagsRepository()),
    trashRepositoryProvider.overrideWithValue(const DemoTrashRepository()),
    savedDocumentsProvider.overrideWith(DemoSavedDocumentsNotifier.new),
    documentFixtureIdsProvider.overrideWithValue(kDemoFixtureDocIds),
    scanSessionProvider.overrideWith(DemoScanSessionNotifier.new),
    pdfViewerDocumentProvider.overrideWithValue(
      const PdfViewerDocumentData(
        docId: DemoPdfDocument.docId,
        fileName: DemoPdfDocument.fileName,
        pages: DemoPdfDocument.pages,
      ),
    ),
    pdfToolsRepositoryProvider.overrideWithValue(
      const DemoPdfToolsRepository(),
    ),
    pdfPasswordCheckerProvider.overrideWithValue(
      const DemoPdfPasswordChecker(),
    ),
    textToPdfSampleProvider.overrideWithValue(kDemoTextToPdfSample),
    exportDefaultContextProvider.overrideWithValue(kDemoExportContext),
    exportDefaultFileNameProvider.overrideWithValue(
      kDemoExportOptions.fileName,
    ),
    exportPreviewResultProvider.overrideWithValue(kDemoExportPreviewResult),
    ocrProvider.overrideWith(DemoOcrNotifier.new),
    ocrLanguageRepositoryProvider.overrideWithValue(
      const DemoOcrLanguageRepository(),
    ),
    signatureRepositoryProvider.overrideWithValue(
      const DemoSignatureRepository(),
    ),
    qrHistoryRepositoryProvider.overrideWithValue(
      const DemoQrHistoryRepository(),
    ),
    qrScannerPayloadsProvider.overrideWithValue(kDemoQrScannerPayloads),
    searchDemoEntriesProvider.overrideWithValue(DemoSearchIndex.buildIndex()),
    searchDemoOcrSnippetsProvider.overrideWithValue(
      DemoSearchIndex.ocrSnippetsByDoc,
    ),
    initialRecentSearchesProvider.overrideWithValue(
      DemoSearchIndex.recentSearches,
    ),
    recentlyOpenedOverrideProvider.overrideWithValue(
      DemoSearchIndex.recentlyOpenedDocuments(),
    ),
    savedEmailsRepositoryProvider.overrideWithValue(
      const DemoSavedEmailsRepository(),
    ),
    backupRepositoryProvider.overrideWithValue(const DemoBackupRepository()),
    localBackupRepositoryProvider.overrideWithValue(
      const DemoLocalBackupRepository(),
    ),
    importRepositoryProvider.overrideWithValue(const DemoImportRepository()),
    storageInitialCacheMbProvider.overrideWithValue(kDemoCacheMb),
    storageUseFixedDemoValuesProvider.overrideWithValue(true),
    disableStartupMaintenanceProvider.overrideWithValue(true),
    drawerUserProvider.overrideWith(DemoSignedInDrawerUserNotifier.new),
  ];
}
