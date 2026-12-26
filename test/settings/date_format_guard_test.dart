import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Files that may read date parts, with the reason.
const Map<String, String> _allowed = <String, String>{
  'lib/features/settings/domain/app_date_formatter.dart': 'the formatter',
  'lib/features/local_backup/domain/local_backup_rules.dart':
      'fixed file name, not a shown date',
  'lib/features/search/domain/search_engine.dart': 'compares days for a filter',
  'lib/app/app.dart': 'notices a new day on resume',
};

final RegExp _dateText = RegExp(
  r'''\.(?:day|month|year|hour|minute|weekday)\b(?!\s*:)'''
  r'''|['"](?:Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Oct|Nov|Dec)['"]'''
  r'''|\btoIso8601String\(|\bDateFormat\(|package:intl/'''
  r'''|\b(?:days|weeks) ago\b|\bshowDatePicker\(''',
);

bool _isCommentLine(String line) => line.trimLeft().startsWith('//');

List<String> _violations(String path, String source) => <String>[
  for (final (int i, String line) in source.split('\n').indexed)
    if (!_isCommentLine(line) && _dateText.hasMatch(line))
      '$path:${i + 1}: ${line.trim()}',
];

void main() {
  test('only the shared formatter turns dates into text', () {
    final List<String> found = <String>[];
    final Set<String> used = <String>{};
    for (final File file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final String path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') ||
          path.endsWith('.g.dart') ||
          path.startsWith('lib/dev/')) {
        continue;
      }
      final List<String> here = _violations(path, file.readAsStringSync());
      if (here.isEmpty) continue;
      if (_allowed.containsKey(path)) {
        used.add(path);
      } else if (path != 'lib/features/trash/domain/trash_labels.dart') {
        found.addAll(here);
      } else {
        // Trash ages are relative only.
        found.addAll(here.where((String l) => !l.contains('days ago')));
      }
    }
    expect(found, isEmpty, reason: 'Use appDateFormatterProvider instead.');
    expect(used, _allowed.keys.toSet(), reason: 'Remove unused exceptions.');
  });

  test('the check notices a screen formatting a date itself', () {
    for (final String line in <String>[
      r"Text('${doc.modifiedAt.day}/${doc.modifiedAt.month}')",
      "const months = <String>['Jan', 'Feb'];",
      'doc.modifiedAt.toIso8601String()',
      r"'$n days ago'",
    ]) {
      expect(_violations('x.dart', line), hasLength(1), reason: line);
    }
  });
}
