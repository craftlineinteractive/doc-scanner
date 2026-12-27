import 'package:docscanner/app/app.dart';
import 'package:docscanner/core/theme/theme_presets.dart';
import 'package:docscanner/features/backup/application/backup_settings_provider.dart';
import 'package:docscanner/features/backup/domain/backup_settings.dart';
import 'package:docscanner/features/camera/application/camera_settings.dart';
import 'package:docscanner/features/camera/application/camera_settings_provider.dart';
import 'package:docscanner/features/camera/application/flash_mode.dart';
import 'package:docscanner/features/camera/application/flash_provider.dart';
import 'package:docscanner/features/export/application/export_options_provider.dart';
import 'package:docscanner/features/guide/application/guide_provider.dart';
import 'package:docscanner/features/guide/domain/guide_rules.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/application/sort_providers.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/local_backup/application/local_backup_providers.dart';
import 'package:docscanner/features/local_backup/domain/local_backup_rules.dart';
import 'package:docscanner/features/ocr_languages/application/ocr_language_providers.dart';
import 'package:docscanner/features/onboarding/application/first_run_provider.dart';
import 'package:docscanner/features/settings/application/settings_coordinator.dart';
import 'package:docscanner/features/settings/application/settings_provider.dart';
import 'package:docscanner/features/settings/application/settings_sub_providers.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/domain/pdf_defaults.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:docscanner/features/themes/application/theme_providers.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temp_dir_scope.dart';
import 'settings_harness.dart';

typedef _Case = ({
  void Function(ProviderContainer c) edit,
  Object? Function(ProviderContainer c) read,
  Object fallback,
  Object changed,
  String stored,
});

_Case _app(
  void Function(SettingsNotifier n) edit,
  Object? Function(AppSettings s) read,
  Object fallback,
  Object changed,
  String stored,
) => (
  edit: (ProviderContainer c) => edit(c.read(settingsProvider.notifier)),
  read: (ProviderContainer c) => read(c.read(settingsProvider)),
  fallback: fallback,
  changed: changed,
  stored: stored,
);

_Case _camera(
  void Function(CameraSettingsNotifier n) edit,
  Object? Function(CameraSettings s) read,
  Object fallback,
  Object changed,
  String stored,
) => (
  edit: (ProviderContainer c) => edit(c.read(cameraSettingsProvider.notifier)),
  read: (ProviderContainer c) => read(c.read(cameraSettingsProvider)),
  fallback: fallback,
  changed: changed,
  stored: stored,
);

_Case _pdf(
  void Function(PdfDefaultsNotifier n) edit,
  Object? Function(PdfDefaults s) read,
  Object fallback,
  Object changed,
  String stored,
) => (
  edit: (ProviderContainer c) => edit(c.read(pdfDefaultsProvider.notifier)),
  read: (ProviderContainer c) => read(c.read(pdfDefaultsProvider)),
  fallback: fallback,
  changed: changed,
  stored: stored,
);

