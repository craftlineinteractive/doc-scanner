import '../../../core/utils/name_validator.dart';

/// Pure Dart validator for export base file names (excluding read-only extension).
class FileNameValidator {
  FileNameValidator._();

  static const int maxLength = 80;
  static final RegExp _forbiddenPattern = RegExp(r'[\\/:*?"<>|]');

  static NameValidationResult validate(String raw) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const NameValidationResult.invalid(
        trimmed: '',
        errorMessage: 'Enter a file name',
      );
    }

    if (trimmed.length > maxLength) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: 'File name is too long (max $maxLength characters)',
      );
    }

    if (trimmed.startsWith('.')) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: "File name can't start with a dot",
      );
    }

    if (_forbiddenPattern.hasMatch(trimmed)) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: 'Name can\'t contain / \\ : * ? " < > |',
      );
    }

    return NameValidationResult.valid(trimmed);
  }

  /// Replaces unsupported filename characters cleanly when seeding from a document title.
  static String sanitizeInitial(String title) {
    String cleaned = title.trim().replaceAll(RegExp(r'\s+'), '_');
    cleaned = cleaned.replaceAll(_forbiddenPattern, '_');
    cleaned = cleaned.replaceFirst(RegExp(r'^\.+'), '');
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }
    return cleaned.isEmpty ? 'Exported_Document' : cleaned;
  }
}
