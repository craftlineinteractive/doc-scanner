import 'dart:math';

/// Generates 128-bit cryptographically random lowercase hexadecimal IDs (32 chars).
///
/// Inject a seeded [Random] in tests when deterministic identifiers are needed.
class IdGenerator {
  IdGenerator([Random? random]) : _random = random ?? Random.secure();

  final Random _random;

  static const String _hexDigits = '0123456789abcdef';

  /// Returns a 32-character lowercase hex identifier from 128 random bits.
  String nextId() {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < 16; i++) {
      final int byte = _random.nextInt(256);
      buffer
        ..write(_hexDigits[(byte >> 4) & 0xF])
        ..write(_hexDigits[byte & 0xF]);
    }
    return buffer.toString();
  }
}
