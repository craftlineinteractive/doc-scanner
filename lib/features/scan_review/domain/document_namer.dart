import 'package:characters/characters.dart';

import '../../../core/utils/name_validator.dart';
import '../../settings/domain/app_date_formatter.dart';

/// Name of a new document from the pattern in Settings, such as
/// "Doc Scanner {date} {time}".
String automaticDocumentName(
  String pattern,
  DateTime now,
  AppDateFormatter format,
) {
  final String filled = pattern
      .replaceAll('{date}', format.date(now))
      .replaceAll('{time}', format.time(now));
  return usableDocumentName(filled);
}

/// [raw] without the characters a name may not have, and not too long.
String usableDocumentName(String raw) {
  final String clean = raw
      .replaceAll('/', '-')
      .replaceAll(':', '.')
      .replaceAll(RegExp(r'[\\*?"<>|\x00-\x1F\x7F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final String short = _cut(clean, NameValidator.maxLength);
  return short.isEmpty ? 'Scan' : short;
}

/// [name], or "name (2)", "name (3)" and so on when it is taken.
String freeDocumentName(String name, Iterable<String> taken) {
  final Set<String> used = <String>{
    for (final String t in taken) normalizeNameKey(t),
  };
  if (!used.contains(normalizeNameKey(name))) return name;
  for (int i = 2; ; i++) {
    final String end = ' ($i)';
    final String next =
        '${_cut(name, NameValidator.maxLength - end.length)}$end';
    if (!used.contains(normalizeNameKey(next))) return next;
  }
}

/// Cuts by whole characters, so that no letter with marks is split.
String _cut(String text, int length) {
  if (text.length <= length) return text;
  final StringBuffer out = StringBuffer();
  for (final String c in text.characters) {
    if (out.length + c.length > length) break;
    out.write(c);
  }
  return out.toString().trim();
}
