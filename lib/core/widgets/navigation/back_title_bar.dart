import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../app/routes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';
import 'large_title_collapse.dart';

/// Standard top bar: round back button, centred title and trailing actions on
/// the canvas. With [large] the title starts big under the bar and folds into
/// it when the content scrolls.
class BackTitleBar extends StatefulWidget implements PreferredSizeWidget {
  const BackTitleBar({
    super.key,
    required this.title,
    this.subtitle,
    this.titleLeading,
    this.onBack,
    this.actions,
    this.backgroundColor,
    this.foregroundColor,
    this.large = false,
    this.titleWidget,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? titleLeading;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool large;

  /// Replaces the compact title, for bars with a tappable or rich title.
  final Widget? titleWidget;

  /// Replaces the back button.
  final Widget? leading;

  @override
  Size get preferredSize =>
      Size.fromHeight(large ? 56.0 + LargeTitle.maxHeight : 56.0);

  @override
  State<BackTitleBar> createState() => _BackTitleBarState();
}

class _BackTitleBarState extends State<BackTitleBar>
    with LargeTitleCollapse<BackTitleBar> {
  void _defaultBack() {
    final NavigatorState nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.maybePop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color fg = widget.foregroundColor ?? theme.colorScheme.onSurface;
    final bool showLarge = widget.large && !isCollapsed;
    final bool lightIcons = widget.foregroundColor != null
        ? ThemeData.estimateBrightnessForColor(fg) == Brightness.light
        : theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightIcons
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: BarButtonScope(
        color: widget.foregroundColor != null
            ? fg.withValues(alpha: 0.14)
            : theme.cardTheme.color ?? theme.colorScheme.surface,
        child: ColoredBox(
          color: widget.backgroundColor ?? theme.scaffoldBackgroundColor,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 56,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: NavigationToolbar(
                      middleSpacing: AppSpacing.sm,
                      leading: Center(
                        widthFactor: 1,
                        child:
                            widget.leading ??
                            IconCircleButton(
                              icon: const Icon(
                                Symbols.arrow_back_ios_new_rounded,
                                size: 20,
                              ),
                              iconColor: fg,
                              onPressed: widget.onBack ?? _defaultBack,
                              tooltip: 'Back',
                            ),
                      ),
                      middle: showLarge
                          ? null
                          : widget.titleWidget ?? _compactTitle(fg),
                      trailing: widget.actions == null
                          ? null
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: widget.actions!,
                            ),
                    ),
                  ),
                ),
                if (widget.large)
                  LargeTitle(
                    title: widget.title,
                    subtitle: widget.subtitle,
                    leading: widget.titleLeading,
                    visible: showLarge,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _compactTitle(Color fg) {
    // The bar has one height, so its text grows only a little.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (widget.titleLeading != null) ...<Widget>[
                widget.titleLeading!,
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  widget.title,
                  style:
                      (widget.subtitle == null
                              ? AppTypography.headlineMd
                              : AppTypography.headlineSm)
                          .copyWith(color: fg),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          if (widget.subtitle != null)
            Text(
              widget.subtitle!,
              style: AppTypography.bodySm.copyWith(
                color: widget.foregroundColor != null
                    ? fg.withValues(alpha: 0.7)
                    : context.mutedText,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
        ],
      ),
    );
  }
}
