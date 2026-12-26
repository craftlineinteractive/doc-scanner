import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/annotation.dart';
import '../../domain/normalized_point.dart';
import '../../../../core/theme/app_colors.dart';

/// Dashed selection box with move drag, top-right delete, and bottom-right resize.
class AnnotationSelectionOverlay extends StatefulWidget {
  const AnnotationSelectionOverlay({
    super.key,
    required this.selected,
    required this.pageAspect,
    required this.pageSize,
    required this.onCommitUpdated,
    required this.onDelete,
    required this.onDoubleTapText,
  });

  final Annotation selected;
  final double pageAspect;
  final Size pageSize;
  final ValueChanged<Annotation> onCommitUpdated;
  final VoidCallback onDelete;
  final ValueChanged<TextAnnotation> onDoubleTapText;

  @override
  State<AnnotationSelectionOverlay> createState() =>
      _AnnotationSelectionOverlayState();
}

class _AnnotationSelectionOverlayState
    extends State<AnnotationSelectionOverlay> {
  Annotation? _draft;

  Annotation get _active => _draft ?? widget.selected;

  bool get _canResize =>
      widget.selected is TextAnnotation ||
      widget.selected is ShapeAnnotation ||
      widget.selected is SignatureAnnotation;

  @override
  void didUpdateWidget(covariant AnnotationSelectionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _draft = null;
    }
  }

  void _onMoveUpdate(DragUpdateDetails d) {
    final double dx = d.delta.dx / widget.pageSize.width;
    final double dy = d.delta.dy / widget.pageSize.height;
    setState(() {
      _draft = _active.translated(dx, dy);
    });
  }

  void _onMoveEnd() {
    final Annotation? moved = _draft;
    _draft = null;
    if (moved != null) {
      widget.onCommitUpdated(moved);
    }
  }

  void _onResizeUpdate(DragUpdateDetails d) {
    final double dx = d.delta.dx / widget.pageSize.width;
    final double dy = d.delta.dy / widget.pageSize.height;
    final Annotation current = _active;
    Annotation? next;
    switch (current) {
      case TextAnnotation():
        next = current.copyWith(
          sizeNorm: (current.sizeNorm + dx * 0.4).clamp(0.024, 0.12),
        );
        break;
      case ShapeAnnotation():
        next = current.copyWith(to: current.to.translate(dx, dy).clamp());
        break;
      case SignatureAnnotation():
        next = current.copyWith(
          widthNorm: (current.widthNorm + dx).clamp(0.10, 0.60),
        );
        break;
      case StrokeAnnotation():
        break;
    }
    if (next != null) {
      setState(() => _draft = next);
    }
  }

  void _onResizeEnd() {
    final Annotation? resized = _draft;
    _draft = null;
    if (resized != null) {
      widget.onCommitUpdated(resized);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Handles sit on white paper, so they do not follow the theme.
    const Color primary = AppColors.cropFrame;
    final NormalizedRect rect = _active.bounds(widget.pageAspect);
    final double leftPx = rect.left * widget.pageSize.width;
    final double topPx = rect.top * widget.pageSize.height;
    final double widthPx = (rect.width * widget.pageSize.width).clamp(
      32.0,
      widget.pageSize.width,
    );
    final double heightPx = (rect.height * widget.pageSize.height).clamp(
      32.0,
      widget.pageSize.height,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned(
          left: leftPx,
          top: topPx,
          width: widthPx,
          height: heightPx,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: _onMoveUpdate,
            onPanEnd: (_) => _onMoveEnd(),
            onDoubleTap: _active is TextAnnotation
                ? () => widget.onDoubleTapText(_active as TextAnnotation)
                : null,
            child: CustomPaint(painter: _SelectionBoxPainter(color: primary)),
          ),
        ),
        // Top-right 48dp delete control.
        Positioned(
          left: (leftPx + widthPx - 24).clamp(0.0, widget.pageSize.width - 48),
          top: (topPx - 24).clamp(0.0, widget.pageSize.height - 48),
          width: 48,
          height: 48,
          child: Tooltip(
            message: 'Delete selected',
            child: IconButton(
              onPressed: widget.onDelete,
              padding: EdgeInsets.zero,
              icon: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.destructive,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(
                  Symbols.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        if (_canResize)
          Positioned(
            left: (leftPx + widthPx - 24).clamp(
              0.0,
              widget.pageSize.width - 48,
            ),
            top: (topPx + heightPx - 24).clamp(
              0.0,
              widget.pageSize.height - 48,
            ),
            width: 48,
            height: 48,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: _onResizeUpdate,
              onPanEnd: (_) => _onResizeEnd(),
              child: Semantics(
                label: 'Resize selected annotation',
                child: Center(
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Icon(
                      Symbols.open_in_full_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SelectionBoxPainter extends CustomPainter {
  const _SelectionBoxPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double dash = 5;
    const double gap = 4;

    void drawDashed(Offset a, Offset b) {
      final double len = (b - a).distance;
      if (len <= 0) return;
      final Offset dir = (b - a) / len;
      double d = 0;
      while (d < len) {
        final double next = (d + dash).clamp(0.0, len);
        canvas.drawLine(a + dir * d, a + dir * next, paint);
        d += dash + gap;
      }
    }

    drawDashed(Offset.zero, Offset(size.width, 0));
    drawDashed(Offset(size.width, 0), Offset(size.width, size.height));
    drawDashed(Offset(size.width, size.height), Offset(0, size.height));
    drawDashed(Offset(0, size.height), Offset.zero);
  }

  @override
  bool shouldRepaint(covariant _SelectionBoxPainter oldDelegate) =>
      oldDelegate.color != color;
}
