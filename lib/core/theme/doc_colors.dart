import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'theme_presets.dart';

/// ThemeExtension providing custom brand tokens that don't fit default ColorScheme.
class DocColors extends ThemeExtension<DocColors> {
  const DocColors({
    required this.primaryTint,
    this.accentButton = AppColors.primary,
    this.accentPressed = AppColors.primaryPressed,
    this.onAccent = Colors.white,
    this.control = AppColors.control,
    this.link = AppColors.link,
    this.switchOff = AppColors.switchOff,
    this.controlFill = AppColors.surface,
    required this.gold,
    this.goldText = AppColors.goldDark,
    required this.goldTint,
    required this.success,
    this.successText = AppColors.successText,
    required this.successTint,
    required this.destructive,
    this.destructiveText = AppColors.destructiveText,
    required this.destructiveTint,
    required this.categoryIndigo,
    required this.categoryIndigoTint,
    required this.categoryOrange,
    required this.categoryOrangeTint,
    required this.categoryEmerald,
    required this.categoryEmeraldTint,
    required this.categoryRose,
    required this.categoryRoseTint,
    required this.categoryAmber,
    required this.categoryAmberTint,
    required this.categorySky,
    required this.categorySkyTint,
    required this.categoryViolet,
    required this.categoryVioletTint,
    required this.categorySlate,
    required this.categorySlateTint,
    required this.cameraBackground,
    required this.cameraSheet,
    required this.cameraAccent,
    required this.hairline,
    required this.surfaceSubdued,
  });

  final Color primaryTint;
  final Color accentButton;
  final Color accentPressed;

  /// Content colour on [accentButton]; dark when the accent is near white.
  final Color onAccent;

  /// Switches, sliders, progress bars and selected radios.
  final Color control;

  /// Text links and text-only actions.
  final Color link;
  final Color switchOff;

  /// Fill for fields, chips and secondary buttons: white on the canvas, grey
  /// inside sheets, dialogs and cards (see [SurfaceTheme]).
  final Color controlFill;
  final Color gold;
  final Color goldText;
  final Color goldTint;
  final Color success;
  final Color successText;
  final Color successTint;
  final Color destructive;
  final Color destructiveText;
  final Color destructiveTint;
  final Color categoryIndigo;
  final Color categoryIndigoTint;
  final Color categoryOrange;
  final Color categoryOrangeTint;
  final Color categoryEmerald;
  final Color categoryEmeraldTint;
  final Color categoryRose;
  final Color categoryRoseTint;
  final Color categoryAmber;
  final Color categoryAmberTint;
  final Color categorySky;
  final Color categorySkyTint;
  final Color categoryViolet;
  final Color categoryVioletTint;
  final Color categorySlate;
  final Color categorySlateTint;
  final Color cameraBackground;
  final Color cameraSheet;
  final Color cameraAccent;
  final Color hairline;
  final Color surfaceSubdued;

  static const DocColors light = DocColors(
    primaryTint: AppColors.primaryTint,
    gold: AppColors.gold,
    goldTint: AppColors.goldTint,
    success: AppColors.success,
    successTint: AppColors.successTint,
    destructive: AppColors.destructive,
    destructiveTint: AppColors.destructiveTint,
    categoryIndigo: AppColors.categoryIndigo,
    categoryIndigoTint: AppColors.categoryIndigoTint,
    categoryOrange: AppColors.categoryOrange,
    categoryOrangeTint: AppColors.categoryOrangeTint,
    categoryEmerald: AppColors.categoryEmerald,
    categoryEmeraldTint: AppColors.categoryEmeraldTint,
    categoryRose: AppColors.categoryRose,
    categoryRoseTint: AppColors.categoryRoseTint,
    categoryAmber: AppColors.categoryAmber,
    categoryAmberTint: AppColors.categoryAmberTint,
    categorySky: AppColors.categorySky,
    categorySkyTint: AppColors.categorySkyTint,
    categoryViolet: AppColors.categoryViolet,
    categoryVioletTint: AppColors.categoryVioletTint,
    categorySlate: AppColors.categorySlate,
    categorySlateTint: AppColors.categorySlateTint,
    cameraBackground: AppColors.cameraBackground,
    cameraSheet: AppColors.cameraSheet,
    cameraAccent: AppColors.cameraAccent,
    hairline: AppColors.hairline,
    surfaceSubdued: AppColors.surfaceSubdued,
  );

