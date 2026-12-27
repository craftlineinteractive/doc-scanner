import 'package:flutter/material.dart';

import '../../../core/theme/theme_presets.dart';
import '../../backup/domain/backup_settings.dart';
import '../../camera/application/camera_settings.dart';
import '../../camera/application/flash_mode.dart';
import '../../home/application/home_providers.dart';
import '../../home/domain/sort_option.dart';
import '../../local_backup/domain/local_backup_rules.dart';
import '../../onboarding/application/first_run_provider.dart';
import '../domain/app_settings.dart';
import '../domain/pdf_defaults.dart';
import '../domain/settings_codec.dart';
import '../domain/settings_keys.dart';
import 'settings_coordinator.dart';

final RegExp _ocrLanguageCode = RegExp(r'^[a-zA-Z0-9_-]{2,16}$');

/// Whether [format] is a usable name template: 1..80 visible characters, the
/// same count the edit field enforces.
bool isValidNameFormat(String format) =>
    format.trim().isNotEmpty &&
    format.characters.length <= kNameFormatMaxLength;

/// Pure typed readers turning the coordinator's raw snapshot into provider state.
/// Reading never writes: malformed values only fall back to their defaults.
extension SettingsDecoders on SettingsCoordinator {
  AppSettings decodeAppSettings() {
    final String appLangCode = SettingsCodec.readAppLanguageCode(raw);
    final String resolvedAppLanguage = SettingsCodec.appLanguageForCode(
      appLangCode,
    ).englishName;
    final String filterKey = SettingsCodec.readString(
      raw,
      SettingKeys.documentDefaultColorFilter,
      defaultValue: 'vivid_light',
      isValid: SettingsCodec.colorFilterKeyToLabel.containsKey,
    );
    final String resolvedFilter =
        SettingsCodec.colorFilterKeyToLabel[filterKey] ?? 'Vivid Light';

    return AppSettings(
      themeChoice: SettingsCodec.readEnum(
        raw,
        SettingKeys.appThemeChoice,
        defaultValue: const AppSettings().themeChoice,
        byKey: SettingsCodec.keyToThemeChoice,
      ),
      cloudSyncOn: SettingsCodec.readBool(
        raw,
        SettingKeys.backupCloudSyncOn,
        defaultValue: false,
      ),
      dateTimeFormat: SettingsCodec.readEnum(
        raw,
        SettingKeys.homeDateTimeFormat,
        defaultValue: SettingsDateTimeFormat.format1,
        byKey: SettingsCodec.keyToDateTime,
      ),
      toolsShortcut: SettingsCodec.readBool(
        raw,
        SettingKeys.homeToolsShortcut,
        defaultValue: true,
      ),
      tags: SettingsCodec.readBool(
        raw,
        SettingKeys.homeShowTags,
        defaultValue: false,
      ),
      favouriteDocuments: SettingsCodec.readShowFavourites(raw),
      recentDocuments: SettingsCodec.readBool(
        raw,
        SettingKeys.homeShowRecent,
        defaultValue: true,
      ),
      recentOnHomeCount: SettingsCodec.readInt(
        raw,
        SettingKeys.homeRecentCount,
        defaultValue: 50,
        allowed: const <int>{10, 25, 50, 100},
      ),
      newDocNameFormat: SettingsCodec.readString(
        raw,
        SettingKeys.documentNameFormat,
        defaultValue: 'Doc Scanner {date} {time}',
        isValid: isValidNameFormat,
      ),
      scanQuality: SettingsCodec.readEnum(
        raw,
        SettingKeys.documentScanQuality,
        defaultValue: SettingsScanQuality.high,
        byKey: SettingsCodec.keyToScanQuality,
      ),
      defaultColorFilter: resolvedFilter,
      autoSaveToGallery: SettingsCodec.readBool(
        raw,
        SettingKeys.documentAutoSaveGallery,
        defaultValue: false,
      ),
      systemCamera: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraSystemCamera,
        defaultValue: false,
      ),
      cameraAsHome: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraCameraAsHome,
        defaultValue: false,
      ),
      captureSound: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraCaptureSound,
        defaultValue: true,
      ),
      volumeButtonsCapture: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraVolumeButtonsCapture,
        defaultValue: false,
      ),
      appLanguage: resolvedAppLanguage,
      analytics: SettingsCodec.readBool(
        raw,
        SettingKeys.appAnalyticsOptIn,
        defaultValue: false,
      ),
      enableSystemGallery: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraEnableSystemGallery,
        defaultValue: false,
      ),
      folderNavigationPath: SettingsCodec.readBool(
        raw,
        SettingKeys.appFolderNavigationPath,
        defaultValue: true,
      ),
    );
  }

  ThemeMode decodeThemeMode() {
    final ThemeChoice choice = SettingsCodec.readEnum(
      raw,
      SettingKeys.appThemeChoice,
      defaultValue: const AppSettings().themeChoice,
      byKey: SettingsCodec.keyToThemeChoice,
    );
    return SettingsUiCodec.themeModeFromChoice(choice);
  }

  AccentPreset decodeAccentPreset() {
    final AccentPresetId id = SettingsCodec.readEnum(
      raw,
      SettingKeys.appAccentPreset,
      defaultValue: AccentPresetId.graphite,
      byKey: const <String, AccentPresetId>{
        ...SettingsUiCodec.keyToAccentPresetId,
        ...SettingsUiCodec.retiredAccentKeys,
      },
    );
    return AccentPresets.all.firstWhere(
      (AccentPreset p) => p.id == id,
      orElse: () => AccentPresets.defaultPreset,
    );
  }

  bool decodeAmoled() =>
      SettingsCodec.readBool(raw, SettingKeys.appAmoled, defaultValue: false);

  PdfDefaults decodePdfDefaults() {
    return PdfDefaults(
      pageSize: SettingsCodec.readEnum(
        raw,
        SettingKeys.pdfPageSize,
        defaultValue: PdfDefaultPageSize.a4,
        byKey: SettingsCodec.keyToPdfPageSize,
      ),
      orientation: SettingsCodec.readEnum(
        raw,
        SettingKeys.pdfOrientation,
        defaultValue: PdfDefaultOrientation.auto,
        byKey: SettingsCodec.keyToPdfOrientation,
      ),
      margin: SettingsCodec.readEnum(
        raw,
        SettingKeys.pdfMargin,
        defaultValue: PdfDefaultMargin.small,
        byKey: SettingsCodec.keyToPdfMargin,
      ),
      quality: SettingsCodec.readEnum(
        raw,
        SettingKeys.pdfQuality,
        defaultValue: PdfDefaultQuality.high,
        byKey: SettingsCodec.keyToPdfQuality,
      ),
      searchableByDefault: SettingsCodec.readBool(
        raw,
        SettingKeys.pdfSearchableByDefault,
        defaultValue: false,
      ),
    );
  }

  CameraSettings decodeCameraSettings() {
    final SettingsScanQuality sharedQuality = SettingsCodec.readEnum(
      raw,
      SettingKeys.documentScanQuality,
      defaultValue: SettingsScanQuality.high,
      byKey: SettingsCodec.keyToScanQuality,
    );
    final String filterKey = SettingsCodec.readString(
      raw,
      SettingKeys.documentDefaultColorFilter,
      defaultValue: 'vivid_light',
      isValid: SettingsCodec.colorFilterKeyToLabel.containsKey,
    );
    final String rotationKey = SettingsCodec.readString(
      raw,
      SettingKeys.cameraImageRotation,
      defaultValue: 'auto',
      isValid: SettingsCodec.imageRotationKeyToLabel.containsKey,
    );
    return CameraSettings(
      captureSound: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraCaptureSound,
        defaultValue: true,
      ),
      focusSound: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraFocusSound,
        defaultValue: true,
      ),
      autoCrop: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraAutoCrop,
        defaultValue: true,
      ),
      colorFilter:
          SettingsCodec.colorFilterKeyToLabel[filterKey] ?? 'Vivid Light',
      imageRotation:
          SettingsCodec.imageRotationKeyToLabel[rotationKey] ?? 'Auto',
      spiritLevel: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraSpiritLevel,
        defaultValue: true,
      ),
      scanQuality: SettingsUiCodec.cameraQualityFromSettings(sharedQuality),
      autoCaptureSeconds: SettingsCodec.readInt(
        raw,
        SettingKeys.cameraAutoCaptureSeconds,
        defaultValue: 2,
        allowed: const <int>{0, 1, 2, 3, 5},
      ),
      gridEnabled: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraGridEnabled,
        defaultValue: false,
      ),
      isAuto: SettingsCodec.readBool(
        raw,
        SettingKeys.cameraIsAuto,
        defaultValue: true,
      ),
    );
  }

  FlashMode decodeFlashMode() {
    return SettingsCodec.readEnum(
      raw,
      SettingKeys.cameraFlashMode,
      defaultValue: FlashMode.off,
      byKey: SettingsUiCodec.keyToFlashMode,
    );
  }

  String decodeOcrDefaultLanguage() {
    return SettingsCodec.readString(
      raw,
      SettingKeys.ocrDefaultLanguage,
      defaultValue: 'en',
      isValid: _ocrLanguageCode.hasMatch,
    );
  }

  bool decodeLanguageWifiOnly() => SettingsCodec.readBool(
    raw,
    SettingKeys.ocrWifiOnlyDownloads,
    defaultValue: true,
  );

  BackupSettings decodeBackupSettings() {
    return BackupSettings(
      wifiOnly: SettingsCodec.readBool(
        raw,
        SettingKeys.backupWifiOnly,
        defaultValue: true,
      ),
      frequency: SettingsCodec.readEnum(
        raw,
        SettingKeys.backupFrequency,
        defaultValue: AutoBackupFrequency.weekly,
        byKey: SettingsCodec.keyToBackupFreq,
      ),
    );
  }

  LocalBackupSettings decodeLocalBackupSettings() {
    return LocalBackupSettings(
      autoFrequency: SettingsCodec.readEnum(
        raw,
        SettingKeys.localBackupFrequency,
        defaultValue: LocalAutoBackupFrequency.off,
        byKey: SettingsCodec.keyToLocalBackupFreq,
      ),
      keepCount: SettingsCodec.readInt(
        raw,
        SettingKeys.localBackupKeepCount,
        defaultValue: 5,
        allowed: const <int>{3, 5, 10},
      ),
    );
  }

  HomeViewMode decodeHomeViewMode() {
    return SettingsCodec.readEnum(
      raw,
      SettingKeys.homeViewMode,
      defaultValue: HomeViewMode.list,
      byKey: SettingsUiCodec.keyToHomeViewMode,
    );
  }

  SortOption decodeSortOption(String key) {
    return SettingsCodec.readEnum(
      raw,
      key,
      defaultValue: SortOption.dateNewest,
      byKey: SettingsCodec.keyToSortOption,
    );
  }

  FirstRunState decodeFirstRunState() {
    return FirstRunState(
      onboardingDone: SettingsCodec.readBool(
        raw,
        SettingKeys.firstRunOnboardingDone,
        defaultValue: false,
      ),
      permissionsHandled: SettingsCodec.readBool(
        raw,
        SettingKeys.firstRunPermissionsHandled,
        defaultValue: false,
      ),
      signInHandled: SettingsCodec.readBool(
        raw,
        SettingKeys.firstRunSignInHandled,
        defaultValue: false,
      ),
    );
  }
}
