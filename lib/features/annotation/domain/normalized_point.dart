/// A point in normalized page coordinates `[0.0 .. 1.0]`, independent of screen size.
class NormalizedPoint {
  const NormalizedPoint(this.x, this.y);

  /// Horizontal fraction of page width (`0.0` left edge to `1.0` right edge).
  final double x;

  /// Vertical fraction of page height (`0.0` top edge to `1.0` bottom edge).
  final double y;

  /// Returns a copy clamped within the normalized page `[0.0 .. 1.0]` bounds.
  NormalizedPoint clamp() {
    return NormalizedPoint(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }

  /// Returns a translated point shifted by [dx] and [dy].
  NormalizedPoint translate(double dx, double dy) {
    return NormalizedPoint(x + dx, y + dy);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NormalizedPoint &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'NormalizedPoint($x, $y)';
}

/// An axis-aligned rectangle in normalized page coordinates `[0.0 .. 1.0]`.
class NormalizedRect {
  const NormalizedRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  NormalizedPoint get center =>
      NormalizedPoint(left + width * 0.5, top + height * 0.5);

  /// Returns true if [p] lies inside this rect expanded by [margin].
  bool contains(NormalizedPoint p, {double margin = 0.0}) {
    return p.x >= left - margin &&
        p.x <= right + margin &&
        p.y >= top - margin &&
        p.y <= bottom + margin;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NormalizedRect &&
          runtimeType == other.runtimeType &&
          left == other.left &&
          top == other.top &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode => Object.hash(left, top, width, height);
}
