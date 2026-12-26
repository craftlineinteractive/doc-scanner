import 'package:docscanner/app/bootstrap.dart';
import 'package:docscanner/core/theme/app_typography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'support/font_test_helper.dart';

void main() {
  testWidgets('opt-in test loads real bundled Inter TTFs and OFL license offline', (
    WidgetTester tester,
  ) async {
    final origFlutterOnError = FlutterError.onError;
    final origPlatformOnError = PlatformDispatcher.instance.onError;
    final ErrorWidgetBuilder origErrorBuilder = ErrorWidget.builder;
    enableRealBundledFontsForTest();

    try {
      await tester.runAsync(() async {
        await bootstrap(AppEnvironment.dev);
      });
      expect(GoogleFonts.config.allowRuntimeFetching, isFalse);

      // Verify LicenseRegistry emits our bundled Inter OFL entry.
      final LicenseEntry interLicense =
          (await tester.runAsync(
            () => LicenseRegistry.licenses
                .firstWhere(
                  (LicenseEntry e) => e.packages.contains('google_fonts'),
                )
                .timeout(const Duration(seconds: 30)),
          ))!;
      expect(
        interLicense.paragraphs.any(
          (LicenseParagraph p) => p.text.contains('The Inter Project Authors'),
        ),
        isTrue,
      );

      // Pump widget inside runAsync/real async font load so GoogleFonts loads
      // fresh TextStyles for Inter w400/w500/w600/w700 from bundled TTFs.
      const String sample = 'HelloWorld';
      late TextStyle regularStyle;
      await tester.runAsync(() async {
        regularStyle = GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
        );
        GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500);
        GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600);
        GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700);
        await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 30));
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Text(sample, style: regularStyle),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(AppTypography.bodyMd.fontFamily, isNotNull);

      final Size interSize = tester.getSize(find.text(sample));
      // Real proportional Inter is narrower than 140px Ahem (10 * 14px).
      expect(interSize.width, lessThan(140.0));
      expect(interSize.width, greaterThan(40.0));
    } finally {
      FlutterError.onError = origFlutterOnError;
      PlatformDispatcher.instance.onError = origPlatformOnError;
      ErrorWidget.builder = origErrorBuilder;
      enableAhemFontForTests();
    }
  });
}
