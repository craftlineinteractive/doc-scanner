/// Scope for duplicate-name checking.
enum NameValidationScope { folder, document }

/// Typed result from validating a folder or document name.
class NameValidationResult {
  const NameValidationResult._({
    required this.isValid,
    required this.trimmed,
    this.errorMessage,
  });

  const NameValidationResult.valid(String trimmed)
    : this._(isValid: true, trimmed: trimmed);

  const NameValidationResult.invalid({
    required String trimmed,
    required String errorMessage,
  }) : this._(isValid: false, trimmed: trimmed, errorMessage: errorMessage);

  final bool isValid;
  final String trimmed;
  final String? errorMessage;
}

/// Normalizes user-entered folder/document/tag names for case-insensitive lookup.
///
/// Trims surrounding whitespace and folds ASCII/Dart lowercase. Canonical
/// Unicode normalization (NFC/NFD) and internal whitespace collapsing are not
/// applied in v1.
String normalizeNameKey(String raw) => raw.trim().toLowerCase();

/// Pure Dart validator for folder and document names.
class NameValidator {
  NameValidator._();

  static const int maxLength = 40;
  static final RegExp _forbiddenPattern = RegExp(r'[\\/:*?"<>|]');

  static NameValidationResult validateFolderName(
    String raw, {
    Iterable<String> existingNames = const <String>[],
    String? excludeName,
  }) {
    return validate(
      raw,
      scope: NameValidationScope.folder,
      existingNames: existingNames,
      excludeName: excludeName,
    );
  }

  static NameValidationResult validateDocumentName(
    String raw, {
    Iterable<String> existingNames = const <String>[],
    String? excludeName,
  }) {
    return validate(
      raw,
      scope: NameValidationScope.document,
      existingNames: existingNames,
      excludeName: excludeName,
    );
  }

  static NameValidationResult validate(
    String raw, {
    required NameValidationScope scope,
    Iterable<String> existingNames = const <String>[],
    String? excludeName,
  }) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: 'Enter a name',
      );
    }

    if (trimmed.length > maxLength) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: 'Name is too long (max $maxLength characters)',
      );
    }

    if (_forbiddenPattern.hasMatch(trimmed)) {
      return NameValidationResult.invalid(
        trimmed: trimmed,
        errorMessage: 'Name can\'t contain / \\ : * ? " < > |',
      );
    }

    final String lower = normalizeNameKey(trimmed);
    final String? excludedLower =
        excludeName == null ? null : normalizeNameKey(excludeName);
    if (excludedLower != lower) {
      final bool duplicate = existingNames.any(
        (String name) => normalizeNameKey(name) == lower,
      );
      if (duplicate) {
        return NameValidationResult.invalid(
          trimmed: trimmed,
          errorMessage: scope == NameValidationScope.folder
              ? 'A folder with this name already exists'
              : 'A document with this name already exists in this folder',
        );
      }
    }

    return NameValidationResult.valid(trimmed);
  }
}
