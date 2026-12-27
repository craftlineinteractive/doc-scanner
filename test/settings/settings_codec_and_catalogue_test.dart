import 'dart:io';

import 'package:docscanner/core/theme/theme_presets.dart';
import 'package:docscanner/features/backup/domain/backup_settings.dart';
import 'package:docscanner/features/camera/application/flash_mode.dart';
import 'package:docscanner/features/home/application/home_providers.dart';
import 'package:docscanner/features/home/domain/sort_option.dart';
import 'package:docscanner/features/local_backup/domain/local_backup_rules.dart';
import 'package:docscanner/features/settings/application/settings_ui_codec.dart';
import 'package:docscanner/features/settings/domain/app_settings.dart';
import 'package:docscanner/features/settings/domain/pdf_defaults.dart';
import 'package:docscanner/features/settings/domain/settings_codec.dart';
import 'package:docscanner/features/settings/domain/settings_keys.dart';
import 'package:flutter_test/flutter_test.dart';

/// State holders deliberately NOT saved in `app_settings`. Adding a provider
/// here is a decision that its state may be lost or lives elsewhere.
const Set<String> _notPersisted = <String>{
  // User data with its own future tables.
  'savedEmailsProvider', 'savedSignaturesProvider', 'qrHistoryProvider',
  'watermarkProvider', 'pageNumbersProvider', 'pageAnnotationsProvider',
  'ocrLanguagesProvider', 'localBackupsProvider', 'ocrProvider',
  'photoSizeProvider', 'libraryStoreProvider', 'tagsStoreProvider',
  // Account and security.
  'drawerUserProvider', 'signInProvider', 'isPremiumProvider',
  'premiumPlanProvider', 'appLockSettingsProvider', 'lockStateProvider',
  'sessionUnlockedDocumentsProvider', 'permissionsProvider',
  'pinSetupProvider', 'helpSearchProvider', 'storageControllerProvider',
  // One session only.
  'selectionProvider', 'trashProvider', 'homeTagFilterProvider',
  'searchProvider', 'scanSessionProvider', 'reviewUiProvider',
  'liveCameraProvider', 'saveScanProvider', 'importRunnerProvider',
  'currentPageIndexProvider', 'viewerToolTierProvider',
  'ocrPanelOpenProvider', 'savedDocumentsProvider', 'pdfViewerProvider',
  'unlockedPdfIdsProvider', 'exportOptionsProvider',
  'exportControllerProvider', 'toolJobControllerProvider',
  'annotationEditorProvider', 'backupControllerProvider',
  'restoreControllerProvider', 'deleteAccountControllerProvider',
  'feedbackDraftProvider', 'onboardingPageProvider', 'cameraModeProvider',
  'idScanSidesProvider', 'bookScanTypeProvider', 'connectionStatusProvider',
  'networkStateProvider',
  'offlineBannerDismissedProvider', 'storageTelemetryProvider',
  'storageFreeMbProvider', 'libraryFailureQueueProvider',
  'firstRunReadFailedProvider', 'settingsHydrationTickProvider',
  // Debug and test switches.
  'libraryOpsPerFileDelayProvider', 'trashOpsPerFileDelayProvider',
  'homeLoadingProvider', 'isMobileDataProvider', 'debugStatesEnabledProvider',
  'frameTimingEnabledProvider', 'homeRepositoryProvider',
};

/// Pins a stored-string map in both directions and proves it covers [values].
void _pin<T>(
  List<T> values,
  Map<T, String> toKey,
  Map<String, T> fromKey,
  Map<T, String> expected,
) {
  expect(toKey, expected);
  expect(toKey.keys, unorderedEquals(values));
  expect(fromKey, <String, T>{
    for (final MapEntry<T, String> e in expected.entries) e.value: e.key,
  });
}

