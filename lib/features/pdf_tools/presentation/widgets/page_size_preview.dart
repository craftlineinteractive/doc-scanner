import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../domain/page_size_spec.dart';

/// Live vector preview of page bounds, printable margin area, and content fit.
class PageSizePreview extends StatelessWidget {
  const PageSizePreview({
    super.key,
    required this.pageMm,
    required this.margin,
    required this.orientation,
    required this.fitMode,
  });

  final PureSize pageMm;
  final PdfPageMargin margin;
  final PdfPageOrientation orientation;
  final PageFitMode fitMode;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final PureSize resolved = resolvePageMm(pageMm, orientation);

    return Container(
      height: 170,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Center(
        child: AspectRatio(
          aspectRatio: resolved.width / resolved.height,
          child: CustomPaint(
            painter: _PageFitPainter(
              pageMm: resolved,
              margin: margin,
              orientation: orientation,
              fitMode: fitMode,
              primary: primary,
              hairline: docColors.hairline,
            ),
          ),
        ),
      ),
    );
  }
}

class _PageFitPainter extends CustomPainter {
  _PageFitPainter({
    required this.pageMm,
    required this.margin,
    required this.orientation,
    required this.fitMode,
    required this.primary,
    required this.hairline,
  });

  final PureSize pageMm;
  final PdfPageMargin margin;
  final PdfPageOrientation orientation;
  final PageFitMode fitMode;
  final Color primary;
  final Color hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect pageRect = Offset.zero & size;
    // Paper sheet stays white for realistic page layout preview.
    canvas.drawRect(pageRect, Paint()..color = AppColors.surface);
    canvas.drawRect(
      pageRect,
      Paint()
        ..color = hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final PureRect cMm = contentRect(pageMm, margin, orientation);
    final double scaleX = size.width / pageMm.width;
    final double scaleY = size.height / pageMm.height;
    final Rect cRect = Rect.fromLTWH(
      cMm.left * scaleX,
      cMm.top * scaleY,
      cMm.width * scaleX,
      cMm.height * scaleY,
    );

    final PureRect fMm = fitRect(cMm, 0.707, fitMode);
    final Rect fRect = Rect.fromLTWH(
      fMm.left * scaleX,
      fMm.top * scaleY,
      fMm.width * scaleX,
      fMm.height * scaleY,
    );

    canvas.save();
    canvas.clipRect(cRect);
    canvas.drawRect(fRect, Paint()..color = primary.withValues(alpha: 0.16));
    canvas.drawRect(
      fRect,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final double lineStep = math.max(8.0, fRect.height * 0.14);
    for (double y = fRect.top + lineStep;
        y < fRect.bottom - 6;
        y += lineStep) {
      canvas.drawLine(
        Offset(fRect.left + 8, y),
        Offset(fRect.right - 8, y),
        Paint()
          ..color = primary.withValues(alpha: 0.45)
          ..strokeWidth = 2.0,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PageFitPainter old) =>
      old.pageMm.width != pageMm.width ||
      old.pageMm.height != pageMm.height ||
      old.margin != margin ||
      old.orientation != orientation ||
      old.fitMode != fitMode ||
      old.primary != primary;
}
