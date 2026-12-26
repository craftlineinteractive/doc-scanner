import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/surface_theme.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';

/// Standard modal bottom sheet container with drag handle, title row, subtitle, and 32px rounded top corners.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    this.title,
    this.subtitle,
    required this.child,
    this.onClose,
    this.trailing,
    this.showDragHandle = true,
  });

  final String? title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onClose;
  final Widget? trailing;
  final bool showDragHandle;

  /// Helper to display this sheet using Flutter's showModalBottomSheet.
  static Future<T?> show<T>({
    required BuildContext context,
    String? title,
    String? subtitle,
    required Widget child,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AppBottomSheet(
        title: title,
        subtitle: subtitle,
        onClose: () => Navigator.of(context).pop(),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    // Without a title the close button sits beside the content's own header.
    final bool isCloseOnly = title == null && trailing == null;
    final Widget? closeButton = onClose == null
        ? null
        : IconCircleButton(
            icon: const Icon(Symbols.close_rounded),
            onPressed: onClose,
            size: 36,
            backgroundColor: context.docColors.surfaceSubdued,
            tooltip: 'Close',
          );
    final Widget body = MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: child,
    );

    return Material(
      color: Theme.of(context).cardTheme.color,
      borderRadius: AppRadii.sheetRadius,
      clipBehavior: Clip.antiAlias,
      child: SurfaceTheme(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            AppSpacing.sm,
            AppSpacing.screenMargin,
            math.max(AppSpacing.lg, bottomInset + AppSpacing.sm),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (showDragHandle)
                Center(
                  child: Container(
                    width: 36,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.docColors.switchOff,
                      borderRadius: AppRadii.roundedPill,
                    ),
                  ),
                ),
              if (!isCloseOnly) ...<Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (title != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title!,
                              style: AppTypography.headlineLg.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: AppTypography.bodySm.copyWith(
                                  color: context.mutedText,
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      const Spacer(),
                    if (trailing != null) ...<Widget>[
                      trailing!,
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    ?closeButton,
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Flexible(
                child: isCloseOnly && closeButton != null
                    ? Stack(
                        children: <Widget>[
                          body,
                          Positioned(top: 0, right: 0, child: closeButton),
                        ],
                      )
                    : body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
