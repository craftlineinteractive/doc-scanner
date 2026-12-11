import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Identifiers for selectable application accent themes.
enum AccentPresetId {
  indigo,
  ocean,
  emerald,
  sunset,
  violet,
  rose,
  graphite,
}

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
}

/// Registry of all 7 supported accent presets.
class AccentPresets {
  AccentPresets._();

  static const AccentPreset indigo = AccentPreset(
    id: AccentPresetId.indigo,
    name: 'Indigo',
    isPremium: false,
    primary: AppColors.primary,
    primaryPressed: AppColors.primaryPressed,
    primaryTint: AppColors.primaryTint,
    primaryDark: Color(0xFF818CF8),
    tintDark: Color(0xFF232645),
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
    name: 'Violet',
    isPremium: true,
    primary: Color(0xFF7C3AED),
    primaryPressed: Color(0xFF6D28D9),
    primaryTint: Color(0xFFEDE9FE),
    primaryDark: Color(0xFFA78BFA),
    tintDark: Color(0xFF271E45),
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
    name: 'Graphite',
    isPremium: true,
    primary: Color(0xFF374151),
    primaryPressed: Color(0xFF1F2937),
    primaryTint: Color(0xFFE5E7EB),
    primaryDark: Color(0xFFCBD5E1),
    tintDark: Color(0xFF222733),
  );

  static const List<AccentPreset> all = <AccentPreset>[
    indigo,
    ocean,
    emerald,
    sunset,
    violet,
    rose,
    graphite,
  ];

  static AccentPreset byId(AccentPresetId id) {
    return all.firstWhere((AccentPreset p) => p.id == id, orElse: () => indigo);
  }
}
