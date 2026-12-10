import 'package:flutter/material.dart';
import '../../theme/doc_colors.dart';

/// Centers an illustration inside a soft primary-tinted organic blob that scales
/// gracefully inside constrained or narrow phone viewports.
class IllustrationFrame extends StatelessWidget {
  const IllustrationFrame({
    super.key,
    required this.child,
    this.maxSize = 260.0,
    this.minSize = 110.0,
  });

  final Widget child;
  final double maxSize;
  final double minSize;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : maxSize;
        final double availableHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : maxSize;
        final double targetSize = availableWidth < availableHeight
            ? availableWidth
            : availableHeight;
        final double resolvedSize = targetSize.clamp(minSize, maxSize);

        return Center(
          child: SizedBox(
            width: resolvedSize,
            height: resolvedSize,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // Soft tinted organic blob backdrop
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(resolvedSize * 0.06),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: docColors.primaryTint,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(resolvedSize * 0.46),
                          topRight: Radius.circular(resolvedSize * 0.34),
                          bottomLeft: Radius.circular(resolvedSize * 0.36),
                          bottomRight: Radius.circular(resolvedSize * 0.48),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 240,
                      height: 240,
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
