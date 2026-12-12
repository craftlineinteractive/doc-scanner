import 'dart:math' as math;
import 'normalized_point.dart';

/// Drawing tools for stroke-based annotations.
enum StrokeTool { pen, highlighter, whiteout }

/// Geometric shapes supported by the shapes tool.
enum ShapeKind { rectangle, ellipse, line, arrow }

/// Base sealed annotation entity stored in normalized `[0 .. 1]` page coordinates.
sealed class Annotation {
  const Annotation({required this.id});

  final String id;

  /// Normalized bounding box on a page with width/height [pageAspect].
  NormalizedRect bounds(double pageAspect);

  /// Returns a translated copy shifted by normalized `(dx, dy)` within page bounds.
  Annotation translated(double dx, double dy);
}

/// Freehand stroke drawn with Pen, Highlighter, or Whiteout.
class StrokeAnnotation extends Annotation {
  const StrokeAnnotation({
    required super.id,
    required this.tool,
    required this.colorKey,
    required this.widthNorm,
    required this.points,
  });

  final StrokeTool tool;
  final String colorKey;

  /// Stroke width as a fraction of page width.
  final double widthNorm;
  final List<NormalizedPoint> points;

  @override
  NormalizedRect bounds(double pageAspect) {
    if (points.isEmpty) {
      return const NormalizedRect(left: 0, top: 0, width: 0, height: 0);
    }
    double minX = points.first.x;
    double maxX = points.first.x;
    double minY = points.first.y;
    double maxY = points.first.y;
    for (final NormalizedPoint p in points) {
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.y > maxY) maxY = p.y;
    }
    final double padX = widthNorm * 0.5;
    final double padY = widthNorm * 0.5 * pageAspect;
    final double left = (minX - padX).clamp(0.0, 1.0);
    final double top = (minY - padY).clamp(0.0, 1.0);
    final double right = (maxX + padX).clamp(0.0, 1.0);
    final double bottom = (maxY + padY).clamp(0.0, 1.0);
    return NormalizedRect(
      left: left,
      top: top,
      width: math.max(0.02, right - left),
      height: math.max(0.02, bottom - top),
    );
  }

  @override
  StrokeAnnotation translated(double dx, double dy) {
    return StrokeAnnotation(
      id: id,
      tool: tool,
      colorKey: colorKey,
      widthNorm: widthNorm,
      points: <NormalizedPoint>[
        for (final NormalizedPoint p in points) p.translate(dx, dy).clamp(),
      ],
    );
  }
}

/// Multi-line text annotation centered at [center] and wrapped to [maxWidthNorm].
class TextAnnotation extends Annotation {
  const TextAnnotation({
    required super.id,
    required this.text,
    required this.colorKey,
    required this.sizeNorm,
    required this.center,
    this.maxWidthNorm = 0.60,
  });

  static const int maxLength = 200;

  final String text;
  final String colorKey;

  /// Font height as a fraction of page width.
  final double sizeNorm;
  final NormalizedPoint center;
  final double maxWidthNorm;

  TextAnnotation copyWith({
    String? text,
    String? colorKey,
    double? sizeNorm,
    NormalizedPoint? center,
    double? maxWidthNorm,
  }) {
    return TextAnnotation(
      id: id,
      text: text ?? this.text,
      colorKey: colorKey ?? this.colorKey,
      sizeNorm: sizeNorm ?? this.sizeNorm,
      center: center ?? this.center,
      maxWidthNorm: maxWidthNorm ?? this.maxWidthNorm,
    );
  }

