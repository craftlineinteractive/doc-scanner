import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Builds a list of [TextSpan]s highlighting every case-insensitive occurrence
/// of [query] inside [text].
List<TextSpan> buildHighlightedSpans({
  required String text,
  required String query,
  required TextStyle baseStyle,
  required TextStyle highlightStyle,
}) {
  final String normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty) {
    return <TextSpan>[TextSpan(text: text, style: baseStyle)];
  }

  final String lowerText = text.toLowerCase();
  final List<TextSpan> spans = <TextSpan>[];
  int start = 0;

  while (start < text.length) {
    final int index = lowerText.indexOf(normalizedQuery, start);
    if (index == -1) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
      break;
    }

    if (index > start) {
      spans.add(TextSpan(text: text.substring(start, index), style: baseStyle));
    }

    final int end = index + normalizedQuery.length;
    spans.add(
      TextSpan(text: text.substring(index, end), style: highlightStyle),
    );
    start = end;
  }

  return spans;
}

/// Renders [text] with matched [query] tokens highlighted using either inline
/// primary foreground accent or background highlight pills.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    super.key,
    required this.text,
    required this.query,
    required this.baseStyle,
    this.highlightStyle,
    this.maxLines,
    this.overflow = TextOverflow.clip,
  });

  final String text;
  final String query;
  final TextStyle baseStyle;
  final TextStyle? highlightStyle;
  final int? maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).brightness == Brightness.dark
        ? AppColors.cameraAccentLight
        : AppColors.primary;
    final TextStyle effectiveHighlight =
        highlightStyle ??
        baseStyle.copyWith(color: accent, fontWeight: FontWeight.w700);

    return Text.rich(
      TextSpan(
        children: buildHighlightedSpans(
          text: text,
          query: query,
          baseStyle: baseStyle,
          highlightStyle: effectiveHighlight,
        ),
      ),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
