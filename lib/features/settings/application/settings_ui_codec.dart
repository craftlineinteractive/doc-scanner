import 'package:flutter/material.dart' show ThemeMode;

import '../../../core/theme/theme_presets.dart';
import '../../camera/application/camera_settings.dart';
import '../../camera/application/flash_mode.dart';
import '../../home/application/home_providers.dart';
import '../domain/app_settings.dart';

/// Canonical key maps for Flutter-typed UI enums (never uses `.name` / `.index`).
abstract final class SettingsUiCodec {
  static const Map<AccentPresetId, String> accentPresetToKey =
      <AccentPresetId, String>{
        AccentPresetId.ocean: 'ocean',
        AccentPresetId.emerald: 'emerald',
        AccentPresetId.sunset: 'sunset',
        AccentPresetId.violet: 'violet',
        AccentPresetId.rose: 'rose',
        AccentPresetId.graphite: 'graphite',
      };

  static const Map<String, AccentPresetId> keyToAccentPresetId =
      <String, AccentPresetId>{
        'ocean': AccentPresetId.ocean,
        'emerald': AccentPresetId.emerald,
        'sunset': AccentPresetId.sunset,
        'violet': AccentPresetId.violet,
        'rose': AccentPresetId.rose,
        'graphite': AccentPresetId.graphite,
      };

  /// Keys of removed accents that may still be saved, and what they load as.
  /// Never reuse one of these keys for a new accent.
  static const Map<String, AccentPresetId> retiredAccentKeys =
      <String, AccentPresetId>{'indigo': AccentPresetId.graphite};

  static const Map<HomeViewMode, String> homeViewModeToKey =
      <HomeViewMode, String>{
        HomeViewMode.list: 'list',
        HomeViewMode.grid: 'grid',
      };

  static const Map<String, HomeViewMode> keyToHomeViewMode =
      <String, HomeViewMode>{
        'list': HomeViewMode.list,
        'grid': HomeViewMode.grid,
      };

  static const Map<FlashMode, String> flashModeToKey = <FlashMode, String>{
    FlashMode.off: 'off',
    FlashMode.on: 'on',
    FlashMode.auto: 'auto',
  };

  static const Map<String, FlashMode> keyToFlashMode = <String, FlashMode>{
    'off': FlashMode.off,
    'on': FlashMode.on,
    'auto': FlashMode.auto,
  };

  static ThemeMode themeModeFromChoice(ThemeChoice choice) => switch (choice) {
    ThemeChoice.system => ThemeMode.system,
    ThemeChoice.light => ThemeMode.light,
    ThemeChoice.dark => ThemeMode.dark,
  };

  static ThemeChoice themeChoiceFromMode(ThemeMode mode) => switch (mode) {
    ThemeMode.system => ThemeChoice.system,
    ThemeMode.light => ThemeChoice.light,
    ThemeMode.dark => ThemeChoice.dark,
  };

  static ScanQuality cameraQualityFromSettings(SettingsScanQuality q) =>
      switch (q) {
        SettingsScanQuality.standard => ScanQuality.standard,
        SettingsScanQuality.high => ScanQuality.high,
        SettingsScanQuality.original => ScanQuality.max,
      };

  static SettingsScanQuality settingsQualityFromCamera(ScanQuality q) =>
      switch (q) {
        ScanQuality.standard => SettingsScanQuality.standard,
        ScanQuality.high => SettingsScanQuality.high,
        ScanQuality.max => SettingsScanQuality.original,
      };
}