  @override
  NormalizedRect bounds(double pageAspect) {
    final List<String> paragraphs = text.split('\n');
    final int approxCharsPerLine = math.max(
      4,
      (maxWidthNorm / (sizeNorm * 0.55)).floor(),
    );
    int totalLines = 0;
    int maxUsedChars = 1;
    for (final String para in paragraphs) {
      final int len = para.trimRight().length;
      if (len > maxUsedChars) maxUsedChars = len;
      totalLines += math.max(1, (len / approxCharsPerLine).ceil());
    }
    final double w = math.min(
      maxWidthNorm,
      math.max(sizeNorm * 2.2, maxUsedChars * sizeNorm * 0.58 + 0.03),
    );
    final double h = math.max(
      sizeNorm * 1.4 * pageAspect,
      totalLines * sizeNorm * 1.32 * pageAspect + 0.015,
    );
    return NormalizedRect(
      left: (center.x - w * 0.5).clamp(0.0, math.max(0.0, 1.0 - w)),
      top: (center.y - h * 0.5).clamp(0.0, math.max(0.0, 1.0 - h)),
      width: w.clamp(0.04, 1.0),
      height: h.clamp(0.03, 1.0),
    );
  }

  @override
  TextAnnotation translated(double dx, double dy) {
    return copyWith(center: center.translate(dx, dy).clamp());
  }
}

/// Vector shape defined by normalized endpoints [from] and [to].
class ShapeAnnotation extends Annotation {
  const ShapeAnnotation({
    required super.id,
    required this.kind,
    required this.colorKey,
    required this.widthNorm,
    required this.from,
    required this.to,
  });

  final ShapeKind kind;
  final String colorKey;
  final double widthNorm;
  final NormalizedPoint from;
  final NormalizedPoint to;

  ShapeAnnotation copyWith({
    ShapeKind? kind,
    String? colorKey,
    double? widthNorm,
    NormalizedPoint? from,
    NormalizedPoint? to,
  }) {
    return ShapeAnnotation(
      id: id,
      kind: kind ?? this.kind,
      colorKey: colorKey ?? this.colorKey,
      widthNorm: widthNorm ?? this.widthNorm,
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }

  @override
  NormalizedRect bounds(double pageAspect) {
    final double minX = math.min(from.x, to.x);
    final double maxX = math.max(from.x, to.x);
    final double minY = math.min(from.y, to.y);
    final double maxY = math.max(from.y, to.y);
    final double padX = widthNorm * 0.5;
    final double padY = widthNorm * 0.5 * pageAspect;
    final double left = (minX - padX).clamp(0.0, 1.0);
    final double top = (minY - padY).clamp(0.0, 1.0);
    return NormalizedRect(
      left: left,
      top: top,
      width: math.max(0.02, (maxX + padX).clamp(0.0, 1.0) - left),
      height: math.max(0.02, (maxY + padY).clamp(0.0, 1.0) - top),
    );
  }

  @override
  ShapeAnnotation translated(double dx, double dy) {
    return copyWith(
      from: from.translate(dx, dy).clamp(),
      to: to.translate(dx, dy).clamp(),
    );
  }
}

/// Placed signature annotation referencing a saved or one-off signature.
class SignatureAnnotation extends Annotation {
  const SignatureAnnotation({
    required super.id,
    required this.signatureId,
    required this.center,
    required this.widthNorm,
    this.aspectRatio = 0.45,
  });

  final String signatureId;
  final NormalizedPoint center;

  /// Width as a fraction of page width (`0.10 .. 0.60`).
  final double widthNorm;

  /// Height-to-width visual aspect ratio of the normalized signature.
  final double aspectRatio;

  SignatureAnnotation copyWith({
    String? signatureId,
    NormalizedPoint? center,
    double? widthNorm,
    double? aspectRatio,
  }) {
    return SignatureAnnotation(
      id: id,
      signatureId: signatureId ?? this.signatureId,
      center: center ?? this.center,
      widthNorm: widthNorm ?? this.widthNorm,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }

  @override
  NormalizedRect bounds(double pageAspect) {
    final double w = widthNorm.clamp(0.10, 0.60);
    final double h = (w * aspectRatio * pageAspect).clamp(0.04, 0.70);
    final double left = (center.x - w * 0.5).clamp(0.0, 1.0 - w);
    final double top = (center.y - h * 0.5).clamp(0.0, 1.0 - h);
    return NormalizedRect(left: left, top: top, width: w, height: h);
  }

  @override
  SignatureAnnotation translated(double dx, double dy) {
    return copyWith(center: center.translate(dx, dy).clamp());
  }
}
