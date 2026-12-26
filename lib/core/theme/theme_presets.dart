import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Identifiers for selectable application accent themes.
///
/// These names are stored in settings, so they stay even where the visible
/// label changed: indigo is "Blue", violet is "Teal", graphite is "Black".
enum AccentPresetId { indigo, ocean, emerald, sunset, violet, rose, graphite }

/// Complete light + dark token definition for an application accent theme.
class AccentPreset {
  const AccentPreset({
    required this.id,
    required this.name,
    required this.isPremium,
    required this.primary,
    required this.primaryPressed,
    required this.primaryTint,
    required this.primaryDark,
    required this.tintDark,
  });

  final AccentPresetId id;
  final String name;
  final bool isPremium;

  /// Primary accent on light surfaces & filled-button background in all modes.
  final Color primary;
  final Color primaryPressed;
  final Color primaryTint;

  /// Accessible foreground accent for dark & AMOLED surfaces / dark tints.
  final Color primaryDark;
  final Color tintDark;

  /// The black accent: near-white fills in dark mode and blue controls.
  bool get isNeutral => id == AccentPresetId.graphite;
}

/// Registry of all 7 supported accent presets.
class AccentPresets {
  AccentPresets._();

  static const AccentPreset indigo = AccentPreset(
    id: AccentPresetId.indigo,
    name: 'Blue',
    isPremium: false,
    primary: Color(0xFF2563EB),
    primaryPressed: Color(0xFF1D4FC4),
    primaryTint: Color(0xFFEDF3FF),
    primaryDark: Color(0xFF7FB2FF),
    tintDark: Color(0xFF1B2A42),
  );

  static const AccentPreset ocean = AccentPreset(
    id: AccentPresetId.ocean,
    name: 'Ocean',
    isPremium: false,
    primary: Color(0xFF0369A1),
    primaryPressed: Color(0xFF075985),
    primaryTint: Color(0xFFE0F2FE),
    primaryDark: Color(0xFF38BDF8),
    tintDark: Color(0xFF0F2A3F),
  );

  static const AccentPreset emerald = AccentPreset(
    id: AccentPresetId.emerald,
    name: 'Emerald',
    isPremium: true,
    primary: Color(0xFF047857),
    primaryPressed: Color(0xFF065F46),
    primaryTint: Color(0xFFD1FAE5),
    primaryDark: Color(0xFF34D399),
    tintDark: Color(0xFF0E2F24),
  );

  static const AccentPreset sunset = AccentPreset(
    id: AccentPresetId.sunset,
    name: 'Sunset',
    isPremium: true,
    primary: Color(0xFFC2410C),
    primaryPressed: Color(0xFF9A3412),
    primaryTint: Color(0xFFFFEDD5),
    primaryDark: Color(0xFFFB923C),
    tintDark: Color(0xFF382012),
  );

  static const AccentPreset violet = AccentPreset(
    id: AccentPresetId.violet,
    name: 'Teal',
    isPremium: true,
    primary: Color(0xFF0F766E),
    primaryPressed: Color(0xFF0B5C56),
    primaryTint: Color(0xFFDDF2EF),
    primaryDark: Color(0xFF63D1C4),
    tintDark: Color(0xFF12332F),
  );

  static const AccentPreset rose = AccentPreset(
    id: AccentPresetId.rose,
    name: 'Rose',
    isPremium: true,
    primary: Color(0xFFBE123C),
    primaryPressed: Color(0xFF9F1239),
    primaryTint: Color(0xFFFFE4E6),
    primaryDark: Color(0xFFFB7185),
    tintDark: Color(0xFF381822),
  );

  static const AccentPreset graphite = AccentPreset(
    id: AccentPresetId.graphite,
    name: 'Black',
    isPremium: false,
    primary: AppColors.primary,
    primaryPressed: AppColors.primaryPressed,
    primaryTint: AppColors.primaryTint,
    primaryDark: AppColors.darkTextPrimary,
    tintDark: AppColors.darkSurfaceSubdued,
  );

  /// Accent for fresh installs and after Reset Settings.
  static const AccentPreset defaultPreset = graphite;

  static const List<AccentPreset> all = <AccentPreset>[
    graphite,
    indigo,
    ocean,
    emerald,
    sunset,
    violet,
    rose,
  ];

  static AccentPreset byId(AccentPresetId id) {
    return all.firstWhere(
      (AccentPreset p) => p.id == id,
      orElse: () => defaultPreset,
    );
  }
}
