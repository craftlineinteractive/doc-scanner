import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography hierarchy using Inter from Google Fonts.
/// No all-caps labels and nothing smaller than 12.
class AppTypography {
  AppTypography._();

  static const String fontFamily = 'Inter';

  /// Large screen title: 32/700.
  static final TextStyle displayLarge = GoogleFonts.inter(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 38 / 32,
    letterSpacing: -0.8,
  );

  /// Hero numbers and onboarding titles: 28/700.
  static final TextStyle headlineXl = GoogleFonts.inter(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
    letterSpacing: -0.6,
  );

  /// Sheet and page titles: 22/700.
  static final TextStyle headlineLg = GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
    letterSpacing: -0.4,
  );

  /// Section titles: 20/700.
  static final TextStyle sectionTitle = GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26 / 20,
    letterSpacing: -0.3,
  );

  /// Compact bar and dialog titles: 18/600.
  static final TextStyle headlineMd = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    letterSpacing: -0.2,
  );

  /// Buttons and emphasised rows: 16/600.
  static final TextStyle headlineSm = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
    letterSpacing: -0.1,
  );

  /// List row titles: 16/500.
  static final TextStyle rowTitle = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 22 / 16,
    letterSpacing: -0.1,
  );

  /// Long text: 16/400.
  static final TextStyle bodyLg = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 23 / 16,
    letterSpacing: 0,
  );

  /// Body: 15/400.
  static final TextStyle bodyMd = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 21 / 15,
    letterSpacing: 0,
  );

  /// Secondary text: 13/400.
  static final TextStyle bodySm = GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
    letterSpacing: 0,
  );

  /// Chips and inline actions: 14/500.
  static final TextStyle labelMd = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0,
  );

  /// Smallest label: 12/600.
  static final TextStyle labelSm = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0,
  );

  /// Generates a complete Material 3 TextTheme bound to the specified primary text color.
  static TextTheme createTextTheme(Color textColor, Color mutedColor) {
    return TextTheme(
      headlineLarge: headlineXl.copyWith(color: textColor),
      headlineMedium: headlineLg.copyWith(color: textColor),
      headlineSmall: headlineMd.copyWith(color: textColor),
      titleLarge: headlineMd.copyWith(color: textColor),
      titleMedium: headlineSm.copyWith(color: textColor),
      titleSmall: labelMd.copyWith(color: textColor),
      bodyLarge: bodyLg.copyWith(color: textColor),
      bodyMedium: bodyMd.copyWith(color: textColor),
      bodySmall: bodySm.copyWith(color: mutedColor),
      labelLarge: labelMd.copyWith(color: textColor),
      labelMedium: labelSm.copyWith(color: mutedColor),
      labelSmall: labelSm.copyWith(color: mutedColor),
    );
  }
}
