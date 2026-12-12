import 'package:flutter/material.dart';

/// Named ink colour entry used across signatures, annotations, and watermarks.
class AnnotationInk {
  const AnnotationInk({
    required this.key,
    required this.label,
    required this.color,
  });

  final String key;
  final String label;
  final Color color;
}

/// Paper-faithful ink colours that stay constant across light and dark app themes.
/// (Document ink prints onto paper, so palette colours remain fixed in dark mode.)
class AnnotationPalette {
  AnnotationPalette._();

  static const String inkKey = 'ink';
  static const String blueKey = 'blue';
  static const String redKey = 'red';
  static const String greenKey = 'green';
  static const String orangeKey = 'orange';
  static const String yellowKey = 'yellow';
  static const String greyKey = 'grey';

  // Fixed paper ink colors (exempt from dark-theme inversion; prints on white paper).
  static const Color ink = Color(0xFF1E2340);
  static const Color blue = Color(0xFF2563EB);
  static const Color red = Color(0xFFDC2626);
  static const Color green = Color(0xFF059669);
  static const Color orange = Color(0xFFEA580C);
  static const Color yellow = Color(0xFFFACC15);
  static const Color grey = Color(0xFF64748B);
  static const Color paperWhite = Color(0xFFFFFFFF);

  /// The 6 primary annotation inks (Ink, Blue, Red, Green, Orange, Yellow).
  static const List<AnnotationInk> standard = <AnnotationInk>[
    AnnotationInk(key: inkKey, label: 'Ink', color: ink),
    AnnotationInk(key: blueKey, label: 'Blue', color: blue),
    AnnotationInk(key: redKey, label: 'Red', color: red),
    AnnotationInk(key: greenKey, label: 'Green', color: green),
    AnnotationInk(key: orangeKey, label: 'Orange', color: orange),
    AnnotationInk(key: yellowKey, label: 'Yellow', color: yellow),
  ];

  /// The 3 ink colours offered in the signature pad (Ink, Blue, Red).
  static const List<AnnotationInk> signatureInks = <AnnotationInk>[
    AnnotationInk(key: inkKey, label: 'Ink', color: ink),
    AnnotationInk(key: blueKey, label: 'Blue', color: blue),
    AnnotationInk(key: redKey, label: 'Red', color: red),
  ];

  /// Watermark colour choices (the 6 annotation colours plus Grey).
  static const List<AnnotationInk> watermarkInks = <AnnotationInk>[
    ...standard,
    AnnotationInk(key: greyKey, label: 'Grey', color: grey),
  ];

  /// Maps a persisted [key] to its paper ink [Color].
  static Color colorForKey(String key) {
    return switch (key) {
      inkKey => ink,
      blueKey => blue,
      redKey => red,
      greenKey => green,
      orangeKey => orange,
      yellowKey => yellow,
      greyKey => grey,
      _ => ink,
    };
  }

  /// Human-readable semantic label for [key].
  static String labelForKey(String key) {
    return switch (key) {
      inkKey => 'Ink',
      blueKey => 'Blue',
      redKey => 'Red',
      greenKey => 'Green',
      orangeKey => 'Orange',
      yellowKey => 'Yellow',
      greyKey => 'Grey',
      _ => 'Ink',
    };
  }
}
