import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app_lock/application/app_lock_providers.dart';
import '../../home/application/library_store.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../../storage/domain/storage_usage.dart';
import '../domain/local_backup_rules.dart';

final Provider<LocalBackupRepository> localBackupRepositoryProvider =
    Provider<LocalBackupRepository>(
      (Ref ref) => const EmptyLocalBackupRepository(),
    );

class LocalBackupSettingsNotifier extends Notifier<LocalBackupSettings> {
  @override
  LocalBackupSettings build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeLocalBackupSettings();
  }

  void setFrequency(LocalAutoBackupFrequency freq) {
    state = state.copyWith(autoFrequency: freq);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.localBackupFrequency,
          SettingsCodec.writeEnum(freq, SettingsCodec.localBackupFreqToKey),
        );
  }

  void setKeepCount(int count) {
    if (!validateKeepCount(count)) return;
    state = state.copyWith(keepCount: count);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.localBackupKeepCount,
          SettingsCodec.writeInt(count),
        );
  }

  void reset() {
    state = const LocalBackupSettings();
    ref.read(settingsCoordinatorProvider).scheduleBatch(<String, String>{
      SettingKeys.localBackupFrequency: SettingsCodec.writeEnum(
        LocalAutoBackupFrequency.off,
        SettingsCodec.localBackupFreqToKey,
      ),
      SettingKeys.localBackupKeepCount: SettingsCodec.writeInt(5),
    });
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
