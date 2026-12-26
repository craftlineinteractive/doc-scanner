import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../domain/backup_settings.dart';

/// Manages Backup & Sync settings (Wi-Fi only & auto frequency).
class BackupSettingsNotifier extends Notifier<BackupSettings> {
  @override
  BackupSettings build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeBackupSettings();
  }

  void setWifiOnly(bool value) {
    state = state.copyWith(wifiOnly: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.backupWifiOnly,
          SettingsCodec.writeBool(value),
        );
  }

  void toggleWifiOnly() => setWifiOnly(!state.wifiOnly);

  void setFrequency(AutoBackupFrequency frequency) {
    state = state.copyWith(frequency: frequency);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.backupFrequency,
          SettingsCodec.writeEnum(frequency, SettingsCodec.backupFreqToKey),
        );
  }
}

/// Provider exposing the active [BackupSettings].
final NotifierProvider<BackupSettingsNotifier, BackupSettings>
backupSettingsProvider =
    NotifierProvider<BackupSettingsNotifier, BackupSettings>(
      BackupSettingsNotifier.new,
    );
