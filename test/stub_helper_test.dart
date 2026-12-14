import 'dart:io';
import 'package:docscanner/core/stubs/stub_action.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no raw "coming later" or "not available in the UI preview" literals outside stubs/dev', () {
    final Directory libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final List<String> violations = <String>[];
    final Set<StubKind> usedKinds = <StubKind>{};

    final RegExp forbidden = RegExp(
      r'coming later|not available in the UI preview',
      caseSensitive: false,
    );
    final RegExp kindUse = RegExp(r'StubKind\.([a-zA-Z0-9_]+)');

    for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final String norm = entity.path.replaceAll('\\', '/');
      final String content = entity.readAsStringSync();

      for (final RegExpMatch m in kindUse.allMatches(content)) {
        final String? name = m.group(1);
        for (final StubKind k in StubKind.values) {
          if (k.name == name) usedKinds.add(k);
        }
      }

      if (norm.contains('/core/stubs/') || norm.contains('/dev/')) {
        continue;
      }

      final List<String> lines = content.split('\n');
      for (int i = 0; i < lines.length; i++) {
        if (forbidden.hasMatch(lines[i])) {
          violations.add('$norm:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Use showStubNotice instead of raw stub strings:\n${violations.join('\n')}',
    );

    for (final StubKind kind in StubKind.values) {
      final bool accountedFor =
          usedKinds.contains(kind) || kReservedStubKinds.contains(kind);
      expect(
        accountedFor,
        isTrue,
        reason: '$kind must be used in lib/ or listed in kReservedStubKinds',
      );
    }
  });
}
