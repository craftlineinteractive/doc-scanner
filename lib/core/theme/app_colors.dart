import 'package:flutter/material.dart';

/// UI v3 palette. Neutral greys only; see docs/design_specs/UI_V3_ios_redesign.md.
class AppColors {
  AppColors._();

  // Primary brand
  static const Color primary = Color(0xFF14171C);
  static const Color primaryPressed = Color(0xFF2A2E35);
  static const Color primaryTint = Color(0xFFECEDF0);

  // Camera & dark accents
  static const Color cameraAccent = Color(0xFFF4F5F7);
  static const Color cameraAccentLight = Color(0xFFF4F5F7);
  static const Color cameraBackground = Color(0xFF0B0C0E);
  static const Color cameraSheet = Color(0xFF191B1F);

  /// Crop frame: visible on white paper and on the dark camera screens.
  static const Color cropFrame = Color(0xFF2673D1);
  static const Color cameraDetection = Color(0xFF34D399);

  // Neutral - Light mode
  static const Color textPrimary = Color(0xFF14171C);
  static const Color textMuted = Color(0xFF5F6570);
  static const Color canvas = Color(0xFFF2F3F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubdued = Color(0xFFECEDF0);
  static const Color hairline = Color(0xFFE3E5E9);
  static const Color borderSubtle = Color(0xFFD3D6DB);

  // Neutral - Dark mode
  static const Color darkCanvas = Color(0xFF0B0C0E);
  static const Color darkSurface = Color(0xFF191B1F);
  static const Color darkTextPrimary = Color(0xFFF4F5F7);
  static const Color darkTextMuted = Color(0xFFA3A9B3);
  static const Color darkHairline = Color(0xFF30343B);

  // Neutral - AMOLED pure black
  static const Color amoledCanvas = Color(0xFF000000);
  static const Color amoledSurface = Color(0xFF111214);
  static const Color amoledHairline = Color(0xFF26292E);
  static const Color amoledSurfaceSubdued = Color(0xFF1E2024);

  static const Color darkSurfaceSubdued = Color(0xFF272A30);

  // Switches, sliders, progress and links under the default black accent
  static const Color control = Color(0xFF2673D1);
  static const Color darkControl = Color(0xFF4C9BF5);
  static const Color link = Color(0xFF1F66BD);
  static const Color switchOff = Color(0xFFD3D6DB);
  static const Color darkSwitchOff = Color(0xFF434851);

  /// Translucent black used for solid camera scrims and page badges.
  static const Color scrim = Color(0x99000000);

  // Status & semantic
  static const Color destructive = Color(0xFFC92A2A);
  static const Color destructiveText = Color(0xFFB42323);
  static const Color darkDestructive = Color(0xFFFF7B7B);
  static const Color destructiveTint = Color(0xFFFCE8E8);
  static const Color gold = Color(0xFFF5B301);
  static const Color goldDark = Color(0xFF7A4B00);
  static const Color goldMuted = Color(0xFF7A4B00);
  static const Color goldTint = Color(0xFFFFF0CF);
  static const Color success = Color(0xFF1E8A4A);
  static const Color successText = Color(0xFF1C6B3A);
  static const Color darkSuccessText = Color(0xFF8BDBA5);
  static const Color successTint = Color(0xFFE3F4E8);

  // Category accents (Foreground / Pastel Container)
  static const Color categoryIndigo = Color(0xFF2563EB);
  static const Color categoryIndigoTint = Color(0xFFE8EFFE);
  static const Color categoryOrange = Color(0xFFC2540A);
  static const Color categoryOrangeTint = Color(0xFFFDEEDF);
  static const Color categoryEmerald = Color(0xFF1E8A4A);
  static const Color categoryEmeraldTint = Color(0xFFE3F4E8);
  static const Color categoryRose = Color(0xFFD02350);
  static const Color categoryRoseTint = Color(0xFFFDE8ED);
  static const Color categoryAmber = Color(0xFFA86200);
  static const Color categoryAmberTint = Color(0xFFFFF0CF);
  static const Color categorySky = Color(0xFF0277B0);
  static const Color categorySkyTint = Color(0xFFE1F1FA);
  static const Color categoryViolet = Color(0xFF0F766E);
  static const Color categoryVioletTint = Color(0xFFDDF2EF);
  static const Color categorySlate = Color(0xFF5F6570);
  static const Color categorySlateTint = Color(0xFFECEDF0);
}
