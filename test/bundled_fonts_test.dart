import 'dart:io';
import 'package:docscanner/core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bundled Inter TTF files, OFL.txt, README.txt and pubspec declaration exist', () {
    const List<String> requiredFiles = <String>[
      'assets/google_fonts/Inter-Regular.ttf',
      'assets/google_fonts/Inter-Medium.ttf',
      'assets/google_fonts/Inter-SemiBold.ttf',
      'assets/google_fonts/Inter-Bold.ttf',
      'assets/google_fonts/OFL.txt',
      'assets/google_fonts/README.txt',
    ];
    for (final String path in requiredFiles) {
      expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      expect(File(path).lengthSync(), greaterThan(0));
    }

    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/google_fonts/'));
  });

  test('lib/ uses GoogleFonts only for Inter weights 400, 500, 600 and 700', () {
    final RegExp fontCallPattern = RegExp(r'GoogleFonts\.([a-zA-Z0-9_]+)\s*\(');
    final RegExp weightPattern = RegExp(r'fontWeight:\s*FontWeight\.(w\d{3}|normal|bold)');
    const Set<String> allowedWeights = <String>{'w400', 'w500', 'w600', 'w700'};

    final List<String> violations = <String>[];
    for (final File file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final String content = file.readAsStringSync();
      for (final RegExpMatch match in fontCallPattern.allMatches(content)) {
        final String method = match.group(1)!;
        if (method != 'inter') {
          violations.add('${file.path}: unsupported GoogleFonts.$method()');
          continue;
        }
        final int sliceEnd = (match.end + 250).clamp(0, content.length);
        final String snippet = content.substring(match.end, sliceEnd);
        final RegExpMatch? weightMatch = weightPattern.firstMatch(snippet);
        if (weightMatch != null &&
            !allowedWeights.contains(weightMatch.group(1))) {
          violations.add(
            '${file.path}: disallowed Inter weight FontWeight.${weightMatch.group(1)}',
          );
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'GoogleFonts violations in lib/:\n${violations.join('\n')}',
    );
  });

  testWidgets('standard tests render with Ahem font width (fontSize * chars)', (
    WidgetTester tester,
  ) async {
    const String sample = 'HelloWorld'; // 10 chars * 14px = 140.0px in Ahem
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(sample, style: AppTypography.bodyMd),
          ),
        ),
      ),
    );
    await tester.pump();

    final Size size = tester.getSize(find.text(sample));
    expect(size.width, 140.0);
  });
}
