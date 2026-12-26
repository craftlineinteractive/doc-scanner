import 'dart:math' as math;
import 'package:docscanner/core/theme/app_colors.dart';
import 'package:docscanner/core/theme/app_theme.dart';
import 'package:docscanner/core/theme/doc_colors.dart';
import 'package:docscanner/core/theme/theme_presets.dart';
import 'package:docscanner/core/widgets/chips/days_left_chip.dart';
import 'package:docscanner/core/widgets/chips/status_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

double _linearize(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color color) {
  final double r = _linearize(color.r);
  final double g = _linearize(color.g);
  final double b = _linearize(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double contrastRatio(Color a, Color b) {
  final double l1 = _luminance(a);
  final double l2 = _luminance(b);
  final double bright = math.max(l1, l2);
  final double dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void _expectContrast(
  String label,
  Color fg,
  Color bg, {
  double minRatio = 4.5,
}) {
  final double ratio = contrastRatio(fg, bg);
  expect(
    ratio,
    greaterThanOrEqualTo(minRatio),
    reason: '$label contrast ${ratio.toStringAsFixed(2)}:1 < $minRatio:1',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('WCAG Contrast Tests (Light, Dark, AMOLED x all 6 Accents)', () {
    for (final AccentPreset preset in AccentPresets.all) {
      for (final ({String name, ThemeData theme, bool isDark}) mode
          in <({String name, ThemeData theme, bool isDark})>[
            (name: 'light', theme: AppTheme.lightFor(preset), isDark: false),
            (
              name: 'dark',
              theme: AppTheme.darkFor(preset, amoled: false),
              isDark: true,
            ),
            (
              name: 'amoled',
              theme: AppTheme.darkFor(preset, amoled: true),
              isDark: true,
            ),
          ]) {
        test('${preset.name} (${mode.name}) passes WCAG AA token pairs', () {
          final ThemeData theme = mode.theme;
          final DocColors docColors = theme.extension<DocColors>()!;
          final Color surface = theme.cardTheme.color!;
          final Color canvas = theme.scaffoldBackgroundColor;
          final Color onSurface = theme.colorScheme.onSurface;
          final Color muted = theme.colorScheme.onSurfaceVariant;
          final Color accent = theme.colorScheme.primary;

          // Primary and muted body text on surface, canvas, and subdued surface
          _expectContrast('${preset.name}/${mode.name} onSurface on surface', onSurface, surface);
          _expectContrast('${preset.name}/${mode.name} onSurface on canvas', onSurface, canvas);
          _expectContrast('${preset.name}/${mode.name} muted on surface', muted, surface);
          _expectContrast('${preset.name}/${mode.name} muted on canvas', muted, canvas);
          _expectContrast('${preset.name}/${mode.name} muted on surfaceSubdued', muted, docColors.surfaceSubdued);

          // Filled buttons & switches (onAccent on accentButton)
          _expectContrast('${preset.name}/${mode.name} onAccent on accentButton', docColors.onAccent, docColors.accentButton);

          // Button content, chips, snackbar and progress (UI v3)
          _expectContrast('${preset.name}/${mode.name} onPrimary on primary', theme.colorScheme.onPrimary, accent);
          _expectContrast('${preset.name}/${mode.name} onSurface on controlFill', onSurface, docColors.controlFill);
          _expectContrast('${preset.name}/${mode.name} onSurface on surfaceSubdued', onSurface, docColors.surfaceSubdued);
          _expectContrast('${preset.name}/${mode.name} control on surface (UI)', docColors.control, surface, minRatio: 3.0);
          final SnackBarThemeData snack = theme.snackBarTheme;
          _expectContrast('${preset.name}/${mode.name} snackbar text', snack.contentTextStyle!.color!, snack.backgroundColor!);
          _expectContrast('${preset.name}/${mode.name} snackbar action', snack.actionTextColor!, snack.backgroundColor!);

          // Accent ink on surface, canvas, and primaryTint
          _expectContrast('${preset.name}/${mode.name} accent on surface (UI/text)', accent, surface, minRatio: mode.isDark ? 4.5 : 3.0);
          _expectContrast('${preset.name}/${mode.name} accent on canvas (UI/text)', accent, canvas, minRatio: mode.isDark ? 4.5 : 3.0);
          _expectContrast('${preset.name}/${mode.name} accent on primaryTint', accent, docColors.primaryTint);

          // Semantic pairs (text on tints, surfaces, and chips)
          _expectContrast('${preset.name}/${mode.name} destructive on surface', docColors.destructive, surface, minRatio: mode.isDark ? 4.5 : 3.0);
          _expectContrast('${preset.name}/${mode.name} destructive on canvas', docColors.destructive, canvas, minRatio: mode.isDark ? 4.5 : 3.0);
          _expectContrast('${preset.name}/${mode.name} destructiveText on destructiveTint', docColors.destructiveText, docColors.destructiveTint);
          _expectContrast('${preset.name}/${mode.name} successText on successTint', docColors.successText, docColors.successTint);
          _expectContrast('${preset.name}/${mode.name} successText on surface', docColors.successText, surface);
          _expectContrast('${preset.name}/${mode.name} goldText on goldTint', docColors.goldText, docColors.goldTint);
          _expectContrast('${preset.name}/${mode.name} gold on surface (UI icon)', docColors.gold, surface, minRatio: mode.isDark ? 3.0 : 1.75);
        });
      }
    }

    test('Dark mode neutral & warning chip text meets 4.5:1', () {
      final Color darkMuted = AppColors.darkTextMuted;
      _expectContrast(
        'dark muted on darkSurfaceSubdued',
        darkMuted,
        DocColors.dark.surfaceSubdued,
      );
      _expectContrast(
        'dark goldText on dark goldTint',
        DocColors.dark.goldText,
        DocColors.dark.goldTint,
      );
    });

    testWidgets(
      'Rendered StatusChip & DaysLeftChip foreground/background pass 4.5:1 in light and dark',
      (WidgetTester tester) async {
        for (final ThemeData theme in <ThemeData>[
          AppTheme.lightFor(AccentPresets.graphite),
          AppTheme.darkFor(AccentPresets.graphite, amoled: false),
          AppTheme.darkFor(AccentPresets.rose, amoled: true),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Wrap(
                  children: <Widget>[
                    for (final StatusChipVariant v in StatusChipVariant.values)
                      StatusChip(label: v.name, variant: v),
                    const DaysLeftChip(daysRemaining: 29),
                    const DaysLeftChip(daysRemaining: 2),
                  ],
                ),
              ),
            ),
          );

          for (final StatusChipVariant v in StatusChipVariant.values) {
            final Finder chipFinder = find.ancestor(
              of: find.text(v.name),
              matching: find.byType(Container),
            );
            final BoxDecoration dec =
                tester.widget<Container>(chipFinder.first).decoration!
                    as BoxDecoration;
            final Text txt = tester.widget<Text>(find.text(v.name));
            _expectContrast(
              'StatusChip(${v.name})',
              txt.style!.color!,
              dec.color!,
            );
          }

          for (final String label in <String>['29 days left', '2 days left']) {
            final Finder chipFinder = find.ancestor(
              of: find.text(label),
              matching: find.byType(Container),
            );
            final BoxDecoration dec =
                tester.widget<Container>(chipFinder.first).decoration!
                    as BoxDecoration;
            final Text txt = tester.widget<Text>(find.text(label));
            _expectContrast('DaysLeftChip($label)', txt.style!.color!, dec.color!);
          }
        }
      },
    );
  });
}
