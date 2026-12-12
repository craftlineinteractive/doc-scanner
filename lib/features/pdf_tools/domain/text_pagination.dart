import 'dart:math' as math;
import 'tool_limits.dart';

enum TextPdfFontSize { small, medium, large }

extension TextPdfFontSizeMeta on TextPdfFontSize {
  String get label {
    switch (this) {
      case TextPdfFontSize.small:
        return 'Small';
      case TextPdfFontSize.medium:
        return 'Medium';
      case TextPdfFontSize.large:
        return 'Large';
    }
  }

  int get charsPerPage {
    switch (this) {
      case TextPdfFontSize.small:
        return 3200;
      case TextPdfFontSize.medium:
        return 2400;
      case TextPdfFontSize.large:
        return 1700;
    }
  }
}

enum TextPdfPageSize { a4, letter }

extension TextPdfPageSizeMeta on TextPdfPageSize {
  String get label {
    switch (this) {
      case TextPdfPageSize.a4:
        return 'A4';
      case TextPdfPageSize.letter:
        return 'Letter';
    }
  }
}

String? validatePdfText(String text) {
  if (text.trim().isEmpty) return 'Enter some text';
  if (text.length > PdfToolLimits.maxTextChars) {
    return 'Text is too long (max 20000 characters)';
  }
  return null;
}

int estimateTextPages(int length, TextPdfFontSize size) {
  if (length <= 0) return 1;
  return math.max(1, (length / size.charsPerPage).ceil());
}

String stripControlCharacters(String input) {
  return input.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
}
