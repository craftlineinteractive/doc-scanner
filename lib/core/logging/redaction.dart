/// Log message and field redaction utilities.
///
/// PRIVACY RULE: Never log document names, folder names, tags, saved emails,
/// the signed-in email, PINs, file paths, or text from documents.
/// Every message and every [String] field value passed to [AppLogger] runs
/// through [redact] before storage or output.
library;

final RegExp _doubleQuotedPattern = RegExp(r'"([^"\r\n]*)"');
final RegExp _singleQuotedPattern = RegExp(r"'([^'\r\n]*)'");
final RegExp _fileUriPattern = RegExp(r'''file://[^\r\n"'\]\)]+''', caseSensitive: false);
final RegExp _windowsPathPattern = RegExp(r'''\b[A-Za-z]:\\[^\r\n"'\]\)]*''');
final RegExp _posixPathPattern = RegExp(
  r'''/(?:storage|sdcard|data|mnt|system|vendor|proc|var|tmp|Users|home|private|Volumes|etc|usr|opt)(?:/[^\r\n"'\]\)]*)?''',
);
final RegExp _pinPasswordPattern = RegExp(
  r'''\b(pin|password|passcode|pwd)(\s*[:=]\s*)(?!\[SECRET\])(?:"[^"\r\n]*"|'[^'\r\n]*'|[^\s,;\)\]]+)''',
  caseSensitive: false,
);
final RegExp _bearerPattern = RegExp(
  r'\bBearer\s+(?!\[TOKEN\])[A-Za-z0-9\-._~+/]+=*',
  caseSensitive: false,
);
final RegExp _jwtPattern = RegExp(
  r'\beyJ[A-Za-z0-9_-]*\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b',
);
final RegExp _emailPattern = RegExp(
  r'\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}\b',
);
final RegExp _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _phoneCandidatePattern = RegExp(
  r'(?<!\w)(?:\+?\d[\d\s\-().]{4,}\d|\d{6,})(?!\w)',
);

/// Redacts sensitive data from [input] in an idempotent manner.
///
/// Redacts:
/// - Quoted segments containing path separators (`/` or `\`) of any length, or
///   quoted strings longer than 40 characters
/// - `file://` URIs, Windows paths, and Android/POSIX paths (including spaces,
///   stopping at end of line, closing quote, or closing bracket)
/// - `pin` / `password` / `passcode` / `pwd` key-value assignments
/// - Bearer tokens and JWT-like strings
/// - Email addresses and phone-like sequences of 6+ digits
String redact(String input) {
  if (input.isEmpty) return input;

  String out = input;

  String redactQuoted(Match m, String quoteChar) {
    final String inner = m.group(1) ?? '';
    if (inner == '[REDACTED]' || inner == '[PATH]') {
      return '$quoteChar$inner$quoteChar';
    }
    if (inner.contains('/') || inner.contains(r'\')) {
      return '$quoteChar[PATH]$quoteChar';
    }
    if (inner.length > 40) {
      return '$quoteChar[REDACTED]$quoteChar';
    }
    return m.group(0)!;
  }

  out = out.replaceAllMapped(_doubleQuotedPattern, (Match m) => redactQuoted(m, '"'));
  out = out.replaceAllMapped(_singleQuotedPattern, (Match m) => redactQuoted(m, "'"));
  out = out.replaceAll(_fileUriPattern, '[PATH]');
  out = out.replaceAll(_windowsPathPattern, '[PATH]');
  out = out.replaceAll(_posixPathPattern, '[PATH]');
  out = out.replaceAllMapped(
    _pinPasswordPattern,
    (Match m) => '${m.group(1)}${m.group(2)}[SECRET]',
  );
  out = out.replaceAll(_bearerPattern, 'Bearer [TOKEN]');
  out = out.replaceAll(_jwtPattern, '[TOKEN]');
  out = out.replaceAll(_emailPattern, '[EMAIL]');
  out = out.replaceAllMapped(_phoneCandidatePattern, (Match m) {
    final String matched = m.group(0)!;
    if (_isoDatePattern.hasMatch(matched)) {
      return matched;
    }
    final int digits = matched.replaceAll(RegExp(r'\D'), '').length;
    if (digits < 6) return matched;
    return '[PHONE]';
  });

  return out;
}

/// Redacts only [String] values in [fields]; [num] and [bool] values pass through.
Map<String, Object?> redactFields(Map<String, Object?> fields) {
  if (fields.isEmpty) return const <String, Object?>{};
  final Map<String, Object?> clean = <String, Object?>{};
  for (final MapEntry<String, Object?> entry in fields.entries) {
    final Object? value = entry.value;
    if (value == null || value is num || value is bool) {
      clean[entry.key] = value;
    } else if (value is String) {
      clean[entry.key] = redact(value);
    } else {
      clean[entry.key] = redact(value.toString());
    }
  }
  return Map<String, Object?>.unmodifiable(clean);
}
