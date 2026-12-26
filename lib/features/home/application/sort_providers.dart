import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../domain/sort_option.dart';

/// Notifier holding the active sort option for a collection.
class SortOptionNotifier extends Notifier<SortOption> {
  SortOptionNotifier([this._settingKey = SettingKeys.homeSortOption]);

  final String _settingKey;

  @override
  SortOption build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeSortOption(_settingKey);
  }

  void setSort(SortOption option) {
    state = option;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          _settingKey,
          SettingsCodec.writeEnum(option, SettingsCodec.sortOptionToKey),
        );
  }
}

/// Active sort option for the Home root document list.
final NotifierProvider<SortOptionNotifier, SortOption> homeSortProvider =
    NotifierProvider<SortOptionNotifier, SortOption>(
      () => SortOptionNotifier(SettingKeys.homeSortOption),
    );

/// Active sort option for the Folder Detail document list.
final NotifierProvider<SortOptionNotifier, SortOption> folderSortProvider =
    NotifierProvider<SortOptionNotifier, SortOption>(
      () => SortOptionNotifier(SettingKeys.folderSortOption),
    );
