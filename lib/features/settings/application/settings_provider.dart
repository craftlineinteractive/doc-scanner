import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/app.dart';
import '../../camera/application/camera_settings_provider.dart';
import '../../local_backup/application/local_backup_providers.dart';
import '../../tags/application/tags_store.dart';
import '../data/mock_settings_repository.dart';
import '../domain/app_language.dart';
import '../domain/app_settings.dart';
import '../domain/settings_codec.dart';
import '../domain/settings_keys.dart';
import '../domain/settings_repository.dart';
import 'settings_coordinator.dart';
import 'settings_sub_providers.dart';

/// Provider exposing the active [SettingsRepository].
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => MockSettingsRepository());

/// StateNotifier managing global app settings and persisting via [SettingsCoordinator].
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeAppSettings();
  }

  void setThemeChoice(ThemeChoice choice) {
    state = state.copyWith(themeChoice: choice);
    final ThemeMode mode = SettingsUiCodec.themeModeFromChoice(choice);
    ref.read(themeModeProvider.notifier).applySyncedThemeMode(mode);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.appThemeChoice,
          SettingsCodec.writeEnum(choice, SettingsCodec.themeChoiceToKey),
        );
  }

  /// Syncs theme choice from [ThemeModeNotifier] without scheduling duplicate write.
  void applySyncedThemeChoice(ThemeChoice choice) {
    state = state.copyWith(themeChoice: choice);
  }

  void setCloudSync(bool value) {
    state = state.copyWith(cloudSyncOn: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.backupCloudSyncOn,
          SettingsCodec.writeBool(value),
        );
  }

  void setDateTimeFormat(SettingsDateTimeFormat format) {
    state = state.copyWith(dateTimeFormat: format);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.homeDateTimeFormat,
          SettingsCodec.writeEnum(format, SettingsCodec.dateTimeToKey),
        );
  }

  void setToolsShortcut(bool value) {
    state = state.copyWith(toolsShortcut: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.homeToolsShortcut,
          SettingsCodec.writeBool(value),
        );
  }

  void setTags(bool value) {
    if (!value) {
      // Dependency rule: turning tags off turns favouriteDocuments off.
      state = state.copyWith(tags: false, favouriteDocuments: false);
      ref.read(settingsCoordinatorProvider).scheduleBatch(<String, String>{
        SettingKeys.homeShowTags: SettingsCodec.writeBool(false),
        SettingKeys.homeShowFavourites: SettingsCodec.writeBool(false),
      });
    } else {
      state = state.copyWith(tags: true);
      ref.read(settingsCoordinatorProvider).scheduleWrite(
            SettingKeys.homeShowTags,
            SettingsCodec.writeBool(true),
          );
    }
  }

  void setFavouriteDocuments(bool value) {
    // Only changeable if tags is enabled.
    if (state.tags) {
      state = state.copyWith(favouriteDocuments: value);
      ref.read(settingsCoordinatorProvider).scheduleWrite(
            SettingKeys.homeShowFavourites,
            SettingsCodec.writeBool(value),
          );
    }
  }

  void setRecentDocuments(bool value) {
    state = state.copyWith(recentDocuments: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.homeShowRecent,
          SettingsCodec.writeBool(value),
        );
  }

  void setRecentOnHomeCount(int count) {
    state = state.copyWith(recentOnHomeCount: count);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.homeRecentCount,
          SettingsCodec.writeInt(count),
        );
  }

  void setNewDocNameFormat(String format) {
    // Never show a template that would silently revert after a restart.
    final String trimmed = format.trim();
    if (!isValidNameFormat(trimmed)) return;
    state = state.copyWith(newDocNameFormat: trimmed);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.documentNameFormat,
          trimmed,
          debounce: kSliderDebounceDuration,
        );
  }

  void setScanQuality(SettingsScanQuality quality) {
    state = state.copyWith(scanQuality: quality);
    ref
        .read(cameraSettingsProvider.notifier)
        .applySyncedScanQuality(
          SettingsUiCodec.cameraQualityFromSettings(quality),
        );
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.documentScanQuality,
          SettingsCodec.writeEnum(quality, SettingsCodec.scanQualityToKey),
        );
  }

  /// Syncs scan quality from [CameraSettingsNotifier] without duplicate write.
  void applySyncedScanQuality(SettingsScanQuality quality) {
    state = state.copyWith(scanQuality: quality);
  }

  void setDefaultColorFilter(String filter) {
    state = state.copyWith(defaultColorFilter: filter);
    ref.read(cameraSettingsProvider.notifier).applySyncedColorFilter(filter);
    final String keyVal =
        SettingsCodec.colorFilterLabelToKey[filter] ?? 'vivid_light';
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.documentDefaultColorFilter,
          keyVal,
        );
  }

  /// Syncs default color filter from [CameraSettingsNotifier] without duplicate write.
  void applySyncedColorFilter(String filter) {
    state = state.copyWith(defaultColorFilter: filter);
  }

  void setAutoSaveToGallery(bool value) {
    state = state.copyWith(autoSaveToGallery: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.documentAutoSaveGallery,
          SettingsCodec.writeBool(value),
        );
  }

  void setSystemCamera(bool value) {
    state = state.copyWith(systemCamera: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraSystemCamera,
          SettingsCodec.writeBool(value),
        );
  }

  void setCameraAsHome(bool value) {
    state = state.copyWith(cameraAsHome: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraCameraAsHome,
          SettingsCodec.writeBool(value),
        );
  }

  void setCaptureSound(bool value) {
    state = state.copyWith(captureSound: value);
    ref.read(cameraSettingsProvider.notifier).applySyncedCaptureSound(value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraCaptureSound,
          SettingsCodec.writeBool(value),
        );
  }

  /// Syncs capture sound from [CameraSettingsNotifier] without duplicate write.
  void applySyncedCaptureSound(bool value) {
    state = state.copyWith(captureSound: value);
  }

  void setVolumeButtonsCapture(bool value) {
    state = state.copyWith(volumeButtonsCapture: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraVolumeButtonsCapture,
          SettingsCodec.writeBool(value),
        );
  }

  void setAppLanguage(String language) {
    final AppLanguage resolved = SettingsCodec.appLanguageForCode(language);
    state = state.copyWith(appLanguage: resolved.englishName);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.appLanguage,
          resolved.code,
        );
  }

  void setAnalytics(bool value) {
    state = state.copyWith(analytics: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.appAnalyticsOptIn,
          SettingsCodec.writeBool(value),
        );
  }

  void setEnableSystemGallery(bool value) {
    state = state.copyWith(enableSystemGallery: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.cameraEnableSystemGallery,
          SettingsCodec.writeBool(value),
        );
  }

  void setFolderNavigationPath(bool value) {
    state = state.copyWith(folderNavigationPath: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.appFolderNavigationPath,
          SettingsCodec.writeBool(value),
        );
  }

  void setOcrLanguage(String language) {
    state = state.copyWith(ocrLanguage: language);
  }

  void resetSettings() {
    state = AppSettings.defaults();
    ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
    ref.read(cameraSettingsProvider.notifier).setCaptureSound(true);
    ref.read(pdfDefaultsProvider.notifier).reset();
    ref.read(localBackupSettingsProvider.notifier).reset();
    ref.read(savedEmailsProvider.notifier).reset();
    ref.read(homeTagFilterProvider.notifier).clear();
  }
}

/// Main provider for [AppSettings].
final NotifierProvider<SettingsNotifier, AppSettings> settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
