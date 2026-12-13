import '../../settings/domain/email_rules.dart';

/// Feedback category options for Contact us.
enum FeedbackType {
  problem('Report a problem', '[Problem]'),
  feature('Suggest a feature', '[Feature]'),
  question('Ask a question', '[Question]'),
  other('Something else', '[Feedback]');

  const FeedbackType(this.label, this.subjectPrefix);

  final String label;
  final String subjectPrefix;
}

/// Validation result for feedback message text.
class FeedbackMessageValidation {
  const FeedbackMessageValidation({
    required this.isValid,
    required this.cleanedText,
    this.errorMessage,
  });

  final bool isValid;
  final String cleanedText;
  final String? errorMessage;
}

/// Device and app diagnostics attached only when the user opts in.
class DiagnosticsInfo {
  const DiagnosticsInfo({
    required this.appVersion,
    required this.build,
    required this.androidVersion,
    required this.deviceModel,
    required this.languageCode,
  });

  final String appVersion;
  final String build;
  final String androidVersion;
  final String deviceModel;
  final String languageCode;
}

/// Words that must never appear in [buildDiagnosticsLines] output.
const List<String> kDiagnosticsForbiddenWords = <String>[
  'path',
  'name',
  'email',
  'pin',
  'document',
  'folder',
  'tag',
];

final RegExp _controlCharsPattern = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');

/// Validates and strips control characters from feedback [text].
FeedbackMessageValidation validateFeedbackMessage(String text) {
  final String cleaned = text.replaceAll(_controlCharsPattern, '').trim();
  if (cleaned.length < 10) {
    return FeedbackMessageValidation(
      isValid: false,
      cleanedText: cleaned,
      errorMessage: 'Tell us a bit more (at least 10 characters)',
    );
  }
  if (cleaned.length > 1500) {
    return FeedbackMessageValidation(
      isValid: false,
      cleanedText: cleaned,
      errorMessage: 'Message is too long (max 1500 characters)',
    );
  }
  return FeedbackMessageValidation(isValid: true, cleanedText: cleaned);
}

/// Validates an optional reply email (empty is valid).
EmailValidationResult validateOptionalEmail(String value) {
  final String trimmed = value.trim();
  if (trimmed.isEmpty) {
    return const EmailValidationResult.valid('');
  }
  return validateEmail(trimmed);
}

/// Returns exactly five labelled diagnostic lines without user or file PII.
List<String> buildDiagnosticsLines(DiagnosticsInfo info) {
  return List<String>.unmodifiable(<String>[
    'App version: ${info.appVersion}',
    'Build: ${info.build}',
    'Android: ${info.androidVersion}',
    'Device: ${info.deviceModel}',
    'Language: ${info.languageCode}',
  ]);
}

/// Builds a `mailto:` URI with percent-encoded subject & body (`%20` spaces)
/// and guarantees the encoded body stays under 1900 characters.
Uri buildFeedbackMailto({
  required String to,
  required FeedbackType type,
  required String message,
  String? contactEmail,
  List<String>? diagnosticsLines,
}) {
  final String subject = '${type.subjectPrefix} Doc Scanner feedback';
  final String cleanMessage = validateFeedbackMessage(message).cleanedText;
  final String cleanEmail = (contactEmail ?? '').trim();

  final String suffix = _buildBodySuffix(
    contactEmail: cleanEmail,
    diagnosticsLines: diagnosticsLines,
  );

  String body = suffix.isEmpty ? cleanMessage : '$cleanMessage$suffix';
  if (Uri.encodeComponent(body).length >= 1900) {
    body = _fitEncodedBody(cleanMessage, suffix, maxEncodedLen: 1899);
  }

  final String encodedSubject = Uri.encodeComponent(subject);
  final String encodedBody = Uri.encodeComponent(body);
  return Uri.parse('mailto:$to?subject=$encodedSubject&body=$encodedBody');
}

String _buildBodySuffix({
  required String contactEmail,
  List<String>? diagnosticsLines,
}) {
  final StringBuffer buffer = StringBuffer();
  if (contactEmail.isNotEmpty) {
    buffer.write('\n\nContact: $contactEmail');
  }
  if (diagnosticsLines != null && diagnosticsLines.isNotEmpty) {
    buffer.write('\n\n---\n${diagnosticsLines.join('\n')}');
  }
  return buffer.toString();
}

String _fitEncodedBody(
  String message,
  String suffix, {
  required int maxEncodedLen,
}) {
  final List<int> runes = message.runes.toList();
  int low = 0;
  int high = runes.length;
  while (low < high) {
    final int mid = (low + high + 1) >> 1;
    final String candidate = '${String.fromCharCodes(runes, 0, mid)}$suffix';
    if (Uri.encodeComponent(candidate).length <= maxEncodedLen) {
      low = mid;
    } else {
      high = mid - 1;
    }
  }
  final String trimmedMessage = String.fromCharCodes(runes, 0, low);
  final String combined = '$trimmedMessage$suffix';
  if (Uri.encodeComponent(combined).length <= maxEncodedLen) {
    return combined;
  }
  return Uri.encodeComponent(suffix).length <= maxEncodedLen ? suffix : '';
}
