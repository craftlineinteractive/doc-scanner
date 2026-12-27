/// Scope dividing persisted settings wiped on Reset vs preserved First-Run flags.
enum SettingScope { setting, firstRun }

/// Immutable specification for a single persisted key in `app_settings`.
class SettingSpec {
  const SettingSpec({
    required this.key,
    required this.scope,
    required this.typeName,
    required this.defaultRaw,
    required this.ownerProviderName,
    this.validValues = const <String>[],
  });

  final String key;
  final SettingScope scope;
  final String typeName;
  final String defaultRaw;
  final String ownerProviderName;
  final List<String> validValues;
}

/// Canonical persisted key identifiers (`[a-z0-9._]{1,64}`).
abstract final class SettingKeys {
  static const String appThemeChoice = 'app.theme_choice';
  static const String appAccentPreset = 'app.accent_preset';
  static const String appAmoled = 'app.amoled';
  static const String appLanguage = 'app.language';
  static const String appAnalyticsOptIn = 'app.analytics_opt_in';
  static const String appFolderNavigationPath = 'app.folder_navigation_path';

  static const String homeToolsShortcut = 'home.tools_shortcut';
  static const String homeShowTags = 'home.show_tags';
  static const String homeShowFavourites = 'home.show_favourites';
  static const String homeShowRecent = 'home.show_recent';
  static const String homeRecentCount = 'home.recent_count';
  static const String homeDateTimeFormat = 'home.date_time_format';
  static const String homeViewMode = 'home.view_mode';
  static const String homeSortOption = 'home.sort_option';
  static const String folderSortOption = 'folder.sort_option';

  static const String documentNameFormat = 'document.name_format';
  static const String documentScanQuality = 'document.scan_quality';
  static const String documentDefaultColorFilter = 'document.default_color_filter';
  static const String documentAutoSaveGallery = 'document.auto_save_gallery';

  static const String pdfPageSize = 'pdf.page_size';
  static const String pdfOrientation = 'pdf.orientation';
  static const String pdfMargin = 'pdf.margin';
  static const String pdfQuality = 'pdf.quality';
  static const String pdfSearchableByDefault = 'pdf.searchable_by_default';

  static const String ocrDefaultLanguage = 'ocr.default_language';
  static const String ocrWifiOnlyDownloads = 'ocr.wifi_only_downloads';

  static const String cameraSystemCamera = 'camera.system_camera';
  static const String cameraCameraAsHome = 'camera.camera_as_home';
  static const String cameraCaptureSound = 'camera.capture_sound';
  static const String cameraVolumeButtonsCapture = 'camera.volume_buttons_capture';
  static const String cameraEnableSystemGallery = 'camera.enable_system_gallery';
  static const String cameraFocusSound = 'camera.focus_sound';
  static const String cameraAutoCrop = 'camera.auto_crop';
  static const String cameraImageRotation = 'camera.image_rotation';
  static const String cameraSpiritLevel = 'camera.spirit_level';
  static const String cameraAutoCaptureSeconds = 'camera.auto_capture_seconds';
  static const String cameraGridEnabled = 'camera.grid_enabled';
  static const String cameraIsAuto = 'camera.is_auto';
  static const String cameraFlashMode = 'camera.flash_mode';

  static const String backupWifiOnly = 'backup.wifi_only';
  static const String backupFrequency = 'backup.frequency';
  static const String backupCloudSyncOn = 'backup.cloud_sync_on';

  static const String localBackupFrequency = 'local_backup.frequency';
  static const String localBackupKeepCount = 'local_backup.keep_count';

  static const String firstRunOnboardingDone = 'first_run.onboarding_done';
  static const String firstRunPermissionsHandled = 'first_run.permissions_handled';
  static const String firstRunSignInHandled = 'first_run.sign_in_handled';
  static const String firstRunProStartShown = 'first_run.pro_start_shown';

  static const String guideOpenings = 'guide.openings';
  static const String guideCardsDone = 'guide.cards_done';
  static const String guidePopupAtMs = 'guide.popup_at_ms';

  /// Keys read synchronously-bounded before the first frame.
  static const Set<String> firstFrameKeys = <String>{
    appThemeChoice,
    appAccentPreset,
    appAmoled,
    cameraCameraAsHome,
    appLanguage,
    firstRunOnboardingDone,
    firstRunPermissionsHandled,
    firstRunSignInHandled,
    firstRunProStartShown,
    guideOpenings,
    guideCardsDone,
    guidePopupAtMs,
  };

  /// What the user has seen already; kept by Reset Settings.
  static const Set<String> preservedFirstRunKeys = <String>{
    firstRunOnboardingDone,
    firstRunPermissionsHandled,
    firstRunSignInHandled,
    firstRunProStartShown,
    guideOpenings,
    guideCardsDone,
    guidePopupAtMs,
  };
}

