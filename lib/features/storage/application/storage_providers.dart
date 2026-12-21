import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers/vault_providers.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/storage/vault_maintenance.dart';
import '../../home/application/home_providers.dart';
import '../../home/application/library_store.dart';
import '../../local_backup/application/local_backup_providers.dart';
import '../../local_backup/domain/local_backup_rules.dart';
import '../../ocr_languages/application/ocr_language_providers.dart';
import '../../ocr_languages/domain/language_rules.dart';
import '../../trash/application/trash_providers.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/storage_usage.dart';
import 'storage_telemetry_provider.dart';

/// Initial cache size in MB (0.0 in production; seeded only in demo mode).
final Provider<double> storageInitialCacheMbProvider = Provider<double>(
  (Ref ref) => 0.0,
);

class StorageMockMutableState {
  const StorageMockMutableState({
    this.cacheMb = 0.0,
    this.localBackupsMb = 0.0,
  });

  final double cacheMb;
  final double localBackupsMb;

  StorageMockMutableState copyWith({
    double? cacheMb,
    double? localBackupsMb,
  }) {
    return StorageMockMutableState(
      cacheMb: cacheMb ?? this.cacheMb,
      localBackupsMb: localBackupsMb ?? this.localBackupsMb,
    );
  }
}

class StorageController extends Notifier<StorageMockMutableState> {
  @override
  StorageMockMutableState build() {
    return StorageMockMutableState(
      cacheMb: ref.watch(storageInitialCacheMbProvider),
    );
  }

  /// Clears OS temporary cache contents via [VaultMaintenance.clearCache] when
  /// running outside demo mode; keeps numbers unchanged if clearing fails.
  Future<bool> clearCache() async {
    if (ref.read(storageUseFixedDemoValuesProvider)) {
      state = state.copyWith(cacheMb: 0.0);
      return true;
    }

    try {
      final VaultMaintenance maintenance = await ref.read(
        vaultMaintenanceProvider.future,
      );
      final CacheClearReport report = await maintenance.clearCache();
      if (!report.succeeded) {
        return false;
      }
      ref.read(storageTelemetryProvider.notifier).setCacheBytes(0);
      state = state.copyWith(cacheMb: 0.0);
      return true;
    } on UnimplementedError {
      ref.read(storageTelemetryProvider.notifier).setCacheBytes(0);
      state = state.copyWith(cacheMb: 0.0);
      return true;
    }
  }

  void setMockSizes({double? cacheMb, double? localBackupsMb}) {
    state = state.copyWith(
      cacheMb: cacheMb,
      localBackupsMb: localBackupsMb,
    );
  }
}

final storageControllerProvider =
    NotifierProvider<StorageController, StorageMockMutableState>(
      StorageController.new,
    );

/// Live active library byte size (`SUM(sizeBytes)` on active SQLite documents).
final StreamProvider<int> libraryActiveBytesProvider = StreamProvider<int>((
  Ref ref,
) {
  return ref.watch(libraryRepositoryProvider).watchTotalActiveSizeBytes();
});

/// Live trashed library byte size (`SUM(sizeBytes)` on trashed SQLite docs).
final StreamProvider<int> libraryTrashedBytesProvider = StreamProvider<int>((
  Ref ref,
) {
  return ref.watch(libraryRepositoryProvider).watchTotalTrashedSizeBytes();
});

final storageUsageProvider = Provider<StorageUsage>((Ref ref) {
  final bool useFixedDemo = ref.watch(storageUseFixedDemoValuesProvider);
  final LibraryState library = ref.watch(libraryStoreProvider);
  final int? activeBytes = ref.watch(libraryActiveBytesProvider).asData?.value;
  final double docsMb = !useFixedDemo && activeBytes != null
      ? (activeBytes / (1024.0 * 1024.0))
      : library.documents.fold<double>(
          0.0,
          (double sum, ScanDocument d) => sum + d.sizeMb,
        );

  final languages = ref.watch(ocrLanguagesProvider);
  final double ocrMb = LanguageRules.storageUsedMb(languages).toDouble();

  final TrashState trash = ref.watch(trashProvider);
  final int? trashedBytes =
      ref.watch(libraryTrashedBytesProvider).asData?.value;
  final double trashMb = useFixedDemo
      ? trash.items.fold<double>(
          0.0,
          (double sum, TrashItem item) => sum + ((item.pageCount ?? 0) * 0.35),
        )
      : ((trashedBytes ?? 0) / (1024.0 * 1024.0));

  final StorageMockMutableState mock = ref.watch(storageControllerProvider);
  final int telemetryCacheBytes = ref.watch(
    storageTelemetryProvider.select((StorageTelemetryState s) => s.cacheBytes),
  );
  final double effectiveCacheMb = useFixedDemo
      ? mock.cacheMb
      : (telemetryCacheBytes / (1024.0 * 1024.0));

  final List<LocalBackup> localBackups = ref.watch(localBackupsProvider);
  final double localBackupsMb = localBackups.fold<double>(
    0.0,
    (double sum, LocalBackup b) => sum + b.sizeMb,
  );

  return StorageUsage(
    documentsMb: docsMb,
    ocrLanguagesMb: ocrMb,
    cacheMb: effectiveCacheMb,
    trashMb: trashMb,
    localBackupsMb: mock.localBackupsMb > 0
        ? mock.localBackupsMb
        : localBackupsMb,
  );
});
