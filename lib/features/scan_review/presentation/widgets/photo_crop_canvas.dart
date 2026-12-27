import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/scan_engine/domain/crop/corner_editor.dart';
import '../../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/camera/crop_magnifier.dart';
import '../../../../core/widgets/camera/crop_quadrilateral_painter.dart';

/// A real photo with its page outline. Corners and sides can be dragged.
class PhotoCropCanvas extends StatefulWidget {
  const PhotoCropCanvas({
    super.key,
    required this.image,
    required this.editor,
    required this.quarterTurns,
    required this.onChanged,
  });

  /// Upright screen copy of the photo.
  final ui.Image image;

  /// Holds the corners and the steps that can be taken back.
  final CornerEditor editor;
  final int quarterTurns;

  /// Called after each finished step.
  final VoidCallback onChanged;

  @override
  State<PhotoCropCanvas> createState() => _PhotoCropCanvasState();
}

class _PhotoCropCanvasState extends State<PhotoCropCanvas> {
  static const double _touch = 44;

  /// 0 to 3 are corners, 4 to 7 the sides after them.
  int? _handle;
  Offset _finger = Offset.zero;

  /// From the finger to the corner, so that the corner does not jump.
  Offset _grip = Offset.zero;

  CornerEditor get _editor => widget.editor;

  List<Offset> _points(Size size) => <Offset>[
    for (final PagePoint p in _editor.corners)
      Offset(p.x * size.width, p.y * size.height),
  ];

  void _start(Offset at, Size size) {
    final List<Offset> c = _points(size);
    final List<Offset> all = <Offset>[
      ...c,
      for (int i = 0; i < 4; i++) (c[i] + c[(i + 1) % 4]) / 2,
    ];
    int best = 0;
    double near = double.infinity;
    for (int i = 0; i < all.length; i++) {
      // A corner wins over a side that is about as close.
      final double d = (all[i] - at).distance + (i > 3 ? 8 : 0);
      if (d < near) {
        near = d;
        best = i;
      }
    }
    if (near > _touch) return;
    _editor.beginDrag();
    setState(() {
      _handle = best;
      _finger = at;
      _grip = all[best] - at;
    });
  }

  void _move(Offset at, Size size) {
    final int? handle = _handle;
    if (handle == null) return;
    setState(() {
      if (handle < 4) {
        final Offset to = at + _grip;
        _editor.moveCorner(handle, (
          x: to.dx / size.width,
          y: to.dy / size.height,
        ));
      } else {
        final Offset by = at - _finger;
        _editor.moveSide(handle - 4, by.dx / size.width, by.dy / size.height);
      }
      _finger = at;
    });
  }

  void _end() {
    if (_handle == null) return;
    _editor.endDrag();
    setState(() => _handle = null);
    widget.onChanged();
  }

  void _step(VoidCallback change) {
    if (_handle != null) return;
    setState(change);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final Size photo = Size(
      widget.image.width.toDouble(),
      widget.image.height.toDouble(),
    );
    return Column(
      children: <Widget>[
        Expanded(
          child: Padding(
            // Room for half a handle at the rim of the photo.
            padding: const EdgeInsets.all(16),
            child: Center(
              child: RotatedBox(
                quarterTurns: widget.quarterTurns,
                child: AspectRatio(
                  aspectRatio: photo.aspectRatio,
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) =>
                        _canvas(box.biggest, photo),
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _button(
              Symbols.undo_rounded,
              'Undo', //
              _editor.canUndo ? () => _step(_editor.undo) : null,
            ),
            _button(
              Symbols.redo_rounded,
              'Redo', //
              _editor.canRedo ? () => _step(_editor.redo) : null,
            ),
            _button(
              Symbols.document_scanner_rounded,
              'Automatic borders', //
              () => _step(_editor.resetToAutomatic),
            ),
            _button(
              Symbols.crop_free_rounded,
              'Whole photo', //
              () => _step(_editor.resetToFull),
            ),
          ],
        ),
      ],
    );
  }

  Widget _button(IconData icon, String tooltip, VoidCallback? onPressed) =>
      IconCircleButton(
        icon: Icon(icon),
        tooltip: tooltip,
        iconColor: Colors.white,
        onPressed: onPressed,
      );

  Widget _canvas(Size size, Size photo) {
    final List<Offset> points = _points(size);
    final int? handle = _handle;
    final Offset? spot = handle == null
        ? null
        : handle < 4
        ? points[handle]
        : (points[handle - 4] + points[(handle - 3) % 4]) / 2;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (DragDownDetails d) => _start(d.localPosition, size),
      onPanUpdate: (DragUpdateDetails d) => _move(d.localPosition, size),
      onPanEnd: (_) => _end(),
      onPanCancel: _end,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: <Widget>[
          ClipRRect(
            borderRadius: AppRadii.roundedInput,
            child: RawImage(
              image: widget.image,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
          ),
          CustomPaint(
            painter: CropQuadrilateralPainter(
              points: points,
              strokeColor: AppColors.cameraAccent,
              handleColor: Colors.white,
              activeIndex: handle,
            ),
          ),
          if (spot != null) _loupe(spot, size, photo),
        ],
      ),
    );
  }

  /// Away from the finger, on the other half of the photo.
  Widget _loupe(Offset spot, Size size, Size photo) {
    const double side = 96;
    final double left = spot.dx > size.width / 2
        ? 8
        : math.max(8, size.width - side - 8);
    final double top = spot.dy > size.height / 2
        ? 8
        : math.max(8, size.height - side - 8);
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: CropMagnifier(
          size: side,
          strokeColor: AppColors.cameraAccent,
          child: CustomPaint(
            painter: _LoupePainter(
              widget.image,
              Offset(
                spot.dx / size.width * photo.width,
                spot.dy / size.height * photo.height,
              ),
              photo.width / size.width / 2.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// The photo around [centre]; [scale] is photo pixels for each point on screen.
class _LoupePainter extends CustomPainter {
  const _LoupePainter(this.image, this.centre, this.scale);

  final ui.Image image;
  final Offset centre;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        (size.center(Offset.zero) - centre / scale) &
            Size(image.width / scale, image.height / scale),
        Paint()..filterQuality = FilterQuality.medium,
      );
  }

  @override
  bool shouldRepaint(_LoupePainter old) =>
      old.image != image || old.centre != centre || old.scale != scale;
}
