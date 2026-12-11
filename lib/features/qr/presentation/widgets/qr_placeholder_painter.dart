import 'package:flutter/material.dart';

/// Deterministic placeholder QR matrix painter for UI previews.
/// Real QR code encoding is deferred to the logic phase.
class QrPlaceholderPainter extends CustomPainter {
  const QrPlaceholderPainter({
    required this.payload,
    this.moduleColor = const Color(0xFF1E2340),
    this.backgroundColor = const Color(0xFFFFFFFF),
  });

  final String payload;

  /// Allowed painter exception: crisp ink module colour on white quiet zone.
  final Color moduleColor;
  final Color backgroundColor;

  static const int _gridSize = 21;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final Paint fgPaint = Paint()..color = moduleColor;
    final double cell = size.width / _gridSize;

    // 3 standard 7x7 finder patterns (top-left, top-right, bottom-left)
    _drawFinder(canvas, fgPaint, bgPaint, cell, 0, 0);
    _drawFinder(canvas, fgPaint, bgPaint, cell, _gridSize - 7, 0);
    _drawFinder(canvas, fgPaint, bgPaint, cell, 0, _gridSize - 7);

    // Deterministic data modules derived from payload hash
    int seed = payload.hashCode & 0x7FFFFFFF;
    if (seed == 0) seed = 424242;

    for (int row = 0; row < _gridSize; row++) {
      for (int col = 0; col < _gridSize; col++) {
        if (_isReserved(row, col)) continue;
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
        if ((seed >> 16) % 2 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell * 0.96, cell * 0.96),
            fgPaint,
          );
        }
      }
    }
  }

  void _drawFinder(
    Canvas canvas,
    Paint fg,
    Paint bg,
    double cell,
    int gx,
    int gy,
  ) {
    canvas.drawRect(
      Rect.fromLTWH(gx * cell, gy * cell, 7 * cell, 7 * cell),
      fg,
    );
    canvas.drawRect(
      Rect.fromLTWH((gx + 1) * cell, (gy + 1) * cell, 5 * cell, 5 * cell),
      bg,
    );
    canvas.drawRect(
      Rect.fromLTWH((gx + 2) * cell, (gy + 2) * cell, 3 * cell, 3 * cell),
      fg,
    );
  }

  bool _isReserved(int r, int c) {
    final bool topLeft = r < 8 && c < 8;
    final bool topRight = r < 8 && c >= _gridSize - 8;
    final bool bottomLeft = r >= _gridSize - 8 && c < 8;
    return topLeft || topRight || bottomLeft;
  }

  @override
  bool shouldRepaint(covariant QrPlaceholderPainter oldDelegate) {
    return oldDelegate.payload != payload ||
        oldDelegate.moduleColor != moduleColor ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
