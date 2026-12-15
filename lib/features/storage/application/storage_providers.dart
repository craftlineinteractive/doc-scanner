import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/scan_document.dart';
import '../../home/application/library_store.dart';
import '../../local_backup/application/local_backup_providers.dart';
import '../../local_backup/domain/local_backup_rules.dart';
import '../../ocr_languages/application/ocr_language_providers.dart';
import '../../ocr_languages/domain/language_rules.dart';
import '../../trash/application/trash_providers.dart';
import '../../trash/domain/trash_item.dart';
import '../domain/storage_usage.dart';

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

  void clearCache() {
    state = state.copyWith(cacheMb: 0.0);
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

final storageUsageProvider = Provider<StorageUsage>((Ref ref) {
  final LibraryState library = ref.watch(libraryStoreProvider);
  final double docsMb = library.documents.fold<double>(
    0.0,
    (double sum, ScanDocument d) => sum + d.sizeMb,
  );

  final languages = ref.watch(ocrLanguagesProvider);
  final double ocrMb = LanguageRules.storageUsedMb(languages).toDouble();

  final TrashState trash = ref.watch(trashProvider);
  final double trashMb = trash.items.fold<double>(
    0.0,
    (double sum, TrashItem item) => sum + ((item.pageCount ?? 0) * 0.35),
  );

  final StorageMockMutableState mock = ref.watch(storageControllerProvider);
  final List<LocalBackup> localBackups = ref.watch(localBackupsProvider);
  final double localBackupsMb = localBackups.fold<double>(
    0.0,
    (double sum, LocalBackup b) => sum + b.sizeMb,
  );

  return StorageUsage(
    documentsMb: docsMb,
    ocrLanguagesMb: ocrMb,
    cacheMb: mock.cacheMb,
    trashMb: trashMb,
    localBackupsMb: mock.localBackupsMb > 0
        ? mock.localBackupsMb
        : localBackupsMb,
  );
});