/// Complete specification catalogue (44 SETTING + 7 FIRST_RUN keys).
const List<SettingSpec> kSettingsCatalogue = <SettingSpec>[
  SettingSpec(key: SettingKeys.appThemeChoice, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'light', ownerProviderName: 'settingsProvider,themeModeProvider', validValues: <String>['system', 'light', 'dark']),
  SettingSpec(key: SettingKeys.appAccentPreset, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'graphite', ownerProviderName: 'accentPresetProvider', validValues: <String>['ocean', 'emerald', 'sunset', 'violet', 'rose', 'graphite']),
  SettingSpec(key: SettingKeys.appAmoled, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'amoledProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.appLanguage, scope: SettingScope.setting, typeName: 'string', defaultRaw: 'auto', ownerProviderName: 'settingsProvider,appLanguageProvider'),
  SettingSpec(key: SettingKeys.appAnalyticsOptIn, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.appFolderNavigationPath, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.homeToolsShortcut, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.homeShowTags, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.homeShowFavourites, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.homeShowRecent, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.homeRecentCount, scope: SettingScope.setting, typeName: 'int', defaultRaw: '50', ownerProviderName: 'settingsProvider', validValues: <String>['10', '25', '50', '100']),
  SettingSpec(key: SettingKeys.homeDateTimeFormat, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'format1', ownerProviderName: 'settingsProvider', validValues: <String>['format1', 'format2', 'format3', 'format4']),
  SettingSpec(key: SettingKeys.homeViewMode, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'list', ownerProviderName: 'homeViewModeProvider', validValues: <String>['list', 'grid']),
  SettingSpec(key: SettingKeys.homeSortOption, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'date_newest', ownerProviderName: 'homeSortProvider', validValues: <String>['date_newest', 'date_oldest', 'name_asc', 'name_desc', 'size_largest', 'pages_most']),
  SettingSpec(key: SettingKeys.folderSortOption, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'date_newest', ownerProviderName: 'folderSortProvider', validValues: <String>['date_newest', 'date_oldest', 'name_asc', 'name_desc', 'size_largest', 'pages_most']),
  SettingSpec(key: SettingKeys.documentNameFormat, scope: SettingScope.setting, typeName: 'string', defaultRaw: 'Doc Scanner {date} {time}', ownerProviderName: 'settingsProvider'),
  SettingSpec(key: SettingKeys.documentScanQuality, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'high', ownerProviderName: 'settingsProvider,cameraSettingsProvider', validValues: <String>['standard', 'high', 'original']),
  SettingSpec(key: SettingKeys.documentDefaultColorFilter, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'vivid_light', ownerProviderName: 'settingsProvider,cameraSettingsProvider', validValues: <String>['vivid_light', 'original', 'auto', 'grayscale', 'bw']),
  SettingSpec(key: SettingKeys.documentAutoSaveGallery, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.pdfPageSize, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'a4', ownerProviderName: 'pdfDefaultsProvider', validValues: <String>['a4', 'letter', 'legal', 'original']),
  SettingSpec(key: SettingKeys.pdfOrientation, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'auto', ownerProviderName: 'pdfDefaultsProvider', validValues: <String>['auto', 'portrait', 'landscape']),
  SettingSpec(key: SettingKeys.pdfMargin, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'small', ownerProviderName: 'pdfDefaultsProvider', validValues: <String>['none', 'small', 'large']),
  SettingSpec(key: SettingKeys.pdfQuality, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'high', ownerProviderName: 'pdfDefaultsProvider', validValues: <String>['low', 'medium', 'high']),
  SettingSpec(key: SettingKeys.pdfSearchableByDefault, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'pdfDefaultsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.ocrDefaultLanguage, scope: SettingScope.setting, typeName: 'string', defaultRaw: 'en', ownerProviderName: 'ocrDefaultLanguageProvider'),
  SettingSpec(key: SettingKeys.ocrWifiOnlyDownloads, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'languageDownloadSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraSystemCamera, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraCameraAsHome, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraCaptureSound, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'settingsProvider,cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraVolumeButtonsCapture, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraEnableSystemGallery, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraFocusSound, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraAutoCrop, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraImageRotation, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'auto', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['auto', 'portrait', 'landscape']),
  SettingSpec(key: SettingKeys.cameraSpiritLevel, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraAutoCaptureSeconds, scope: SettingScope.setting, typeName: 'int', defaultRaw: '2', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['0', '1', '2', '3', '5']),
  SettingSpec(key: SettingKeys.cameraGridEnabled, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraIsAuto, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'cameraSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.cameraFlashMode, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'off', ownerProviderName: 'flashModeProvider', validValues: <String>['off', 'on', 'auto']),
  SettingSpec(key: SettingKeys.backupWifiOnly, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'true', ownerProviderName: 'backupSettingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.backupFrequency, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'weekly', ownerProviderName: 'backupSettingsProvider', validValues: <String>['daily', 'weekly', 'monthly', 'manual_only']),
  SettingSpec(key: SettingKeys.backupCloudSyncOn, scope: SettingScope.setting, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'settingsProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.localBackupFrequency, scope: SettingScope.setting, typeName: 'enum', defaultRaw: 'off', ownerProviderName: 'localBackupSettingsProvider', validValues: <String>['off', 'daily', 'weekly', 'monthly']),
  SettingSpec(key: SettingKeys.localBackupKeepCount, scope: SettingScope.setting, typeName: 'int', defaultRaw: '5', ownerProviderName: 'localBackupSettingsProvider', validValues: <String>['3', '5', '10']),
  SettingSpec(key: SettingKeys.firstRunOnboardingDone, scope: SettingScope.firstRun, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'firstRunProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.firstRunPermissionsHandled, scope: SettingScope.firstRun, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'firstRunProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.firstRunSignInHandled, scope: SettingScope.firstRun, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'firstRunProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.firstRunProStartShown, scope: SettingScope.firstRun, typeName: 'bool', defaultRaw: 'false', ownerProviderName: 'guideProvider', validValues: <String>['true', 'false']),
  SettingSpec(key: SettingKeys.guideOpenings, scope: SettingScope.firstRun, typeName: 'int', defaultRaw: '0', ownerProviderName: 'guideProvider'),
  SettingSpec(key: SettingKeys.guideCardsDone, scope: SettingScope.firstRun, typeName: 'stringList', defaultRaw: '[]', ownerProviderName: 'guideProvider'),
  SettingSpec(key: SettingKeys.guidePopupAtMs, scope: SettingScope.firstRun, typeName: 'int', defaultRaw: '0', ownerProviderName: 'guideProvider'),
];
