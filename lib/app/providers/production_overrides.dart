import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart' show Ref;
import 'package:flutter_riverpod/misc.dart' show Override;
import '../../core/config/app_version_info.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_opener.dart';
import '../../core/database/database_provider.dart';
import '../../core/logging/app_logger.dart';
import '../../core/storage/app_directories.dart';
import '../../core/storage/method_channel_free_space.dart';
import '../../core/utils/clock_provider.dart';
import '../../core/utils/serial_write_queue.dart';
import '../../features/home/application/home_providers.dart';
import '../../features/home/data/database_library_repository.dart';
import '../../features/library/application/thumbnail_provider.dart';
import '../../features/library/data/database_thumbnail_repository.dart';
import '../../features/camera/application/live_camera_provider.dart';
import '../../features/camera/data/native_scan_camera.dart';
import '../../features/scan_review/application/scan_draft_provider.dart';
import '../../features/scan_review/data/file_scan_draft_store.dart';
import '../../features/settings/application/settings_coordinator.dart';
import '../../features/settings/data/database_settings_store.dart';
import '../../features/system_states/application/network_providers.dart';
import '../../features/system_states/application/permission_service_provider.dart';
import '../../features/system_states/data/permission_handler_service.dart';
import '../../features/system_states/data/plugin_connectivity_service.dart';
import '../../features/tags/application/tags_store.dart';
import '../../features/tags/data/database_tags_repository.dart';
import '../../features/trash/application/trash_providers.dart';
import '../../features/trash/data/database_trash_repository.dart';
import '../../features/scan_review/application/scan_saver_provider.dart';
import '../../features/scan_review/data/database_scan_saver.dart';
import '../../features/document_viewer/application/stored_pages_provider.dart';
import '../../features/document_viewer/data/database_stored_pages.dart';
import '../../core/platform/native_device_files.dart';
import '../../features/export/application/export_controller.dart';
import '../../features/export/data/file_document_exporter.dart';
import '../../features/import_export/application/import_providers.dart';
import '../../features/import_export/data/device_document_importer.dart';
import '../../features/import_export/data/pdfium_reader.dart';
import '../../features/system_states/application/device_files_provider.dart';
import '../bootstrap.dart';
import 'sample_library.dart';
import 'scan_engine_provider.dart';
import 'vault_providers.dart';

