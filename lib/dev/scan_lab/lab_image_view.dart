import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/doc_colors.dart';
import 'generator/quad_score.dart';

/// Zoomable picture with the true page outline, and the found one once a
/// later step can find it.
class LabImageView extends StatelessWidget {
  const LabImageView({
    super.key,
    required this.bytes,
    required this.aspectRatio,
    this.truth,
    this.found,
  });

  final Uint8List bytes;
  final double aspectRatio;
  final List<Corner>? truth;
  final List<Corner>? found;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadii.roundedCard,
      child: ColoredBox(
        color: context.docColors.surfaceSubdued,
        child: InteractiveViewer(
          maxScale: 12,
          child: Center(
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.memory(
                    bytes,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    semanticLabel: 'Test picture',
                  ),
                  CustomPaint(
                    painter: _Outline(
                      truth: truth,
                      found: found,
                      truthColor: context.docColors.success,
                      foundColor: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Outline extends CustomPainter {
  const _Outline({
    required this.truth,
    required this.found,
    required this.truthColor,
    required this.foundColor,
  });

  final List<Corner>? truth;
  final List<Corner>? found;
  final Color truthColor;
  final Color foundColor;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(List<Corner>? corners, Color color) {
      if (corners == null) return;
      canvas.drawPath(
        Path()..addPolygon(<Offset>[
          for (final Corner c in corners)
            Offset(c.x * size.width, c.y * size.height),
        ], true),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    draw(truth, truthColor);
    draw(found, foundColor);
  }

  @override
  bool shouldRepaint(_Outline old) => old.truth != truth || old.found != found;
}
