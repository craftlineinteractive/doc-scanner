import 'package:flutter/material.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

/// Tracks whether the content under a top bar has scrolled far enough to fold
/// the large title into the bar.
mixin LargeTitleCollapse<T extends StatefulWidget> on State<T> {
  ScrollNotificationObserverState? _observer;
  bool isCollapsed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context);
    _observer?.addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    if (n is! ScrollUpdateNotification) return;
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return;
    final bool next = isCollapsed
        ? n.metrics.pixels > 0
        // Short content keeps its large title, so folding it can never pull
        // the list back to the top and unfold it again.
        : n.metrics.pixels > 24 && n.metrics.maxScrollExtent > 96;
    if (next != isCollapsed && mounted) setState(() => isCollapsed = next);
  }
}

/// Large left-aligned title row shown under a top bar until it collapses.
class LargeTitle extends StatelessWidget {
  const LargeTitle({
    super.key,
    required this.title,
    required this.visible,
    this.subtitle,
    this.leading,
  });

  static const double maxHeight = 88;

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return AnimatedSize(
      duration: still
          ? const Duration(milliseconds: 1)
          : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      alignment: Alignment.topLeft,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                2,
                AppSpacing.screenMargin,
                AppSpacing.sm,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (leading != null) ...<Widget>[
                          leading!,
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.displayLarge.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: context.mutedText,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
