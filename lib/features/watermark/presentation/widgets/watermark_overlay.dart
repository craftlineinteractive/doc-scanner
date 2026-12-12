import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../annotation/domain/annotation_palette.dart';
import '../../domain/page_number_spec.dart';
import '../../domain/watermark_spec.dart';

/// Paints a single or tiled watermark across a clipped page surface.
class WatermarkOverlayPainter extends CustomPainter {
  const WatermarkOverlayPainter({required this.spec, required this.pageIndex});

  final WatermarkSpec spec;
  final int pageIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (!spec.appliesToPage(pageIndex)) return;
    final String text = spec.text.trim();
    if (text.isEmpty) return;

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final Color color = AnnotationPalette.colorForKey(
      spec.colorKey,
    ).withValues(alpha: spec.opacity.clamp(0.05, 1.0));
    final double fontSize = (spec.sizeNorm * size.width).clamp(8.0, 72.0);
    final double radians = spec.rotation.degrees * math.pi / 180.0;

    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout(maxWidth: size.width * 1.4);

    if (spec.tiled) {
      final double stepX = math.max(painter.width + 28, size.width * 0.42);
      final double stepY = math.max(painter.height + 36, size.height * 0.24);
      for (double y = stepY * 0.45; y < size.height + stepY; y += stepY) {
        for (double x = stepX * 0.35; x < size.width + stepX; x += stepX) {
          _drawRotatedText(canvas, painter, Offset(x, y), radians);
        }
      }
    } else {
      final int col = spec.positionIndex.clamp(0, 8) % 3;
      final int row = spec.positionIndex.clamp(0, 8) ~/ 3;
      final double ax = switch (col) {
        0 => size.width * 0.22,
        1 => size.width * 0.50,
        _ => size.width * 0.78,
      };
      final double ay = switch (row) {
        0 => size.height * 0.18,
        1 => size.height * 0.50,
        _ => size.height * 0.82,
      };
      _drawRotatedText(canvas, painter, Offset(ax, ay), radians);
    }

    canvas.restore();
  }

  void _drawRotatedText(
    Canvas canvas,
    TextPainter painter,
    Offset center,
    double radians,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(radians);
    painter.paint(canvas, Offset(-painter.width * 0.5, -painter.height * 0.5));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant WatermarkOverlayPainter oldDelegate) {
    return oldDelegate.spec != spec || oldDelegate.pageIndex != pageIndex;
  }
}

/// Paints formatted page numbers in one of the six margin positions.
class PageNumberOverlayPainter extends CustomPainter {
  const PageNumberOverlayPainter({
    required this.spec,
    required this.pageIndex,
    required this.totalPages,
  });

  final PageNumberSpec spec;
  final int pageIndex;
  final int totalPages;

  @override
  void paint(Canvas canvas, Size size) {
    if (!spec.enabled) return;
    final String? label = formatPageNumber(
      spec.format,
      pageIndex,
      spec.startNumber,
      totalPages,
      spec.skipFirstPage,
    );
    if (label == null) return;

    final double fontSize = (spec.sizeNorm * size.width).clamp(7.0, 22.0);
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: AnnotationPalette.ink.withValues(alpha: 0.78),
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout(maxWidth: size.width * 0.8);

    final double marginX = size.width * 0.06;
    final double marginY = size.height * 0.04;

    final double dx = switch (spec.position) {
      PageNumberPosition.bottomLeft || PageNumberPosition.topLeft => marginX,
      PageNumberPosition.bottomCenter ||
      PageNumberPosition.topCenter => (size.width - painter.width) * 0.5,
      PageNumberPosition.bottomRight ||
      PageNumberPosition.topRight => size.width - painter.width - marginX,
    };

    final double dy = switch (spec.position) {
      PageNumberPosition.topLeft ||
      PageNumberPosition.topCenter ||
      PageNumberPosition.topRight => marginY,
      PageNumberPosition.bottomLeft ||
      PageNumberPosition.bottomCenter ||
      PageNumberPosition.bottomRight => size.height - painter.height - marginY,
    };

    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant PageNumberOverlayPainter oldDelegate) {
    return oldDelegate.spec != spec ||
        oldDelegate.pageIndex != pageIndex ||
        oldDelegate.totalPages != totalPages;
  }
}
