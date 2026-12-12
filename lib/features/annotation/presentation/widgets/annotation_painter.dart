import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../signature/domain/saved_signature.dart';
import '../../domain/annotation.dart';
import '../../domain/annotation_palette.dart';
import '../../domain/normalized_point.dart';

/// Paints a smooth quadratic freehand polyline in normalized coordinates.
void drawNormalizedStroke(
  Canvas canvas,
  Size size,
  List<NormalizedPoint> points,
  Color color,
  double widthPx,
) {
  if (points.isEmpty) return;
  if (points.length == 1) {
    canvas.drawCircle(
      Offset(points.first.x * size.width, points.first.y * size.height),
      widthPx * 0.5,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    return;
  }

  final Paint paint = Paint()
    ..color = color
    ..strokeWidth = widthPx
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final Path path = Path()
    ..moveTo(points.first.x * size.width, points.first.y * size.height);
  for (int i = 1; i < points.length - 1; i++) {
    final Offset p1 = Offset(
      points[i].x * size.width,
      points[i].y * size.height,
    );
    final Offset p2 = Offset(
      points[i + 1].x * size.width,
      points[i + 1].y * size.height,
    );
    path.quadraticBezierTo(
      p1.dx,
      p1.dy,
      (p1.dx + p2.dx) * 0.5,
      (p1.dy + p2.dy) * 0.5,
    );
  }
  path.lineTo(points.last.x * size.width, points.last.y * size.height);
  canvas.drawPath(path, paint);
}

/// Paints a geometric [ShapeAnnotation] in normalized coordinates.
void drawNormalizedShape(
  Canvas canvas,
  Size size,
  ShapeKind kind,
  Color color,
  double widthPx,
  NormalizedPoint from,
  NormalizedPoint to,
) {
  final Paint paint = Paint()
    ..color = color
    ..strokeWidth = widthPx
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  final Offset p1 = Offset(from.x * size.width, from.y * size.height);
  final Offset p2 = Offset(to.x * size.width, to.y * size.height);

  switch (kind) {
    case ShapeKind.rectangle:
      canvas.drawRect(Rect.fromPoints(p1, p2), paint);
      break;
    case ShapeKind.ellipse:
      canvas.drawOval(Rect.fromPoints(p1, p2), paint);
      break;
    case ShapeKind.line:
      canvas.drawLine(p1, p2, paint);
      break;
    case ShapeKind.arrow:
      canvas.drawLine(p1, p2, paint);
      final double angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
      final double headLen = math.max(10.0, widthPx * 3.5);
      const double wing = 0.48;
      final Offset leftWing = Offset(
        p2.dx - headLen * math.cos(angle - wing),
        p2.dy - headLen * math.sin(angle - wing),
      );
      final Offset rightWing = Offset(
        p2.dx - headLen * math.cos(angle + wing),
        p2.dy - headLen * math.sin(angle + wing),
      );
      canvas.drawLine(p2, leftWing, paint);
      canvas.drawLine(p2, rightWing, paint);
      break;
  }
}

/// Static committed annotations layer (repainted only when committed items change).
class CommittedAnnotationsPainter extends CustomPainter {
  const CommittedAnnotationsPainter({
    required this.annotations,
    required this.signatureLookup,
  });

  final List<Annotation> annotations;
  final SavedSignature? Function(String id) signatureLookup;

  @override
  void paint(Canvas canvas, Size size) {
    final double aspect = size.height == 0 ? 0.707 : size.width / size.height;
    for (final Annotation item in annotations) {
      switch (item) {
        case StrokeAnnotation():
          final Color color = switch (item.tool) {
            StrokeTool.pen => AnnotationPalette.colorForKey(item.colorKey),
            StrokeTool.highlighter => AnnotationPalette.colorForKey(
              item.colorKey,
            ).withValues(alpha: 0.35),
            StrokeTool.whiteout => AnnotationPalette.paperWhite,
          };
          drawNormalizedStroke(
            canvas,
            size,
            item.points,
            color,
            (item.widthNorm * size.width).clamp(1.0, 48.0),
          );
          break;
        case ShapeAnnotation():
          drawNormalizedShape(
            canvas,
            size,
            item.kind,
            AnnotationPalette.colorForKey(item.colorKey),
            (item.widthNorm * size.width).clamp(1.0, 24.0),
            item.from,
            item.to,
          );
          break;
        case TextAnnotation():
          _paintText(canvas, size, item, aspect);
          break;
        case SignatureAnnotation():
          _paintSignature(canvas, size, item, aspect);
          break;
      }
    }
  }

  void _paintText(
    Canvas canvas,
    Size size,
    TextAnnotation item,
    double aspect,
  ) {
    final double fontSize = (item.sizeNorm * size.width).clamp(6.0, 64.0);
    final TextPainter painter =
        TextPainter(
          text: TextSpan(
            text: item.text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: AnnotationPalette.colorForKey(item.colorKey),
            ),
          ),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.noScaling,
          textAlign: TextAlign.center,
        )..layout(
          maxWidth: (item.maxWidthNorm * size.width).clamp(24.0, size.width),
        );

    final double dx = (item.center.x * size.width - painter.width * 0.5).clamp(
      0.0,
      math.max(0.0, size.width - painter.width),
    );
    final double dy = (item.center.y * size.height - painter.height * 0.5)
        .clamp(0.0, math.max(0.0, size.height - painter.height));
    painter.paint(canvas, Offset(dx, dy));
  }

  void _paintSignature(
    Canvas canvas,
    Size size,
    SignatureAnnotation item,
    double aspect,
  ) {
    final SavedSignature? sig = signatureLookup(item.signatureId);
    if (sig == null) return;
    final NormalizedRect b = item.bounds(aspect);
    final double left = b.left * size.width;
    final double top = b.top * size.height;
    final double w = b.width * size.width;
    final double h = b.height * size.height;

    canvas.save();
    canvas.translate(left, top);
    for (final List<NormalizedPoint> stroke in sig.strokes) {
      drawNormalizedStroke(
        canvas,
        Size(w, h),
        stroke,
        AnnotationPalette.colorForKey(sig.colorKey),
        (sig.widthNorm * w).clamp(1.0, 12.0),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CommittedAnnotationsPainter oldDelegate) {
    return oldDelegate.annotations != annotations;
  }
}

/// Live stroke/shape/eraser cursor state painted without rebuilding the editor.
class LiveAnnotationState {
  const LiveAnnotationState.stroke({
    required this.points,
    required this.tool,
    required this.colorKey,
    required this.widthNorm,
  }) : shapeKind = null,
       from = null,
       to = null,
       eraserCenter = null;

  const LiveAnnotationState.shape({
    required this.shapeKind,
    required this.from,
    required this.to,
    required this.colorKey,
    required this.widthNorm,
  }) : points = null,
       tool = null,
       eraserCenter = null;

  const LiveAnnotationState.eraser({
    required this.eraserCenter,
    required this.widthNorm,
  }) : points = null,
       tool = null,
       shapeKind = null,
       from = null,
       to = null,
       colorKey = AnnotationPalette.inkKey;

  final List<NormalizedPoint>? points;
  final StrokeTool? tool;
  final ShapeKind? shapeKind;
  final NormalizedPoint? from;
  final NormalizedPoint? to;
  final NormalizedPoint? eraserCenter;
  final String colorKey;
  final double widthNorm;
}

/// Lightweight live layer listening directly to a [ValueNotifier].
class LiveAnnotationPainter extends CustomPainter {
  LiveAnnotationPainter({required ValueNotifier<LiveAnnotationState?> notifier})
    : _notifier = notifier,
      super(repaint: notifier);

  final ValueNotifier<LiveAnnotationState?> _notifier;

  @override
  void paint(Canvas canvas, Size size) {
    final LiveAnnotationState? live = _notifier.value;
    if (live == null) return;

    if (live.eraserCenter != null) {
      final Offset c = Offset(
        live.eraserCenter!.x * size.width,
        live.eraserCenter!.y * size.height,
      );
      final double r = (live.widthNorm * size.width * 0.5).clamp(6.0, 40.0);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = const Color(0xFF4F46E5)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    if (live.points != null && live.tool != null) {
      final Color color = switch (live.tool!) {
        StrokeTool.pen => AnnotationPalette.colorForKey(live.colorKey),
        StrokeTool.highlighter => AnnotationPalette.colorForKey(
          live.colorKey,
        ).withValues(alpha: 0.35),
        StrokeTool.whiteout => AnnotationPalette.paperWhite,
      };
      drawNormalizedStroke(
        canvas,
        size,
        live.points!,
        color,
        (live.widthNorm * size.width).clamp(1.0, 48.0),
      );
      return;
    }

    if (live.shapeKind != null && live.from != null && live.to != null) {
      drawNormalizedShape(
        canvas,
        size,
        live.shapeKind!,
        AnnotationPalette.colorForKey(live.colorKey),
        (live.widthNorm * size.width).clamp(1.0, 24.0),
        live.from!,
        live.to!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant LiveAnnotationPainter oldDelegate) =>
      oldDelegate._notifier != _notifier;
}
