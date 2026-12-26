import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../buttons/icon_circle_button.dart';
import 'large_title_collapse.dart';
import 'pro_pill.dart';

/// Home top bar: round white buttons on the canvas and a large title that
/// folds into the bar when the content scrolls.
class AppTopBar extends StatefulWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.title = 'Doc Scanner',
    this.onMenuTap,
    this.onProTap,
    this.onSearchTap,
    this.onMoreTap,
    this.showProPill = true,
  });

  final String title;
  final VoidCallback? onMenuTap;
  final VoidCallback? onProTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onMoreTap;
  final bool showProPill;

  @override
  Size get preferredSize => const Size.fromHeight(60.0 + LargeTitle.maxHeight);

  @override
  State<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends State<AppTopBar>
    with LargeTitleCollapse<AppTopBar> {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: BarButtonScope(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        child: ColoredBox(
          color: theme.scaffoldBackgroundColor,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (widget.onMenuTap != null)
                        IconCircleButton(
                          icon: const Icon(Symbols.menu_rounded),
                          onPressed: widget.onMenuTap,
                          tooltip: 'Menu',
                        ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: isCollapsed
                            ? Text(
                                widget.title,
                                style: AppTypography.headlineMd.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (widget.showProPill) ...<Widget>[
                        ProPill(onTap: widget.onProTap),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      if (widget.onSearchTap != null)
                        IconCircleButton(
                          icon: const Icon(Symbols.search_rounded),
                          onPressed: widget.onSearchTap,
                          tooltip: 'Search',
                        ),
                      if (widget.onMoreTap != null)
                        IconCircleButton(
                          icon: const Icon(Symbols.more_horiz_rounded),
                          onPressed: widget.onMoreTap,
                          tooltip: 'More options',
                        ),
                    ],
                  ),
                ),
                LargeTitle(title: widget.title, visible: !isCollapsed),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
