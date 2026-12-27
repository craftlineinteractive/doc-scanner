/// How a flat page is made again from its untouched original, besides its
/// quarter turns and its filter.
class PageEdits {
  const PageEdits({
    this.corners,
    this.shapeKey,
    this.degrees,
    this.isFlipped = false,
    this.filterStrength = 1,
  });

  /// Nothing was changed.
  static const PageEdits none = PageEdits();

  /// Top left, top right, bottom right, bottom left as fractions of the
  /// upright photo; `null` is the whole photo.
  final List<({double x, double y})>? corners;

  /// Chosen page shape, or `null` for the shape that was measured.
  final String? shapeKey;

  /// Small clockwise turn of the content; `null` when it was never decided.
  final double? degrees;
  final bool isFlipped;

  /// 0 for no effect of the filter, 1 for the full effect.
  final double filterStrength;

  /// [corners] as eight numbers for the database.
  String? get cornersText => corners == null
      ? null
      : <String>[
          for (final ({double x, double y}) p in corners!) ...<String>[
            p.x.toStringAsFixed(6),
            p.y.toStringAsFixed(6),
          ],
        ].join(' ');

  /// Reads [cornersText]; anything unusable counts as the whole photo.
  static List<({double x, double y})>? parseCorners(String? text) {
    if (text == null) return null;
    final List<double?> n = text.split(' ').map(double.tryParse).toList();
    if (n.length != 8 ||
        n.any((double? v) => v == null || !v.isFinite || v < -1 || v > 2)) {
      return null;
    }
    return <({double x, double y})>[
      for (int i = 0; i < 8; i += 2) (x: n[i]!, y: n[i + 1]!),
    ];
  }
}