void main() {
  test(
    'stored enum strings are pinned; changing one breaks saved settings',
    () {
      _pin(
        ThemeChoice.values,
        SettingsCodec.themeChoiceToKey,
        SettingsCodec.keyToThemeChoice,
        <ThemeChoice, String>{
          ThemeChoice.system: 'system',
          ThemeChoice.light: 'light',
          ThemeChoice.dark: 'dark',
        },
      );
      _pin(
        SettingsDateTimeFormat.values,
        SettingsCodec.dateTimeToKey,
        SettingsCodec.keyToDateTime,
        <SettingsDateTimeFormat, String>{
          SettingsDateTimeFormat.format1: 'format1',
          SettingsDateTimeFormat.format2: 'format2',
          SettingsDateTimeFormat.format3: 'format3',
          SettingsDateTimeFormat.format4: 'format4',
        },
      );
      _pin(
        SettingsScanQuality.values,
        SettingsCodec.scanQualityToKey,
        SettingsCodec.keyToScanQuality,
        <SettingsScanQuality, String>{
          SettingsScanQuality.standard: 'standard',
          SettingsScanQuality.high: 'high',
          SettingsScanQuality.original: 'original',
        },
      );
      _pin(
        PdfDefaultPageSize.values,
        SettingsCodec.pdfPageSizeToKey,
        SettingsCodec.keyToPdfPageSize,
        <PdfDefaultPageSize, String>{
          PdfDefaultPageSize.a4: 'a4',
          PdfDefaultPageSize.letter: 'letter',
          PdfDefaultPageSize.legal: 'legal',
          PdfDefaultPageSize.original: 'original',
        },
      );
      _pin(
        PdfDefaultOrientation.values,
        SettingsCodec.pdfOrientationToKey,
        SettingsCodec.keyToPdfOrientation,
        <PdfDefaultOrientation, String>{
          PdfDefaultOrientation.auto: 'auto',
          PdfDefaultOrientation.portrait: 'portrait',
          PdfDefaultOrientation.landscape: 'landscape',
        },
      );
      _pin(
        PdfDefaultMargin.values,
        SettingsCodec.pdfMarginToKey,
        SettingsCodec.keyToPdfMargin,
        <PdfDefaultMargin, String>{
          PdfDefaultMargin.none: 'none',
          PdfDefaultMargin.small: 'small',
          PdfDefaultMargin.large: 'large',
        },
      );
      _pin(
        PdfDefaultQuality.values,
        SettingsCodec.pdfQualityToKey,
        SettingsCodec.keyToPdfQuality,
        <PdfDefaultQuality, String>{
          PdfDefaultQuality.low: 'low',
          PdfDefaultQuality.medium: 'medium',
          PdfDefaultQuality.high: 'high',
        },
      );
      _pin(
        SortOption.values,
        SettingsCodec.sortOptionToKey,
        SettingsCodec.keyToSortOption,
        <SortOption, String>{
          SortOption.dateNewest: 'date_newest',
          SortOption.dateOldest: 'date_oldest',
          SortOption.nameAsc: 'name_asc',
          SortOption.nameDesc: 'name_desc',
          SortOption.sizeLargest: 'size_largest',
          SortOption.pagesMost: 'pages_most',
        },
      );
      _pin(
        AutoBackupFrequency.values,
        SettingsCodec.backupFreqToKey,
        SettingsCodec.keyToBackupFreq,
        <AutoBackupFrequency, String>{
          AutoBackupFrequency.daily: 'daily',
          AutoBackupFrequency.weekly: 'weekly',
          AutoBackupFrequency.monthly: 'monthly',
          AutoBackupFrequency.manualOnly: 'manual_only',
        },
      );
      _pin(
        LocalAutoBackupFrequency.values,
        SettingsCodec.localBackupFreqToKey,
        SettingsCodec.keyToLocalBackupFreq,
        <LocalAutoBackupFrequency, String>{
          LocalAutoBackupFrequency.off: 'off',
          LocalAutoBackupFrequency.daily: 'daily',
          LocalAutoBackupFrequency.weekly: 'weekly',
          LocalAutoBackupFrequency.monthly: 'monthly',
        },
      );
      _pin(
        AccentPresetId.values,
        SettingsUiCodec.accentPresetToKey,
        SettingsUiCodec.keyToAccentPresetId,
        <AccentPresetId, String>{
          AccentPresetId.ocean: 'ocean',
          AccentPresetId.emerald: 'emerald',
          AccentPresetId.sunset: 'sunset',
          AccentPresetId.violet: 'violet',
          AccentPresetId.rose: 'rose',
          AccentPresetId.graphite: 'graphite',
        },
      );
      _pin(
        HomeViewMode.values,
        SettingsUiCodec.homeViewModeToKey,
        SettingsUiCodec.keyToHomeViewMode,
        <HomeViewMode, String>{
          HomeViewMode.list: 'list',
          HomeViewMode.grid: 'grid',
        },
      );
      _pin(
        FlashMode.values,
        SettingsUiCodec.flashModeToKey,
        SettingsUiCodec.keyToFlashMode,
        <FlashMode, String>{
          FlashMode.off: 'off',
          FlashMode.on: 'on',
          FlashMode.auto: 'auto',
        },
      );
      expect(SettingsCodec.colorFilterLabelToKey, <String, String>{
        'Vivid Light': 'vivid_light',
        'Original': 'original',
        'Auto': 'auto',
        'Grayscale': 'grayscale',
        'B&W': 'bw',
      });
      expect(SettingsCodec.imageRotationLabelToKey, <String, String>{
        'Auto': 'auto',
        'Portrait': 'portrait',
        'Landscape': 'landscape',
      });
    },
  );

  test('catalogue lists every declared key once: 44 settings, 3 flags', () {
    final Iterable<String> declared =
        RegExp(r"static const String \w+ =\s*'([^']+)'")
            .allMatches(
              File(
                'lib/features/settings/domain/settings_keys.dart',
              ).readAsStringSync(),
            )
            .map((RegExpMatch m) => m.group(1)!);
    final List<String> keys = <String>[
      for (final SettingSpec s in kSettingsCatalogue) s.key,
    ];

    expect(keys, unorderedEquals(declared));
    expect(keys.toSet(), hasLength(keys.length));
    expect(keys, everyElement(matches(RegExp(r'^[a-z0-9._]{1,64}$'))));
    expect(
      kSettingsCatalogue.where(
        (SettingSpec s) => s.scope == SettingScope.setting,
      ),
      hasLength(44),
    );
    expect(<String>{
      for (final SettingSpec s in kSettingsCatalogue)
        if (s.scope == SettingScope.firstRun) s.key,
    }, SettingKeys.preservedFirstRunKeys);
    expect(keys, containsAll(SettingKeys.firstFrameKeys));
  });

  test(
    'every state holder in lib/ is either catalogued or listed as not saved',
    () {
      final RegExp declaration = RegExp(
        r'final\s+(?:NotifierProvider<[^;=]*?>\s+)?(\w+)\s*=\s*\w*NotifierProvider\b',
      );
      final Set<String> found = <String>{
        for (final File f
            in Directory('lib')
                .listSync(recursive: true)
                .whereType<File>()
                .where((File f) => f.path.endsWith('.dart')))
          for (final RegExpMatch m in declaration.allMatches(
            f.readAsStringSync(),
          ))
            m.group(1)!,
      };
      final Set<String> catalogued = <String>{
        for (final SettingSpec s in kSettingsCatalogue)
          ...s.ownerProviderName.split(','),
      };

      expect(found.length, greaterThan(60), reason: 'provider scan is broken');
      expect(
        found.difference(<String>{...catalogued, ..._notPersisted}),
        isEmpty,
        reason:
            'Catalogue these settings or list them as deliberately not saved',
      );
      expect(catalogued.difference(found), isEmpty);
      expect(catalogued.intersection(_notPersisted), isEmpty);
    },
  );
}
