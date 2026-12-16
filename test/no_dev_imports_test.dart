import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no non-dev file imports lib/dev (except explicitly allowed entry/router wiring)', () {
    const Set<String> allowedFiles = <String>{
      'lib/main.dart',
      'lib/app/app_router.dart',
      'lib/app/m19_routes.dart',
      'lib/app/m20_routes.dart',
    };

    final RegExp devImportPattern = RegExp(
      r'''import\s+['"](?:package:docscanner/dev/|(?:\.\./)*dev/|dev/)''',
    );

    final List<String> violations = <String>[];
    final List<File> dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))
        .toList();

    for (final File file in dartFiles) {
      final String normalized = file.path.replaceAll('\\', '/');
      if (normalized.startsWith('lib/dev/') || allowedFiles.contains(normalized)) {
        continue;
      }
      final List<String> lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        if (devImportPattern.hasMatch(lines[i])) {
          violations.add('$normalized:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Unexpected imports from lib/dev outside allowlisted entry points:\n${violations.join('\n')}',
    );
  });

  test('release entry app.dart does not reference lib/dev or demo fixtures', () {
    final String appSrc = File('lib/app/app.dart').readAsStringSync();
    expect(appSrc.contains('dev/'), isFalse);
    expect(appSrc.contains('demoOverrides'), isFalse);
    expect(appSrc.contains('DemoRootScope'), isFalse);
  });
}
