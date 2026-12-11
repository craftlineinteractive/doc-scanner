import 'package:flutter/material.dart';
import '../../theme/doc_colors.dart';

/// Doc Scanner brand emblem rendered with a rounded indigo gradient tile,
/// folded-corner document sheet, four corner brackets, and cyan-white scan line.
class AppLogo extends StatefulWidget {
  const AppLogo({
    super.key,
    this.size = 96.0,
    this.animateScanLine = false,
  });

  final double size;
  final bool animateScanLine;

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo> with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scanAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animateScanLine) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      );
      _scanAnimation = TweenSequence<double>(<TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 0.50,
            end: 0.24,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 28,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 0.24,
            end: 0.74,
          ).chain(CurveTween(curve: Curves.easeInOutCubic)),
          weight: 44,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 0.74,
            end: 0.50,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 28,
        ),
      ]).animate(_controller!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (widget.animateScanLine && !disableAnimations) {
      if (_controller != null && !_controller!.isAnimating && !_controller!.isCompleted) {
        _controller!.forward();
      }
    } else {
      _controller?.stop();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final DocColors docColors = context.docColors;

    return Semantics(
      image: true,
      label: 'Doc Scanner logo',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: _scanAnimation != null && !disableAnimations
            ? AnimatedBuilder(
                animation: _scanAnimation!,
                builder: (BuildContext context, Widget? child) {
                  return CustomPaint(
                    painter: _AppLogoPainter(
                      scanFraction: _scanAnimation!.value,
                      primaryColor: docColors.accentButton,
                      pressedColor: docColors.accentPressed,
                    ),
                  );
                },
              )
            : CustomPaint(
                painter: _AppLogoPainter(
                  scanFraction: 0.50,
                  primaryColor: docColors.accentButton,
                  pressedColor: docColors.accentPressed,
                ),
              ),
      ),
    );
  }
}

class _AppLogoPainter extends CustomPainter {
  const _AppLogoPainter({
    required this.scanFraction,
    required this.primaryColor,
    required this.pressedColor,
  });

  final double scanFraction;
  final Color primaryColor;
  final Color pressedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Rect fullRect = Offset.zero & size;

    // Outer rounded square with active accent gradient.
    final RRect tileRRect = RRect.fromRectAndRadius(
      fullRect,
      Radius.circular(w * 0.24),
    );
    final Paint bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[primaryColor, pressedColor],
      ).createShader(fullRect);
    canvas.drawRRect(tileRRect, bgPaint);

    // Subtle top highlight sheen (allowed painter exception).
    final Paint sheenPaint = Paint()
      ..color = const Color(0x18FFFFFF);
    canvas.save();
    canvas.clipRRect(tileRRect);
    canvas.drawCircle(Offset(w * 0.25, h * 0.12), w * 0.45, sheenPaint);
    canvas.restore();

    // Inner white document page with folded top-right corner.
    final double docLeft = w * 0.28;
    final double docRight = w * 0.72;
    final double docTop = h * 0.21;
    final double docBottom = h * 0.79;
    final double fold = w * 0.12;
    final double r = w * 0.04;

    final Path docPath = Path()
      ..moveTo(docLeft + r, docTop)
      ..lineTo(docRight - fold, docTop)
      ..lineTo(docRight, docTop + fold)
      ..lineTo(docRight, docBottom - r)
      ..quadraticBezierTo(docRight, docBottom, docRight - r, docBottom)
      ..lineTo(docLeft + r, docBottom)
      ..quadraticBezierTo(docLeft, docBottom, docLeft, docBottom - r)
      ..lineTo(docLeft, docTop + r)
      ..quadraticBezierTo(docLeft, docTop, docLeft + r, docTop)
      ..close();

    // Painter color exception: white document sheet on indigo brand badge.
    final Paint docPaint = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawPath(docPath, docPaint);

    // Folded corner triangle tint (allowed painter exception).
    final Path foldPath = Path()
      ..moveTo(docRight - fold, docTop)
      ..lineTo(docRight - fold, docTop + fold)
      ..lineTo(docRight, docTop + fold)
      ..close();
    final Paint foldPaint = Paint()..color = const Color(0x454338CA);
    canvas.drawPath(foldPath, foldPaint);

    // Subtle document content bars (allowed painter exception).
    final Paint linePaint = Paint()
      ..color = const Color(0x284F46E5)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (h * 0.032).clamp(1.5, 4.0);
    canvas.drawLine(
      Offset(docLeft + w * 0.08, docTop + h * 0.19),
      Offset(docRight - w * 0.12, docTop + h * 0.19),
      linePaint,
    );
    canvas.drawLine(
      Offset(docLeft + w * 0.08, docBottom - h * 0.13),
      Offset(docRight - w * 0.08, docBottom - h * 0.13),
      linePaint,
    );

    // Four bold white rounded corner brackets framing the page.
    final double bLeft = w * 0.185;
    final double bRight = w * 0.815;
    final double bTop = h * 0.155;
    final double bBottom = h * 0.845;
    final double arm = w * 0.11;
    final Paint bracketPaint = Paint()
      // Painter color exception: high-contrast white viewfinder brackets.
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (w * 0.048).clamp(2.2, 5.5);

    final Path brackets = Path()
      // Top-left
      ..moveTo(bLeft, bTop + arm)
      ..lineTo(bLeft, bTop + r)
      ..quadraticBezierTo(bLeft, bTop, bLeft + r, bTop)
      ..lineTo(bLeft + arm, bTop)
      // Top-right
      ..moveTo(bRight - arm, bTop)
      ..lineTo(bRight - r, bTop)
      ..quadraticBezierTo(bRight, bTop, bRight, bTop + r)
      ..lineTo(bRight, bTop + arm)
      // Bottom-left
      ..moveTo(bLeft, bBottom - arm)
      ..lineTo(bLeft, bBottom - r)
      ..quadraticBezierTo(bLeft, bBottom, bLeft + r, bBottom)
      ..lineTo(bLeft + arm, bBottom)
      // Bottom-right
      ..moveTo(bRight - arm, bBottom)
      ..lineTo(bRight - r, bBottom)
      ..quadraticBezierTo(bRight, bBottom, bRight, bBottom - r)
      ..lineTo(bRight, bBottom - arm);
    canvas.drawPath(brackets, bracketPaint);

    // Horizontal cyan-white glowing scan line extending past page edges.
    final double scanY = docTop + (docBottom - docTop) * scanFraction;
    final double scanStartX = w * 0.19;
    final double scanEndX = w * 0.81;

    // Painter color exception: cyan glow halo for active scan beam.
    final Paint glowPaint = Paint()
      ..color = const Color(0xAA22D3EE)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (h * 0.08).clamp(3.5, 9.0)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, (w * 0.04).clamp(1.5, 5.0));
    canvas.drawLine(
      Offset(scanStartX, scanY),
      Offset(scanEndX, scanY),
      glowPaint,
    );

    // Painter color exception: crisp cyan-white beam core.
    final Paint beamPaint = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[
          Color(0xFF67E8F9),
          Color(0xFFFFFFFF),
          Color(0xFF67E8F9),
        ],
      ).createShader(Rect.fromLTRB(scanStartX, scanY, scanEndX, scanY))
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (h * 0.036).clamp(1.8, 4.2);
    canvas.drawLine(
      Offset(scanStartX, scanY),
      Offset(scanEndX, scanY),
      beamPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AppLogoPainter oldDelegate) {
    return oldDelegate.scanFraction != scanFraction ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.pressedColor != pressedColor;
  }
}