/// Single composition-root registry mapping domain interfaces to real
/// production data implementations.
///
/// RECIPE FOR ALL LATER LOGIC PROMPTS:
/// 1. Define the abstract interface in `lib/features/<feature>/domain/`.
/// 2. Implement the real data source in `lib/features/<feature>/data/`.
/// 3. Register the provider override ONLY here in `productionOverrides`.
/// 4. NEVER import any `data/` file from `presentation/`.
List<Override> productionOverrides(AppBootstrapResult result) {
  return <Override>[
    appVersionProvider.overrideWithValue(result.versionInfo),
    appLoggerProvider.overrideWithValue(AppLogger.instance),
    appDatabaseProvider.overrideWith((Ref ref) {
      final AppDatabase db = DatabaseOpener.openProduction();
      final SerialWriteQueue writeQueue = ref.read(libraryWriteQueueProvider);
      ref.onDispose(
        () => DatabaseOpener.scheduleProductionClose(
          db,
          waitFor: () => writeQueue.idle,
        ),
      );
      return db;
    }),
    initialFirstFrameSettingsProvider.overrideWithValue(
      result.bootSettings.values,
    ),
    initialFirstRunReadFailedProvider.overrideWithValue(
      result.bootSettings.readFailed,
    ),
    productionSettingsStoreProvider.overrideWith((Ref ref) {
      final DatabaseSettingsStore store = DatabaseSettingsStore(
        db: ref.watch(appDatabaseProvider),
        writeQueue: ref.watch(libraryWriteQueueProvider),
      );
      ref.onDispose(store.dispose);
      return store;
    }),
    appDirectoriesProvider.overrideWith(
      (Ref ref) => AppDirectories.resolveProduction(),
    ),
    freeSpaceSourceProvider.overrideWithValue(
      const MethodChannelFreeSpaceSource(),
    ),
    referencedPathsSourceProvider.overrideWith(
      (Ref ref) => DbReferencedPathsSource(ref.watch(appDatabaseProvider)),
    ),
    productionPermissionServiceProvider.overrideWith(
      (Ref ref) =>
          PermissionHandlerService(logger: ref.watch(appLoggerProvider)),
    ),
    productionConnectivityServiceProvider.overrideWith((Ref ref) {
      final PluginConnectivityService service =
          PluginConnectivityService.device(logger: ref.watch(appLoggerProvider));
      ref.onDispose(service.dispose);
      return service;
    }),
    productionScanCameraProvider.overrideWith((Ref ref) => NativeScanCamera()),
    productionScanDraftStoreProvider.overrideWith(
      (Ref ref) => FileScanDraftStore(
        () async => (await ref.read(appDirectoriesProvider.future)).supportDir,
        freeSpace: ref.watch(freeSpaceSourceProvider),
      ),
    ),
    productionStoredPagesProvider.overrideWith(
      (Ref ref) => DatabaseStoredPages(
        db: ref.watch(appDatabaseProvider),
        vault: () => ref.read(vaultProvider.future),
        engine: ref.watch(scanEngineProvider),
      ),
    ),
    productionDeviceFilesProvider.overrideWithValue(const NativeDeviceFiles()),
    productionDocumentExporterProvider.overrideWith(
      (Ref ref) => FileDocumentExporter(
        pages: ref.watch(productionStoredPagesProvider)!,
        engine: ref.watch(scanEngineProvider),
        device: const NativeDeviceFiles(),
        cacheDir: () async =>
            (await ref.read(appDirectoriesProvider.future)).cacheDir,
      ),
    ),
    productionDocumentImporterProvider.overrideWith(
      (Ref ref) => DeviceDocumentImporter(
        device: const NativeDeviceFiles(),
        engine: ref.watch(scanEngineProvider),
        pdf: const PdfiumReader(),
        saver: ref.watch(productionScanSaverProvider)!,
        cacheDir: () async =>
            (await ref.read(appDirectoriesProvider.future)).cacheDir,
      ),
    ),
    productionScanSaverProvider.overrideWith(
      (Ref ref) => DatabaseScanSaver(
        library: ref.watch(libraryRepositoryProvider),
        vault: () => ref.read(vaultProvider.future),
        engine: ref.watch(scanEngineProvider),
      ),
    ),
    startupTempCleanupDelayProvider.overrideWithValue(
      const Duration(seconds: 10),
    ),
    productionLibraryRepositoryProvider.overrideWith((Ref ref) {
      final AppDatabase db = ref.watch(appDatabaseProvider);
      final DatabaseLibraryRepository repo = DatabaseLibraryRepository(
        db: db,
        vaultResolver: () => ref.read(vaultProvider.future),
        writeQueue: ref.watch(libraryWriteQueueProvider),
        clock: ref.watch(clockProvider),
        perFileDelayReader: () => ref.read(libraryOpsPerFileDelayProvider),
      );
      ref.onDispose(repo.dispose);
      // First in the queue, so nothing the user does comes before it.
      ref
          .read(libraryWriteQueueProvider)
          .run(
            'library.sample',
            () => addSampleLibraryOnce(
              db: db,
              vault: () => ref.read(vaultProvider.future),
              page: () async => (await rootBundle.load(
                'assets/images/sample_page.jpg',
              )).buffer.asUint8List(),
            ),
          )
          .ignore();
      return repo;
    }),
    thumbnailRepositoryProvider.overrideWith(
      (Ref ref) => DatabaseThumbnailRepository(
        db: ref.watch(appDatabaseProvider),
        vault: () => ref.read(vaultProvider.future),
        engine: ref.watch(scanEngineProvider),
      ),
    ),
    productionTagsRepositoryProvider.overrideWith((Ref ref) {
      final DatabaseTagsRepository repo = DatabaseTagsRepository(
        db: ref.watch(appDatabaseProvider),
        writeQueue: ref.watch(libraryWriteQueueProvider),
        clock: ref.watch(clockProvider),
      );
      ref.onDispose(repo.dispose);
      return repo;
    }),
    productionTrashRepositoryProvider.overrideWith((Ref ref) {
      final DatabaseTrashRepository repo = DatabaseTrashRepository(
        db: ref.watch(appDatabaseProvider),
        vaultResolver: () => ref.read(vaultProvider.future),
        writeQueue: ref.watch(libraryWriteQueueProvider),
        clock: ref.watch(clockProvider),
        perFileDelayReader: () => ref.read(trashOpsPerFileDelayProvider),
      );
      ref.onDispose(repo.dispose);
      return repo;
    }),
  ];
}
