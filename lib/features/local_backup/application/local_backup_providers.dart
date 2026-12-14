import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app_lock/application/app_lock_providers.dart';
import '../../home/application/library_store.dart';
import '../../storage/domain/storage_usage.dart';
import '../data/mock_local_backups.dart';
import '../domain/local_backup_rules.dart';

final Provider<LocalBackupRepository> localBackupRepositoryProvider =
    Provider<LocalBackupRepository>((Ref ref) => const MockLocalBackupRepository());

class LocalBackupSettingsNotifier extends Notifier<LocalBackupSettings> {
  @override
  LocalBackupSettings build() => const LocalBackupSettings();

  void setFrequency(LocalAutoBackupFrequency freq) {
    state = state.copyWith(autoFrequency: freq);
  }

  void setKeepCount(int count) {
    if (!validateKeepCount(count)) return;
    state = state.copyWith(keepCount: count);
  }

  void reset() {
    state = const LocalBackupSettings();
  }
}

final NotifierProvider<LocalBackupSettingsNotifier, LocalBackupSettings>
localBackupSettingsProvider =
    NotifierProvider<LocalBackupSettingsNotifier, LocalBackupSettings>(
      LocalBackupSettingsNotifier.new,
    );

class LocalBackupsNotifier extends Notifier<List<LocalBackup>> {
  int _seq = 100;

  @override
  List<LocalBackup> build() {
    return ref.watch(localBackupRepositoryProvider).loadInitial();
  }

  /// Prepends a new backup built from current library totals and prunes oldest
  /// entries beyond [LocalBackupSettings.keepCount]. Returns pruned backups.
  ({LocalBackup created, List<LocalBackup> pruned}) createBackup() {
    final DateTime now = ref.read(clockProvider)();
    final LibraryState library = ref.read(libraryStoreProvider);
    final double docsMb = library.documents.fold<double>(
      0.0,
      (double s, d) => s + d.sizeMb,
    );
    final double estMb = estimateBackupSizeMb(docsMb);
    final LocalBackup entry = LocalBackup(
      id: 'lb_gen_${++_seq}',
      fileName: backupFileName(now),
      createdLabel: 'Just now',
      sizeMb: estMb,
      documentCount: library.documents.length,
    );

    final int keep = ref.read(localBackupSettingsProvider).keepCount;
    final List<LocalBackup> combined = <LocalBackup>[entry, ...state];
    final List<LocalBackup> pruned = backupsToPrune(combined, keep);
    final Set<String> prunedIds = pruned.map((LocalBackup b) => b.id).toSet();
    state = combined
        .where((LocalBackup b) => !prunedIds.contains(b.id))
        .toList(growable: false);
    return (created: entry, pruned: pruned);
  }

  void deleteBackup(String id) {
    state = state.where((LocalBackup b) => b.id != id).toList(growable: false);
  }

  String totalSizeLabel() {
    final double total = state.fold<double>(
      0.0,
      (double s, LocalBackup b) => s + b.sizeMb,
    );
    return formatSize(total);
  }
}

final NotifierProvider<LocalBackupsNotifier, List<LocalBackup>>
localBackupsProvider =
    NotifierProvider<LocalBackupsNotifier, List<LocalBackup>>(
      LocalBackupsNotifier.new,
    );
