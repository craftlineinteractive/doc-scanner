import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../constants/app_durations.dart';
import '../../theme/app_spacing.dart';
import '../../theme/doc_colors.dart';

/// Displays 4–6 PIN progress dots with reduced-motion-safe error shake and
/// privacy-safe Semantics ("N digits entered").
class PinDots extends StatefulWidget {
  const PinDots({
    super.key,
    required this.filledCount,
    this.maxDigits = 6,
    this.hasError = false,
    this.shakeTrigger = 0,
  });

  final int filledCount;
  final int maxDigits;
  final bool hasError;
  final int shakeTrigger;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.normal,
    );
  }

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeTrigger != oldWidget.shakeTrigger &&
        widget.shakeTrigger > 0) {
      final bool reduced =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduced) {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color activeColor = widget.hasError ? docColors.destructive : primary;
    final String semanticsText =
        '${widget.filledCount} ${widget.filledCount == 1 ? 'digit' : 'digits'} entered';

    return Semantics(
      label: semanticsText,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          final double dx = _controller.isAnimating
              ? math.sin(_controller.value * math.pi * 4) *
                    (1 - _controller.value) *
                    10
              : 0;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(widget.maxDigits, (int index) {
            final bool filled = index < widget.filledCount;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? activeColor : Colors.transparent,
                  border: Border.all(
                    color: filled ? activeColor : docColors.hairline,
                    width: 2,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
