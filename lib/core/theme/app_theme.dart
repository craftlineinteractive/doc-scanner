import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'doc_colors.dart';
import 'theme_presets.dart';

/// Application theme configurations for light, dark, and specialized camera viewports.
class AppTheme {
  AppTheme._();

  /// Light theme.
  static ThemeData get light => lightFor(AccentPresets.defaultPreset);

  /// Light theme parameterized by [preset].
  static ThemeData lightFor(AccentPreset preset) {
    final ColorScheme colorScheme = ColorScheme.light(
      primary: preset.primary,
      onPrimary: Colors.white,
      primaryContainer: preset.primaryTint,
      onPrimaryContainer: preset.primary,
      secondary: AppColors.categoryEmerald,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.categoryEmeraldTint,
      onSecondaryContainer: AppColors.categoryEmerald,
      tertiary: AppColors.gold,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.goldTint,
      onTertiaryContainer: AppColors.goldDark,
      error: AppColors.destructive,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textMuted,
      outline: AppColors.textMuted,
      outlineVariant: AppColors.hairline,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: AppColors.canvas,
      textColor: AppColors.textPrimary,
      mutedTextColor: AppColors.textMuted,
      surfaceColor: AppColors.surface,
      borderColor: AppColors.hairline,
      docColors: DocColors.fromAccent(preset, isDark: false),
    );
  }

  /// Dark theme.
  static ThemeData get dark => darkFor(AccentPresets.defaultPreset);