/// One real user edit per stored key.
final Map<String, _Case> _cases = <String, _Case>{
  SettingKeys.appThemeChoice: (
    edit: (ProviderContainer c) =>
        c.read(settingsProvider.notifier).setThemeChoice(ThemeChoice.dark),
    read: (ProviderContainer c) => c.read(themeModeProvider),
    fallback: ThemeMode.system,
    changed: ThemeMode.dark,
    stored: 'dark',
  ),
  SettingKeys.appAccentPreset: (
    edit: (ProviderContainer c) {
      c.read(isPremiumProvider.notifier).setPremium(true);
      c.read(accentPresetProvider.notifier).applyPreset(AccentPresets.ocean);
    },
    read: (ProviderContainer c) => c.read(accentPresetProvider).id,
    fallback: AccentPresetId.graphite,
    changed: AccentPresetId.ocean,
    stored: 'ocean',
  ),
  SettingKeys.appAmoled: (
    edit: (ProviderContainer c) => c.read(amoledProvider.notifier).toggle(),
    read: (ProviderContainer c) => c.read(amoledProvider),
    fallback: false,
    changed: true,
    stored: 'true',
  ),
  SettingKeys.appLanguage: (
    edit: (ProviderContainer c) =>
        c.read(settingsProvider.notifier).setAppLanguage('Hindi'),
    read: (ProviderContainer c) => c.read(appLanguageProvider).code,
    fallback: 'auto',
    changed: 'hi',
    stored: 'hi',
  ),
  SettingKeys.appAnalyticsOptIn: _app(
    (n) => n.setAnalytics(true),
    (s) => s.analytics,
    false,
    true,
    'true',
  ),
  SettingKeys.appFolderNavigationPath: _app(
    (n) => n.setFolderNavigationPath(false),
    (s) => s.folderNavigationPath,
    true,
    false,
    'false',
  ),
  SettingKeys.homeToolsShortcut: _app(
    (n) => n.setToolsShortcut(false),
    (s) => s.toolsShortcut,
    true,
    false,
    'false',
  ),
  SettingKeys.homeShowTags: _app(
    (n) => n.setTags(true),
    (s) => s.tags,
    false,
    true,
    'true',
  ),
  SettingKeys.homeShowFavourites: _app(
    (n) => n
      ..setTags(true)
      ..setFavouriteDocuments(true),
    (s) => s.favouriteDocuments,
    false,
    true,
    'true',
  ),
  SettingKeys.homeShowRecent: _app(
    (n) => n.setRecentDocuments(false),
    (s) => s.recentDocuments,
    true,
    false,
    'false',
  ),
  SettingKeys.homeRecentCount: _app(
    (n) => n.setRecentOnHomeCount(25),
    (s) => s.recentOnHomeCount,
    50,
    25,
    '25',
  ),
  SettingKeys.homeDateTimeFormat: _app(
    (n) => n.setDateTimeFormat(SettingsDateTimeFormat.format3),
    (s) => s.dateTimeFormat,
    SettingsDateTimeFormat.format1,
    SettingsDateTimeFormat.format3,
    'format3',
  ),
  SettingKeys.homeViewMode: (
    edit: (ProviderContainer c) =>
        c.read(homeViewModeProvider.notifier).toggle(),
    read: (ProviderContainer c) => c.read(homeViewModeProvider),
    fallback: HomeViewMode.list,
    changed: HomeViewMode.grid,
    stored: 'grid',
  ),
  SettingKeys.homeSortOption: (
    edit: (ProviderContainer c) =>
        c.read(homeSortProvider.notifier).setSort(SortOption.nameAsc),
    read: (ProviderContainer c) => c.read(homeSortProvider),
    fallback: SortOption.dateNewest,
    changed: SortOption.nameAsc,
    stored: 'name_asc',
  ),
  SettingKeys.folderSortOption: (
    edit: (ProviderContainer c) =>
        c.read(folderSortProvider.notifier).setSort(SortOption.pagesMost),
    read: (ProviderContainer c) => c.read(folderSortProvider),
    fallback: SortOption.dateNewest,
    changed: SortOption.pagesMost,
    stored: 'pages_most',
  ),
  SettingKeys.documentNameFormat: _app(
    (n) => n.setNewDocNameFormat('  Scan {date}  '),
    (s) => s.newDocNameFormat,
    'Doc Scanner {date} {time}',
    'Scan {date}',
    'Scan {date}',
  ),
  SettingKeys.documentScanQuality: _app(
    (n) => n.setScanQuality(SettingsScanQuality.original),
    (s) => s.scanQuality,
    SettingsScanQuality.high,
    SettingsScanQuality.original,
    'original',
  ),
  SettingKeys.documentDefaultColorFilter: _app(
    (n) => n.setDefaultColorFilter('B&W'),
    (s) => s.defaultColorFilter,
    'Vivid Light',
    'B&W',
    'bw',
  ),
  SettingKeys.documentAutoSaveGallery: _app(
    (n) => n.setAutoSaveToGallery(true),
    (s) => s.autoSaveToGallery,
    false,
    true,
    'true',
  ),
  SettingKeys.pdfPageSize: _pdf(
    (n) => n.setPageSize(PdfDefaultPageSize.legal),
    (s) => s.pageSize,
    PdfDefaultPageSize.a4,
    PdfDefaultPageSize.legal,
    'legal',
  ),
  SettingKeys.pdfOrientation: _pdf(
    (n) => n.setOrientation(PdfDefaultOrientation.landscape),
    (s) => s.orientation,
    PdfDefaultOrientation.auto,
    PdfDefaultOrientation.landscape,
    'landscape',
  ),
  SettingKeys.pdfMargin: _pdf(
    (n) => n.setMargin(PdfDefaultMargin.none),
    (s) => s.margin,
    PdfDefaultMargin.small,
    PdfDefaultMargin.none,
    'none',
  ),
  SettingKeys.pdfQuality: _pdf(
    (n) => n.setQuality(PdfDefaultQuality.low),
    (s) => s.quality,
    PdfDefaultQuality.high,
    PdfDefaultQuality.low,
    'low',
  ),
  SettingKeys.pdfSearchableByDefault: _pdf(
    (n) => n.setSearchableByDefault(true),
    (s) => s.searchableByDefault,
    false,
    true,
    'true',
  ),
  SettingKeys.ocrDefaultLanguage: (
    edit: (ProviderContainer c) =>
        c.read(ocrDefaultLanguageProvider.notifier).setCode('gu'),
    read: (ProviderContainer c) => c.read(ocrDefaultLanguageProvider),
    fallback: 'en',
    changed: 'gu',
    stored: 'gu',
  ),
  SettingKeys.ocrWifiOnlyDownloads: (
    edit: (ProviderContainer c) =>
        c.read(languageDownloadSettingsProvider.notifier).toggleWifiOnly(),
    read: (ProviderContainer c) => c.read(languageDownloadSettingsProvider),
    fallback: true,
    changed: false,
    stored: 'false',
  ),
  SettingKeys.cameraSystemCamera: _app(
    (n) => n.setSystemCamera(true),
    (s) => s.systemCamera,
    false,
    true,
    'true',
  ),
  SettingKeys.cameraCameraAsHome: _app(
    (n) => n.setCameraAsHome(true),
    (s) => s.cameraAsHome,
    false,
    true,
    'true',
  ),
  SettingKeys.cameraCaptureSound: _app(
    (n) => n.setCaptureSound(false),
    (s) => s.captureSound,
    true,
    false,
    'false',
  ),
  SettingKeys.cameraVolumeButtonsCapture: _app(
    (n) => n.setVolumeButtonsCapture(true),
    (s) => s.volumeButtonsCapture,
    false,
    true,
    'true',
  ),
  SettingKeys.cameraEnableSystemGallery: _app(
    (n) => n.setEnableSystemGallery(true),
    (s) => s.enableSystemGallery,
    false,
    true,
    'true',
  ),
  SettingKeys.cameraFocusSound: _camera(
    (n) => n.toggleFocusSound(),
    (s) => s.focusSound,
    true,
    false,
    'false',
  ),
  SettingKeys.cameraAutoCrop: _camera(
    (n) => n.toggleAutoCrop(),
    (s) => s.autoCrop,
    true,
    false,
    'false',
  ),
  SettingKeys.cameraImageRotation: _camera(
    (n) => n.cycleImageRotation(),
    (s) => s.imageRotation,
    'Auto',
    'Portrait',
    'portrait',
  ),
  SettingKeys.cameraSpiritLevel: _camera(
    (n) => n.toggleSpiritLevel(),
    (s) => s.spiritLevel,
    true,
    false,
    'false',
  ),
  SettingKeys.cameraAutoCaptureSeconds: _camera(
    (n) => n.cycleAutoCaptureSeconds(),
    (s) => s.autoCaptureSeconds,
    2,
    3,
    '3',
  ),
  SettingKeys.cameraIsAuto: _camera(
    (n) => n.setAuto(false),
    (s) => s.isAuto,
    true,
    false,
    'false',
  ),
  SettingKeys.cameraGridEnabled: _camera(
    (n) => n.toggleGrid(),
    (s) => s.gridEnabled,
    false,
    true,
    'true',
  ),
  SettingKeys.cameraFlashMode: (
    edit: (ProviderContainer c) => c.read(flashModeProvider.notifier).cycle(),
    read: (ProviderContainer c) => c.read(flashModeProvider),
    fallback: FlashMode.off,
    changed: FlashMode.on,
    stored: 'on',
  ),
  SettingKeys.backupWifiOnly: (
    edit: (ProviderContainer c) =>
        c.read(backupSettingsProvider.notifier).toggleWifiOnly(),
    read: (ProviderContainer c) => c.read(backupSettingsProvider).wifiOnly,
    fallback: true,
    changed: false,
    stored: 'false',
  ),
  SettingKeys.backupFrequency: (
    edit: (ProviderContainer c) => c
        .read(backupSettingsProvider.notifier)
        .setFrequency(AutoBackupFrequency.manualOnly),
    read: (ProviderContainer c) => c.read(backupSettingsProvider).frequency,
    fallback: AutoBackupFrequency.weekly,
    changed: AutoBackupFrequency.manualOnly,
    stored: 'manual_only',
  ),
  SettingKeys.backupCloudSyncOn: _app(
    (n) => n.setCloudSync(true),
    (s) => s.cloudSyncOn,
    false,
    true,
    'true',
  ),
  SettingKeys.localBackupFrequency: (
    edit: (ProviderContainer c) => c
        .read(localBackupSettingsProvider.notifier)
        .setFrequency(LocalAutoBackupFrequency.daily),
    read: (ProviderContainer c) =>
        c.read(localBackupSettingsProvider).autoFrequency,
    fallback: LocalAutoBackupFrequency.off,
    changed: LocalAutoBackupFrequency.daily,
    stored: 'daily',
  ),
  SettingKeys.localBackupKeepCount: (
    edit: (ProviderContainer c) =>
        c.read(localBackupSettingsProvider.notifier).setKeepCount(10),
    read: (ProviderContainer c) =>
        c.read(localBackupSettingsProvider).keepCount,
    fallback: 5,
    changed: 10,
    stored: '10',
  ),
  SettingKeys.firstRunOnboardingDone: (
    edit: (ProviderContainer c) =>
        c.read(firstRunProvider.notifier).markOnboardingDone(),
    read: (ProviderContainer c) => c.read(firstRunProvider).onboardingDone,
    fallback: false,
    changed: true,
    stored: 'true',
  ),
  SettingKeys.firstRunPermissionsHandled: (
    edit: (ProviderContainer c) =>
        c.read(firstRunProvider.notifier).markPermissionsHandled(),
    read: (ProviderContainer c) => c.read(firstRunProvider).permissionsHandled,
    fallback: false,
    changed: true,
    stored: 'true',
  ),
  SettingKeys.firstRunProStartShown: (
    edit: (ProviderContainer c) =>
        c.read(guideProvider.notifier).markProStartShown(),
    read: (ProviderContainer c) => c.read(guideProvider).isProStartShown,
    fallback: false,
    changed: true,
    stored: 'true',
  ),
  SettingKeys.guideOpenings: (
    edit: (ProviderContainer c) => c.read(guideProvider.notifier).noteOpening(),
    read: (ProviderContainer c) => c.read(guideProvider).openings,
    fallback: 0,
    changed: 1,
    stored: '1',
  ),
  SettingKeys.guideCardsDone: (
    edit: (ProviderContainer c) =>
        c.read(guideProvider.notifier).markDone(HomeCard.book),
    read: (ProviderContainer c) => c.read(guideProvider).done,
    fallback: <HomeCard>{},
    changed: <HomeCard>{HomeCard.book},
    stored: '["book"]',
  ),
  SettingKeys.guidePopupAtMs: (
    edit: (ProviderContainer c) => c
        .read(guideProvider.notifier)
        .notePopup(DateTime.fromMillisecondsSinceEpoch(1000000)),
    read: (ProviderContainer c) =>
        c.read(guideProvider).popupAt?.millisecondsSinceEpoch ?? 0,
    fallback: 0,
    changed: 1000000,
    stored: '1000000',
  ),
  SettingKeys.firstRunSignInHandled: (
    edit: (ProviderContainer c) =>
        c.read(firstRunProvider.notifier).markSignInHandled(),
    read: (ProviderContainer c) => c.read(firstRunProvider).signInHandled,
    fallback: false,
    changed: true,
    stored: 'true',
  ),
};

