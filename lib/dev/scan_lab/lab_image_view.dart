import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radii.dart';
import '../../core/theme/doc_colors.dart';
import 'generator/scene_spec.dart';

/// Zoomable picture with the true pages, the outline that was found and the
/// other outlines that were considered.
class LabImageView extends StatelessWidget {
  const LabImageView({
    super.key,
    required this.bytes,
    required this.aspectRatio,
    this.truths = const <List<Corner>>[],
    this.found,
    this.others = const <List<Corner>>[],
  });

  final Uint8List bytes;
  final double aspectRatio;
  final List<List<Corner>> truths;
  final List<Corner>? found;
  final List<List<Corner>> others;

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
                      truths: truths,
                      found: found,
                      others: others,
                      truthColor: context.docColors.success,
                      foundColor: AppColors.gold,
                      otherColor: context.docColors.categorySky,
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
    required this.truths,
    required this.found,
    required this.others,
    required this.truthColor,
    required this.foundColor,
    required this.otherColor,
  });

  final List<List<Corner>> truths;
  final List<Corner>? found;
  final List<List<Corner>> others;
  final Color truthColor;
  final Color foundColor;
  final Color otherColor;

  @override
  void paint(Canvas canvas, Size size) {
    void draw(List<Corner> corners, Color color, double width) {
      canvas.drawPath(
        Path()..addPolygon(<Offset>[
          for (final Corner c in corners)
            Offset(c.x * size.width, c.y * size.height),
        ], true),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );
    }

    for (final List<Corner> o in others) {
      draw(o, otherColor, 1);
    }
    // The true page is drawn wider, so both stay visible when they agree.
    for (final List<Corner> t in truths) {
      draw(t, truthColor, 4);
    }
    if (found != null) draw(found!, foundColor, 1.5);
  }

  @override
  bool shouldRepaint(_Outline old) => 
      old.truths != truths || old.found != found || old.others != others;
}
