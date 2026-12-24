import 'dart:convert';

import '../../backup/domain/backup_settings.dart';
import '../../home/domain/sort_option.dart';
import '../../local_backup/domain/local_backup_rules.dart';
import 'app_language.dart';
import 'app_settings.dart';
import 'pdf_defaults.dart';
import 'settings_keys.dart';

/// Pure typed settings serializer/deserializer with explicit enum mapping
/// tables (never uses Dart `.index` or `.toString()`). Missing, malformed, or
/// out-of-range values always fall back safely to their defaults.
abstract final class SettingsCodec {
  static bool readBool(
    Map<String, String> raw,
    String key, {
    required bool defaultValue,
  }) {
    final String? val = raw[key];
    if (val == 'true') return true;
    if (val == 'false') return false;
    return defaultValue;
  }

  static String writeBool(bool value) => value ? 'true' : 'false';

  static int readInt(
    Map<String, String> raw,
    String key, {
    required int defaultValue,
    int? min,
    int? max,
    Set<int>? allowed,
  }) {
    final String? str = raw[key];
    if (str == null) return defaultValue;
    final int? parsed = int.tryParse(str);
    if (parsed == null) return defaultValue;
    if (min != null && parsed < min) return defaultValue;
    if (max != null && parsed > max) return defaultValue;
    if (allowed != null && !allowed.contains(parsed)) return defaultValue;
    return parsed;
  }

  static String writeInt(int value) => value.toString();

  static double readDouble(
    Map<String, String> raw,
    String key, {
    required double defaultValue,
    double? min,
    double? max,
  }) {
    final String? str = raw[key];
    if (str == null) return defaultValue;
    final double? parsed = double.tryParse(str);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return defaultValue;
    if (min != null && parsed < min) return defaultValue;
    if (max != null && parsed > max) return defaultValue;
    return parsed;
  }

  static String writeDouble(double value) => value.toString();

  static String readString(
    Map<String, String> raw,
    String key, {
    required String defaultValue,
    bool Function(String)? isValid,
  }) {
    final String? val = raw[key];
    if (val == null) return defaultValue;
    if (isValid != null && !isValid(val)) return defaultValue;
    return val;
  }

  static T readEnum<T>(
    Map<String, String> raw,
    String key, {
    required T defaultValue,
    required Map<String, T> byKey,
  }) {
    final String? val = raw[key];
    if (val == null) return defaultValue;
    return byKey[val] ?? defaultValue;
  }

  static String writeEnum<T>(T value, Map<T, String> toKey) {
    return toKey[value]!;
  }

  static List<String> readStringList(
    Map<String, String> raw,
    String key, {
    required List<String> defaultValue,
    bool Function(String)? itemValidator,
    int? maxItems,
  }) {
    final String? str = raw[key];
    if (str == null) return defaultValue;
    try {
      final Object? decoded = jsonDecode(str);
      if (decoded is! List<Object?>) return defaultValue;
      if (maxItems != null && decoded.length > maxItems) return defaultValue;
      final List<String> result = <String>[];
      for (final Object? item in decoded) {
        if (item is! String) return defaultValue;
        if (itemValidator != null && !itemValidator(item)) return defaultValue;
        result.add(item);
      }
      return result;
    } catch (_) {
      return defaultValue;
    }
  }

  static String writeStringList(List<String> items) => jsonEncode(items);

  /// Enforces `home.show_tags == false => false` cleanly on load without
  /// overwriting stored `home.show_favourites` (Amendment g).
  static bool readShowFavourites(Map<String, String> raw) {
    final bool showTags = readBool(
      raw,
      SettingKeys.homeShowTags,
      defaultValue: false,
    );
    if (!showTags) return false;
    return readBool(raw, SettingKeys.homeShowFavourites, defaultValue: false);
  }

  /// Resolves valid `app.language` code, falling back safely to `'auto'`.
  static String readAppLanguageCode(Map<String, String> raw) {
    final String? val = raw[SettingKeys.appLanguage];
    if (val == null) return 'auto';
    for (final AppLanguage lang in kAppLanguages) {
      if (lang.code == val || lang.englishName == val) return lang.code;
    }
    return 'auto';
  }

  static AppLanguage appLanguageForCode(String code) {
    for (final AppLanguage lang in kAppLanguages) {
      if (lang.code == code || lang.englishName == code) return lang;
    }
    return kAppLanguages.first;
  }

  // ---- Stable canonical enum <-> persisted key maps ----

  static const Map<ThemeChoice, String> themeChoiceToKey = <ThemeChoice, String>{
    ThemeChoice.system: 'system',
    ThemeChoice.light: 'light',
    ThemeChoice.dark: 'dark',
  };
  static const Map<String, ThemeChoice> keyToThemeChoice = <String, ThemeChoice>{
    'system': ThemeChoice.system,
    'light': ThemeChoice.light,
    'dark': ThemeChoice.dark,
  };

  static const Map<SettingsDateTimeFormat, String> dateTimeToKey = <SettingsDateTimeFormat, String>{
    SettingsDateTimeFormat.format1: 'format1',
    SettingsDateTimeFormat.format2: 'format2',
    SettingsDateTimeFormat.format3: 'format3',
    SettingsDateTimeFormat.format4: 'format4',
  };
  static const Map<String, SettingsDateTimeFormat> keyToDateTime = <String, SettingsDateTimeFormat>{
    'format1': SettingsDateTimeFormat.format1,
    'format2': SettingsDateTimeFormat.format2,
    'format3': SettingsDateTimeFormat.format3,
    'format4': SettingsDateTimeFormat.format4,
  };