  /// Dark theme parameterized by [preset] and optional [amoled] pure black mode.
  static ThemeData darkFor(AccentPreset preset, {bool amoled = false}) {
    final Color scaffoldBg = amoled
        ? AppColors.amoledCanvas
        : AppColors.darkCanvas;
    final Color surfaceBg = amoled
        ? AppColors.amoledSurface
        : AppColors.darkSurface;
    final Color borderColor = amoled
        ? AppColors.amoledHairline
        : AppColors.darkHairline;

    final ColorScheme colorScheme = ColorScheme.dark(
      primary: preset.primaryDark,
      onPrimary: AppColors.textPrimary,
      primaryContainer: preset.tintDark,
      onPrimaryContainer: preset.primaryDark,
      secondary: AppColors.categoryEmerald,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFF17341F),
      onSecondaryContainer: AppColors.darkSuccessText,
      tertiary: AppColors.gold,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFF3A2C0C),
      onTertiaryContainer: const Color(0xFFF5CB73),
      error: AppColors.darkDestructive,
      onError: AppColors.textPrimary,
      surface: surfaceBg,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextMuted,
      outline: AppColors.darkTextMuted,
      outlineVariant: borderColor,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: scaffoldBg,
      textColor: AppColors.darkTextPrimary,
      mutedTextColor: AppColors.darkTextMuted,
      surfaceColor: surfaceBg,
      borderColor: borderColor,
      docColors: DocColors.fromAccent(preset, isDark: true, amoled: amoled),
    );
  }

  /// Specialized camera dark theme used by viewfinder and adjust screens.
  static ThemeData get camera {
    final ColorScheme colorScheme = const ColorScheme.dark(
      primary: AppColors.cameraAccent,
      onPrimary: AppColors.textPrimary,
      primaryContainer: AppColors.cameraSheet,
      onPrimaryContainer: AppColors.cameraAccentLight,
      secondary: AppColors.categoryEmerald,
      onSecondary: Colors.white,
      error: AppColors.destructive,
      onError: Colors.white,
      surface: AppColors.cameraSheet,
      onSurface: Colors.white,
      onSurfaceVariant: AppColors.darkTextMuted,
      outline: AppColors.darkTextMuted,
      outlineVariant: AppColors.darkHairline,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: AppColors.cameraBackground,
      textColor: Colors.white,
      mutedTextColor: AppColors.darkTextMuted,
      surfaceColor: AppColors.cameraSheet,
      borderColor: AppColors.darkHairline,
      docColors: DocColors.dark,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color textColor,
    required Color mutedTextColor,
    required Color surfaceColor,
    required Color borderColor,
    required DocColors docColors,
  }) {
    final TextTheme textTheme = AppTypography.createTextTheme(
      textColor,
      mutedTextColor,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[docColors],

      // App bar
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: colorScheme.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        centerTitle: true,
        titleTextStyle: AppTypography.headlineMd.copyWith(color: textColor),
        iconTheme: IconThemeData(color: textColor, size: 24),
      ),

      // Card
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.roundedCard,
          side: BorderSide.none,
        ),
        margin: EdgeInsets.zero,
      ),

      // Buttons: 52 high pills
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 52),
          elevation: 0,
          backgroundColor: docColors.accentButton,
          foregroundColor: docColors.onAccent,
          disabledBackgroundColor: docColors.accentButton.withValues(
            alpha: 0.4,
          ),
          disabledForegroundColor: docColors.onAccent.withValues(alpha: 0.7),
          shape: const StadiumBorder(),
          textStyle: AppTypography.headlineSm.copyWith(
            color: docColors.onAccent,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          backgroundColor: docColors.accentButton,
          foregroundColor: docColors.onAccent,
          shape: const StadiumBorder(),
          textStyle: AppTypography.headlineSm.copyWith(
            color: docColors.onAccent,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: textColor,
          backgroundColor: docColors.surfaceSubdued,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          textStyle: AppTypography.headlineSm.copyWith(color: textColor),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: docColors.link,
          shape: const StadiumBorder(),
          textStyle: AppTypography.headlineSm.copyWith(color: docColors.link),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
      ),

      inputDecorationTheme: inputThemeFor(
        fill: docColors.controlFill,
        docColors: docColors,
        text: textColor,
        muted: mutedTextColor,
      ),
      chipTheme: chipThemeFor(
        fill: docColors.controlFill,
        docColors: docColors,
        text: textColor,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: docColors.control,
        inactiveTrackColor: docColors.switchOff,
        thumbColor: Colors.white,
        overlayColor: docColors.control.withValues(alpha: 0.12),
        trackHeight: 4,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: docColors.control,
        linearTrackColor: docColors.surfaceSubdued,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStatePropertyAll<Color>(docColors.control),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.roundedSm),
        side: BorderSide.none,
        checkColor: WidgetStatePropertyAll<Color>(docColors.onAccent),
        fillColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? docColors.accentButton
              : docColors.switchOff,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceColor,
        elevation: 12,
        shadowColor: const Color(0x2E000000),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.roundedCard),
        textStyle: AppTypography.bodyMd.copyWith(color: textColor),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: surfaceColor,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.drawerRadius,
        ),
      ),

      // Bottom Sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceColor,
        modalBackgroundColor: surfaceColor,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.sheetRadius),
        dragHandleColor: docColors.switchOff,
        dragHandleSize: const Size(36, 4),
        showDragHandle: false,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        elevation: 12,
        shadowColor: const Color(0x2E000000),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.roundedDialog,
        ),
        titleTextStyle: AppTypography.headlineMd.copyWith(color: textColor),
        contentTextStyle: AppTypography.bodyMd.copyWith(color: textColor),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return docColors.control;
          }
          return docColors.switchOff;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      // SnackBar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: textColor,
        contentTextStyle: AppTypography.bodyMd.copyWith(color: scaffoldBg),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.roundedInput,
        ),
        actionTextColor: scaffoldBg.computeLuminance() > 0.5
            ? AppColors.gold
            : AppColors.goldDark,
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 0.5,
        space: 1,
      ),
    );
  }

  /// Filled fields with no outline. A focused field uses a stronger fill and an
  /// error field the red tint, plus its message.
  static InputDecorationTheme inputThemeFor({
    required Color fill,
    required DocColors docColors,
    required Color text,
    required Color muted,
  }) {
    const UnderlineInputBorder none = UnderlineInputBorder(
      borderRadius: AppRadii.roundedInput,
      borderSide: BorderSide.none,
    );
    return InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.error)) {
          return docColors.destructiveTint;
        }
        if (states.contains(WidgetState.focused)) {
          return Color.alphaBlend(text.withValues(alpha: 0.05), fill);
        }
        return fill;
      }),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 15,
      ),
      hintStyle: AppTypography.bodyMd.copyWith(color: muted),
      labelStyle: AppTypography.bodyMd.copyWith(color: text),
      errorStyle: AppTypography.bodySm.copyWith(
        color: docColors.destructiveText,
      ),
      border: none,
      enabledBorder: none,
      focusedBorder: none,
      errorBorder: none,
      focusedErrorBorder: none,
      disabledBorder: none,
    );
  }

  /// Pill chips; the selected chip is filled with the accent.
  static ChipThemeData chipThemeFor({
    required Color fill,
    required DocColors docColors,
    required Color text,
  }) {
    return ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? docColors.accentButton
            : fill,
      ),
      labelStyle: AppTypography.labelMd.copyWith(
        color: WidgetStateColor.resolveWith(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? docColors.onAccent : text,
        ),
      ),
      showCheckmark: false,
      iconTheme: IconThemeData(color: text, size: 18),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 9,
      ),
      shape: const StadiumBorder(),
      side: BorderSide.none,
      elevation: 0,
      pressElevation: 0,
    );
  }
}