  static const DocColors dark = DocColors(
    primaryTint: AppColors.darkSurfaceSubdued,
    accentButton: AppColors.darkTextPrimary,
    accentPressed: AppColors.darkSwitchOff,
    onAccent: AppColors.textPrimary,
    control: AppColors.darkControl,
    link: AppColors.darkControl,
    switchOff: AppColors.darkSwitchOff,
    controlFill: AppColors.darkSurface,
    gold: AppColors.gold,
    goldText: Color(0xFFF5CB73),
    goldTint: Color(0xFF3A2C0C),
    success: Color(0xFF4CC47A),
    successText: AppColors.darkSuccessText,
    successTint: Color(0xFF17341F),
    destructive: AppColors.darkDestructive,
    destructiveText: AppColors.darkDestructive,
    destructiveTint: Color(0xFF3B1D1F),
    categoryIndigo: Color(0xFF7FB2FF),
    categoryIndigoTint: Color(0xFF1B2A42),
    categoryOrange: Color(0xFFFF9D57),
    categoryOrangeTint: Color(0xFF3A2413),
    categoryEmerald: Color(0xFF7ED59B),
    categoryEmeraldTint: Color(0xFF17341F),
    categoryRose: Color(0xFFFF8BA5),
    categoryRoseTint: Color(0xFF3C1A23),
    categoryAmber: Color(0xFFF5CB73),
    categoryAmberTint: Color(0xFF3A2C0C),
    categorySky: Color(0xFF6CC4F2),
    categorySkyTint: Color(0xFF14303F),
    categoryViolet: Color(0xFF63D1C4),
    categoryVioletTint: Color(0xFF12332F),
    categorySlate: Color(0xFFA3A9B3),
    categorySlateTint: Color(0xFF272A30),
    cameraBackground: AppColors.cameraBackground,
    cameraSheet: AppColors.cameraSheet,
    cameraAccent: AppColors.cameraAccent,
    hairline: AppColors.darkHairline,
    surfaceSubdued: AppColors.darkSurfaceSubdued,
  );

  /// Accent for badges on page previews; a near-white accent becomes blue so it
  /// shows on both the paper and the dark tile around it.
  Color get accentOnPaper =>
      onAccent == Colors.white ? accentButton : AppColors.cropFrame;

  /// Derives a [DocColors] palette parameterized by [preset], [isDark], and [amoled].
  static DocColors fromAccent(
    AccentPreset preset, {
    required bool isDark,
    bool amoled = false,
  }) {
    final DocColors base = isDark ? dark : light;
    return base.copyWith(
      primaryTint: preset.isNeutral
          ? (isDark
                ? (amoled
                      ? AppColors.amoledSurfaceSubdued
                      : AppColors.darkSurfaceSubdued)
                : AppColors.surfaceSubdued)
          : (isDark ? preset.tintDark : preset.primaryTint),
      accentButton: preset.isNeutral && isDark
          ? preset.primaryDark
          : preset.primary,
      accentPressed: preset.primaryPressed,
      onAccent: preset.isNeutral && isDark
          ? AppColors.textPrimary
          : Colors.white,
      control: preset.isNeutral
          ? (isDark ? AppColors.darkControl : AppColors.control)
          : (isDark ? preset.primaryDark : preset.primary),
      link: preset.isNeutral
          ? (isDark ? AppColors.darkControl : AppColors.link)
          : (isDark ? preset.primaryDark : preset.primary),
      controlFill: isDark
          ? (amoled ? AppColors.amoledSurface : AppColors.darkSurface)
          : AppColors.surface,
      hairline: isDark
          ? (amoled ? AppColors.amoledHairline : AppColors.darkHairline)
          : AppColors.hairline,
      surfaceSubdued: isDark
          ? (amoled
                ? AppColors.amoledSurfaceSubdued
                : AppColors.darkSurfaceSubdued)
          : AppColors.surfaceSubdued,
    );
  }

  @override
  DocColors copyWith({
    Color? primaryTint,
    Color? accentButton,
    Color? accentPressed,
    Color? onAccent,
    Color? control,
    Color? link,
    Color? switchOff,
    Color? controlFill,
    Color? gold,
    Color? goldText,
    Color? goldTint,
    Color? success,
    Color? successText,
    Color? successTint,
    Color? destructive,
    Color? destructiveText,
    Color? destructiveTint,
    Color? categoryIndigo,
    Color? categoryIndigoTint,
    Color? categoryOrange,
    Color? categoryOrangeTint,
    Color? categoryEmerald,
    Color? categoryEmeraldTint,
    Color? categoryRose,
    Color? categoryRoseTint,
    Color? categoryAmber,
    Color? categoryAmberTint,
    Color? categorySky,
    Color? categorySkyTint,
    Color? categoryViolet,
    Color? categoryVioletTint,
    Color? categorySlate,
    Color? categorySlateTint,
    Color? cameraBackground,
    Color? cameraSheet,
    Color? cameraAccent,
    Color? hairline,
    Color? surfaceSubdued,
  }) => DocColors(
    primaryTint: primaryTint ?? this.primaryTint,
    accentButton: accentButton ?? this.accentButton,
    accentPressed: accentPressed ?? this.accentPressed,
    onAccent: onAccent ?? this.onAccent,
    control: control ?? this.control,
    link: link ?? this.link,
    switchOff: switchOff ?? this.switchOff,
    controlFill: controlFill ?? this.controlFill,
    gold: gold ?? this.gold,
    goldText: goldText ?? this.goldText,
    goldTint: goldTint ?? this.goldTint,
    success: success ?? this.success,
    successText: successText ?? this.successText,
    successTint: successTint ?? this.successTint,
    destructive: destructive ?? this.destructive,
    destructiveText: destructiveText ?? this.destructiveText,
    destructiveTint: destructiveTint ?? this.destructiveTint,
    categoryIndigo: categoryIndigo ?? this.categoryIndigo,
    categoryIndigoTint: categoryIndigoTint ?? this.categoryIndigoTint,
    categoryOrange: categoryOrange ?? this.categoryOrange,
    categoryOrangeTint: categoryOrangeTint ?? this.categoryOrangeTint,
    categoryEmerald: categoryEmerald ?? this.categoryEmerald,
    categoryEmeraldTint: categoryEmeraldTint ?? this.categoryEmeraldTint,
    categoryRose: categoryRose ?? this.categoryRose,
    categoryRoseTint: categoryRoseTint ?? this.categoryRoseTint,
    categoryAmber: categoryAmber ?? this.categoryAmber,
    categoryAmberTint: categoryAmberTint ?? this.categoryAmberTint,
    categorySky: categorySky ?? this.categorySky,
    categorySkyTint: categorySkyTint ?? this.categorySkyTint,
    categoryViolet: categoryViolet ?? this.categoryViolet,
    categoryVioletTint: categoryVioletTint ?? this.categoryVioletTint,
    categorySlate: categorySlate ?? this.categorySlate,
    categorySlateTint: categorySlateTint ?? this.categorySlateTint,
    cameraBackground: cameraBackground ?? this.cameraBackground,
    cameraSheet: cameraSheet ?? this.cameraSheet,
    cameraAccent: cameraAccent ?? this.cameraAccent,
    hairline: hairline ?? this.hairline,
    surfaceSubdued: surfaceSubdued ?? this.surfaceSubdued,
  );