  static const Map<SettingsScanQuality, String> scanQualityToKey = <SettingsScanQuality, String>{
    SettingsScanQuality.standard: 'standard',
    SettingsScanQuality.high: 'high',
    SettingsScanQuality.original: 'original',
  };
  static const Map<String, SettingsScanQuality> keyToScanQuality = <String, SettingsScanQuality>{
    'standard': SettingsScanQuality.standard,
    'high': SettingsScanQuality.high,
    'original': SettingsScanQuality.original,
  };

  static const Map<String, String> colorFilterLabelToKey = <String, String>{
    'Vivid Light': 'vivid_light',
    'Original': 'original',
    'Auto': 'auto',
    'Grayscale': 'grayscale',
    'B&W': 'bw',
  };
  static const Map<String, String> colorFilterKeyToLabel = <String, String>{
    'vivid_light': 'Vivid Light',
    'original': 'Original',
    'auto': 'Auto',
    'grayscale': 'Grayscale',
    'bw': 'B&W',
  };

  static const Map<String, String> imageRotationLabelToKey = <String, String>{
    'Auto': 'auto',
    'Portrait': 'portrait',
    'Landscape': 'landscape',
  };
  static const Map<String, String> imageRotationKeyToLabel = <String, String>{
    'auto': 'Auto',
    'portrait': 'Portrait',
    'landscape': 'Landscape',
  };

  static const Map<PdfDefaultPageSize, String> pdfPageSizeToKey = <PdfDefaultPageSize, String>{
    PdfDefaultPageSize.a4: 'a4',
    PdfDefaultPageSize.letter: 'letter',
    PdfDefaultPageSize.legal: 'legal',
    PdfDefaultPageSize.original: 'original',
  };
  static const Map<String, PdfDefaultPageSize> keyToPdfPageSize = <String, PdfDefaultPageSize>{
    'a4': PdfDefaultPageSize.a4,
    'letter': PdfDefaultPageSize.letter,
    'legal': PdfDefaultPageSize.legal,
    'original': PdfDefaultPageSize.original,
  };

  static const Map<PdfDefaultOrientation, String> pdfOrientationToKey = <PdfDefaultOrientation, String>{
    PdfDefaultOrientation.auto: 'auto',
    PdfDefaultOrientation.portrait: 'portrait',
    PdfDefaultOrientation.landscape: 'landscape',
  };
  static const Map<String, PdfDefaultOrientation> keyToPdfOrientation = <String, PdfDefaultOrientation>{
    'auto': PdfDefaultOrientation.auto,
    'portrait': PdfDefaultOrientation.portrait,
    'landscape': PdfDefaultOrientation.landscape,
  };

  static const Map<PdfDefaultMargin, String> pdfMarginToKey = <PdfDefaultMargin, String>{
    PdfDefaultMargin.none: 'none',
    PdfDefaultMargin.small: 'small',
    PdfDefaultMargin.large: 'large',
  };
  static const Map<String, PdfDefaultMargin> keyToPdfMargin = <String, PdfDefaultMargin>{
    'none': PdfDefaultMargin.none,
    'small': PdfDefaultMargin.small,
    'large': PdfDefaultMargin.large,
  };

  static const Map<PdfDefaultQuality, String> pdfQualityToKey = <PdfDefaultQuality, String>{
    PdfDefaultQuality.low: 'low',
    PdfDefaultQuality.medium: 'medium',
    PdfDefaultQuality.high: 'high',
  };
  static const Map<String, PdfDefaultQuality> keyToPdfQuality = <String, PdfDefaultQuality>{
    'low': PdfDefaultQuality.low,
    'medium': PdfDefaultQuality.medium,
    'high': PdfDefaultQuality.high,
  };

  static const Map<SortOption, String> sortOptionToKey = <SortOption, String>{
    SortOption.dateNewest: 'date_newest',
    SortOption.dateOldest: 'date_oldest',
    SortOption.nameAsc: 'name_asc',
    SortOption.nameDesc: 'name_desc',
    SortOption.sizeLargest: 'size_largest',
    SortOption.pagesMost: 'pages_most',
  };
  static const Map<String, SortOption> keyToSortOption = <String, SortOption>{
    'date_newest': SortOption.dateNewest,
    'date_oldest': SortOption.dateOldest,
    'name_asc': SortOption.nameAsc,
    'name_desc': SortOption.nameDesc,
    'size_largest': SortOption.sizeLargest,
    'pages_most': SortOption.pagesMost,
  };

  static const Map<AutoBackupFrequency, String> backupFreqToKey = <AutoBackupFrequency, String>{
    AutoBackupFrequency.daily: 'daily',
    AutoBackupFrequency.weekly: 'weekly',
    AutoBackupFrequency.monthly: 'monthly',
    AutoBackupFrequency.manualOnly: 'manual_only',
  };
  static const Map<String, AutoBackupFrequency> keyToBackupFreq = <String, AutoBackupFrequency>{
    'daily': AutoBackupFrequency.daily,
    'weekly': AutoBackupFrequency.weekly,
    'monthly': AutoBackupFrequency.monthly,
    'manual_only': AutoBackupFrequency.manualOnly,
  };

  static const Map<LocalAutoBackupFrequency, String> localBackupFreqToKey = <LocalAutoBackupFrequency, String>{
    LocalAutoBackupFrequency.off: 'off',
    LocalAutoBackupFrequency.daily: 'daily',
    LocalAutoBackupFrequency.weekly: 'weekly',
    LocalAutoBackupFrequency.monthly: 'monthly',
  };
  static const Map<String, LocalAutoBackupFrequency> keyToLocalBackupFreq = <String, LocalAutoBackupFrequency>{
    'off': LocalAutoBackupFrequency.off,
    'daily': LocalAutoBackupFrequency.daily,
    'weekly': LocalAutoBackupFrequency.weekly,
    'monthly': LocalAutoBackupFrequency.monthly,
  };
}
