import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Demo marker strings that must only reside inside `lib/dev/fixtures/`
/// (and never leak into production feature code or non-fixture dev files).
const List<String> kDummyMarkers = <String>[
  'demo1234',
  'Client Files',
  'Property Docs',
  'Personal IDs',
  'Old Client Files',
  'Annual_Report_2026_Q3',
  'Rent_Agreement_2026',
  'Tax_Filing_FY25_Receipt',
  'Bank_Statement_Oct',
  'Project_Proposal',
  'Passport_Copy',
];

void main() {
  test('no demo marker strings appear in lib/ outside lib/dev/fixtures/', () {
    final List<String> violations = <String>[];
    final List<File> dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();

    for (final File file in dartFiles) {
      final String normalized = file.path.replaceAll('\\', '/');
      if (normalized.startsWith('lib/dev/fixtures/')) {
        continue;
      }
      final List<String> lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String line = lines[i];
        for (final String marker in kDummyMarkers) {
          if (line.contains(marker)) {
            violations.add('$normalized:${i + 1} matches "$marker": ${line.trim()}');
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Demo markers leaked outside lib/dev/fixtures/:\n${violations.join('\n')}',
    );
  });

  test('no personal-looking identity markers appear anywhere in lib/', () {
    // Character-code encoded so this guard file itself holds zero personal text.
    final List<String> personalMarkers = <String>[
      String.fromCharCodes(<int>[112, 114, 105, 110, 99, 101]),
      String.fromCharCodes(<int>[112, 97, 116, 101, 108]),
      String.fromCharCodes(<int>[115, 117, 110, 105, 108, 107, 117, 109, 97, 114]),
      String.fromCharCodes(<int>[107, 117, 110, 106, 98, 104, 97, 105]),
      String.fromCharCodes(<int>[112, 114, 97, 118, 105, 110, 97, 98, 101, 110]),
      String.fromCharCodes(<int>[97, 97, 114, 97, 118]),
      String.fromCharCodes(<int>[112, 114, 105, 121, 97]),
      String.fromCharCodes(<int>[57, 56, 50, 48, 49, 32, 53, 53, 52, 49, 48]),
    ];

    final List<String> violations = <String>[];
    final List<File> dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();

    for (final File file in dartFiles) {
      final String normalized = file.path.replaceAll('\\', '/');
      final List<String> lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final String lower = lines[i].toLowerCase();
        for (final String marker in personalMarkers) {
          if (lower.contains(marker)) {
            violations.add('$normalized:${i + 1} matches personal marker');
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Personal identity markers found in lib/:\n${violations.join('\n')}',
    );
  });
}