  @override
  DocColors lerp(ThemeExtension<DocColors>? other, double t) {
    if (other is! DocColors) return this;
    return DocColors(
      primaryTint: Color.lerp(primaryTint, other.primaryTint, t)!,
      accentButton: Color.lerp(accentButton, other.accentButton, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      control: Color.lerp(control, other.control, t)!,
      link: Color.lerp(link, other.link, t)!,
      switchOff: Color.lerp(switchOff, other.switchOff, t)!,
      controlFill: Color.lerp(controlFill, other.controlFill, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldText: Color.lerp(goldText, other.goldText, t)!,
      goldTint: Color.lerp(goldTint, other.goldTint, t)!,
      success: Color.lerp(success, other.success, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      successTint: Color.lerp(successTint, other.successTint, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
      destructiveText: Color.lerp(destructiveText, other.destructiveText, t)!,
      destructiveTint: Color.lerp(destructiveTint, other.destructiveTint, t)!,
      categoryIndigo: Color.lerp(categoryIndigo, other.categoryIndigo, t)!,
      categoryIndigoTint: Color.lerp(
        categoryIndigoTint,
        other.categoryIndigoTint,
        t,
      )!,
      categoryOrange: Color.lerp(categoryOrange, other.categoryOrange, t)!,
      categoryOrangeTint: Color.lerp(
        categoryOrangeTint,
        other.categoryOrangeTint,
        t,
      )!,
      categoryEmerald: Color.lerp(categoryEmerald, other.categoryEmerald, t)!,
      categoryEmeraldTint: Color.lerp(
        categoryEmeraldTint,
        other.categoryEmeraldTint,
        t,
      )!,
      categoryRose: Color.lerp(categoryRose, other.categoryRose, t)!,
      categoryRoseTint: Color.lerp(
        categoryRoseTint,
        other.categoryRoseTint,
        t,
      )!,
      categoryAmber: Color.lerp(categoryAmber, other.categoryAmber, t)!,
      categoryAmberTint: Color.lerp(
        categoryAmberTint,
        other.categoryAmberTint,
        t,
      )!,
      categorySky: Color.lerp(categorySky, other.categorySky, t)!,
      categorySkyTint: Color.lerp(categorySkyTint, other.categorySkyTint, t)!,
      categoryViolet: Color.lerp(categoryViolet, other.categoryViolet, t)!,
      categoryVioletTint: Color.lerp(
        categoryVioletTint,
        other.categoryVioletTint,
        t,
      )!,
      categorySlate: Color.lerp(categorySlate, other.categorySlate, t)!,
      categorySlateTint: Color.lerp(
        categorySlateTint,
        other.categorySlateTint,
        t,
      )!,
      cameraBackground: Color.lerp(
        cameraBackground,
        other.cameraBackground,
        t,
      )!,
      cameraSheet: Color.lerp(cameraSheet, other.cameraSheet, t)!,
      cameraAccent: Color.lerp(cameraAccent, other.cameraAccent, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      surfaceSubdued: Color.lerp(surfaceSubdued, other.surfaceSubdued, t)!,
    );
  }
}

extension DocColorsExtension on BuildContext {
  DocColors get docColors =>
      Theme.of(this).extension<DocColors>() ?? DocColors.light;

  /// Secondary text and quiet icons, correct in light and dark.
  Color get mutedText => Theme.of(this).colorScheme.onSurfaceVariant;
}