void main() {
  test(
    'every catalogued key is edited, stored and restored after a restart',
    () async {
      expect(
        _cases.keys,
        unorderedEquals(<String>[
          for (final SettingSpec s in kSettingsCatalogue) s.key,
        ]),
      );
      final TempDirScope temp = await TempDirScope.create(
        prefix: 'settings_restart_',
      );
      addTearDown(temp.dispose);

      final DbLaunch first = DbLaunch(temp.file('app.sqlite'));
      await first.settle();
      _cases.forEach((String key, _Case c) {
        expect(c.read(first.container), c.fallback, reason: '$key default');
      });
      for (final SettingSpec spec in kSettingsCatalogue) {
        expect(await first.db.settingsDao.get(spec.key), isNull);
      }
      _cases.forEach((String key, _Case c) {
        c.edit(first.container);
        expect(c.read(first.container), c.changed, reason: '$key live');
      });
      await first.settle();
      expect(await first.db.settingsDao.getAll(), <String, String>{
        for (final MapEntry<String, _Case> e in _cases.entries)
          e.key: e.value.stored,
      });
      await first.close();

      final DbLaunch second = DbLaunch(temp.file('app.sqlite'));
      await second.settle();
      _cases.forEach((String key, _Case c) {
        expect(
          c.read(second.container),
          c.changed,
          reason: '$key after restart',
        );
      });
      await second.close();
    },
  );

  test(
    'corrupt stored values fall back to defaults and are not rewritten',
    () async {
      final Map<String, String> corrupt = <String, String>{
        for (final String key in _cases.keys)
          key: key == SettingKeys.documentNameFormat
              ? 'x' * 81
              : '?? broken ??',
      };
      final ControlledStore store = ControlledStore(corrupt);
      final ProviderContainer c = containerFor(store);
      addTearDown(c.dispose);
      await c.read(settingsCoordinatorProvider).idleForTest;

      _cases.forEach((String key, _Case testCase) {
        expect(testCase.read(c), testCase.fallback, reason: key);
      });
      expect(store.writes, isEmpty);
      expect(store.data, corrupt);
    },
  );

  test('Settings and the camera panel share one value in both directions', () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    final SettingsNotifier settings = c.read(settingsProvider.notifier);
    final CameraSettingsNotifier camera = c.read(
      cameraSettingsProvider.notifier,
    );

    settings
      ..setCaptureSound(false)
      ..setScanQuality(SettingsScanQuality.original)
      ..setDefaultColorFilter('Grayscale');
    expect(c.read(cameraSettingsProvider).captureSound, isFalse);
    expect(c.read(cameraSettingsProvider).scanQuality, ScanQuality.max);
    expect(c.read(cameraSettingsProvider).colorFilter, 'Grayscale');

    camera
      ..setCaptureSound(true)
      ..setScanQuality(ScanQuality.standard)
      ..setColorFilter('Auto');
    expect(c.read(settingsProvider).captureSound, isTrue);
    expect(c.read(settingsProvider).scanQuality, SettingsScanQuality.standard);
    expect(c.read(settingsProvider).defaultColorFilter, 'Auto');
  });

  test('the Themes screen and the Settings row stay on one theme', () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(settingsProvider);
    c.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
    expect(c.read(settingsProvider).themeChoice, ThemeChoice.dark);
    c.read(settingsProvider.notifier).setThemeChoice(ThemeChoice.system);
    expect(c.read(themeModeProvider), ThemeMode.system);
  });

  test(
    'hidden Tags hide Favourites on load without touching the stored value',
    () async {
      final Map<String, String> stored = <String, String>{
        SettingKeys.homeShowTags: 'false',
        SettingKeys.homeShowFavourites: 'true',
      };
      final ControlledStore store = ControlledStore(stored);
      final ProviderContainer c = containerFor(store);
      addTearDown(c.dispose);
      await c.read(settingsCoordinatorProvider).idleForTest;
      expect(c.read(settingsProvider).favouriteDocuments, isFalse);
      expect(store.writes, isEmpty);
      expect(store.data, stored);
    },
  );

  test('name format keeps 80 visible characters and refuses more', () {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    final SettingsNotifier n = c.read(settingsProvider.notifier);
    n.setNewDocNameFormat('é' * 80);
    expect(c.read(settingsProvider).newDocNameFormat, 'é' * 80);
    n
      ..setNewDocNameFormat('a' * 81)
      ..setNewDocNameFormat('   ');
    expect(c.read(settingsProvider).newDocNameFormat, 'é' * 80);
  });
}
