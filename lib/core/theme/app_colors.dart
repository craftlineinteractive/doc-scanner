import 'package:flutter/material.dart';

/// Color palette reflecting the values rendered in mockup screens.
class AppColors {
  AppColors._();

  // Primary brand
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryPressed = Color(0xFF4338CA);
  static const Color primaryTint = Color(0xFFEEF0FF);

  // Camera & dark accents
  static const Color cameraAccent = Color(0xFF6366F1);
  static const Color cameraAccentLight = Color(0xFF818CF8);
  static const Color cameraBackground = Color(0xFF0F1220);
  static const Color cameraSheet = Color(0xFF1A1D2E);
  static const Color cameraDetection = Color(0xFF34D399);

  // Neutral - Light mode
  static const Color textPrimary = Color(0xFF1E2340);
  static const Color textMuted = Color(0xFF656B88);
  static const Color canvas = Color(0xFFF4F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubdued = Color(0xFFEEF2F6);
  static const Color hairline = Color(0xFFE9ECF3);
  static const Color borderSubtle = Color(0xFFE2E8F0);

  // Neutral - Dark mode (derived from camera surfaces)
  // TODO: Dark theme for normal screens is derived from camera colors; verify when designs are provided.
  static const Color darkCanvas = Color(0xFF0F1220);
  static const Color darkSurface = Color(0xFF1A1D2E);
  static const Color darkTextPrimary = Color(0xFFE6E8F2);
  static const Color darkTextMuted = Color(0xFF9AA0B8);
  static const Color darkHairline = Color(0xFF2A2E44);

  // Neutral - AMOLED pure black
  static const Color amoledCanvas = Color(0xFF000000);
  static const Color amoledSurface = Color(0xFF0B0B0F);
  static const Color amoledHairline = Color(0xFF1F2230);
  static const Color amoledSurfaceSubdued = Color(0xFF14161D);

  // Status & semantic
  static const Color destructive = Color(0xFFE5484D);
  static const Color destructiveText = Color(0xFFB91C1C);
  static const Color darkDestructive = Color(0xFFFF7A7E);
  static const Color destructiveTint = Color(0xFFFEE2E2);
  static const Color gold = Color(0xFFF5B301);
  static const Color goldDark = Color(0xFF783200);
  static const Color goldMuted = Color(0xFF9A5B15);
  static const Color goldTint = Color(0xFFFFF6DD);
  static const Color success = Color(0xFF10B981);
  static const Color successText = Color(0xFF047857);
  static const Color darkSuccessText = Color(0xFF34D399);
  static const Color successTint = Color(0xFFECFDF5);

  // Category accents (Foreground / Pastel Container)
  static const Color categoryIndigo = Color(0xFF4F46E5);
  static const Color categoryIndigoTint = Color(0xFFEEF0FF);
  static const Color categoryOrange = Color(0xFFF97316);
  static const Color categoryOrangeTint = Color(0xFFFFF7ED);
  static const Color categoryEmerald = Color(0xFF10B981);
  static const Color categoryEmeraldTint = Color(0xFFECFDF5);
  static const Color categoryRose = Color(0xFFF43F5E);
  static const Color categoryRoseTint = Color(0xFFFFF1F2);
  static const Color categoryAmber = Color(0xFFD97706);
  static const Color categoryAmberTint = Color(0xFFFEF3C7);
  static const Color categorySky = Color(0xFF0284C7);
  static const Color categorySkyTint = Color(0xFFE0F2FE);
  static const Color categoryViolet = Color(0xFF7C3AED);
  static const Color categoryVioletTint = Color(0xFFF3E8FF);
  static const Color categorySlate = Color(0xFF475569);
  static const Color categorySlateTint = Color(0xFFF1F5F9);
}
