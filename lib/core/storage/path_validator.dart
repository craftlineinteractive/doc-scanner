/// Maximum allowed length of a vault-relative POSIX path.
const int kMaxVaultRelPathLength = 240;

/// Maximum allowed length of a single segment in a vault-relative path.
const int kMaxVaultSegmentLength = 100;

/// Typed result from [validateRelPath].
sealed class PathValidationResult {
  const PathValidationResult();

  const factory PathValidationResult.ok(String relPath) = PathValidationOk;
  const factory PathValidationResult.invalid(String reason) =
      PathValidationInvalid;

  bool get isValid => this is PathValidationOk;
}

final class PathValidationOk extends PathValidationResult {
  const PathValidationOk(this.relPath);
  final String relPath;
}

final class PathValidationInvalid extends PathValidationResult {
  const PathValidationInvalid(this.reason);
  final String reason;
}

final RegExp _driveLetterPattern = RegExp(r'^[A-Za-z]:');
final RegExp _percentEncodedPattern = RegExp(
  r'%(?:2e|2f|5c|00|25)',
  caseSensitive: false,
);

/// Unicode characters visually mimicking slashes or dots that could hide
/// traversal or confuse cross-platform parsers.
const Set<int> _unicodeLookalikeCodeUnits = <int>{
  0xFF0F, // Fullwidth solidus ／
  0xFF3C, // Fullwidth reverse solidus ＼
  0x2044, // Fraction slash ⁄
  0x2215, // Division slash ∕
  0x29F5, // Reverse solidus operator ⧵
  0x29F8, // Big solidus
  0x29F9, // Big reverse solidus
  0x2024, // One dot leader ․
  0x2025, // Two dot leader ‥
  0x2026, // Horizontal ellipsis …
  0xFE52, // Small full stop ﹒
  0xFF0E, // Fullwidth full stop ．
  0x3002, // Ideographic full stop 。
};

/// Validates a vault-relative POSIX path without touching `dart:io`.
///
/// Rejects empty strings, `> 240` chars, backslashes, leading/trailing slashes,
/// drive letters, `.` / `..` segments, empty `//` segments, control chars,
/// percent-encoded traversal, Unicode lookalikes, trailing space/dot in a
/// segment, and segments over `100` chars.
PathValidationResult validateRelPath(String raw) {
  if (raw.isEmpty) {
    return const PathValidationResult.invalid('Path must not be empty');
  }
  if (raw.length > kMaxVaultRelPathLength) {
    return const PathValidationResult.invalid('Path exceeds 240 characters');
  }
  if (raw.contains(r'\')) {
    return const PathValidationResult.invalid('Backslashes are not allowed');
  }
  if (raw.startsWith('/')) {
    return const PathValidationResult.invalid('Leading slash is not allowed');
  }
  if (raw.endsWith('/')) {
    return const PathValidationResult.invalid('Trailing slash is not allowed');
  }
  if (_driveLetterPattern.hasMatch(raw)) {
    return const PathValidationResult.invalid('Drive letters are not allowed');
  }

  for (int i = 0; i < raw.length; i++) {
    final int code = raw.codeUnitAt(i);
    if (code < 0x20 || code == 0x7F) {
      return const PathValidationResult.invalid(
        'Control characters are not allowed',
      );
    }
    if (_unicodeLookalikeCodeUnits.contains(code)) {
      return const PathValidationResult.invalid(
        'Unicode separator lookalikes are not allowed',
      );
    }
  }

  if (_percentEncodedPattern.hasMatch(raw)) {
    return const PathValidationResult.invalid(
      'Percent-encoded path characters are not allowed',
    );
  }

  final List<String> segments = raw.split('/');
  for (final String seg in segments) {
    if (seg.isEmpty) {
      return const PathValidationResult.invalid('Empty path segments are invalid');
    }
    if (seg.length > kMaxVaultSegmentLength) {
      return const PathValidationResult.invalid(
        'Path segment exceeds 100 characters',
      );
    }
    if (seg == '.' || seg == '..') {
      return const PathValidationResult.invalid('Dot segments are not allowed');
    }
    if (seg.endsWith(' ') || seg.endsWith('.')) {
      return const PathValidationResult.invalid(
        'Trailing space or dot in segment is not allowed',
      );
    }
  }

  return PathValidationResult.ok(raw);
}
