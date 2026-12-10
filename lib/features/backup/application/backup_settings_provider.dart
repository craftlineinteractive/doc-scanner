import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/backup_settings.dart';

/// Manages in-memory Backup & Sync settings (Wi-Fi only & auto frequency).
class BackupSettingsNotifier extends Notifier<BackupSettings> {
  @override
  BackupSettings build() => const BackupSettings();

  void setWifiOnly(bool value) {
    state = state.copyWith(wifiOnly: value);
  }

  void toggleWifiOnly() {
    state = state.copyWith(wifiOnly: !state.wifiOnly);
  }

  void setFrequency(AutoBackupFrequency frequency) {
    state = state.copyWith(frequency: frequency);
  }
}

/// Provider exposing the active [BackupSettings].
final NotifierProvider<BackupSettingsNotifier, BackupSettings>
backupSettingsProvider =
    NotifierProvider<BackupSettingsNotifier, BackupSettings>(
      BackupSettingsNotifier.new,
    );
