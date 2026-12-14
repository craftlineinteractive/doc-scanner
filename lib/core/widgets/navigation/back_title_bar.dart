import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../app/routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../buttons/icon_circle_button.dart';

/// Standard top bar featuring a back button, title, optional subtitle/leading dot, and trailing actions.
class BackTitleBar extends StatelessWidget implements PreferredSizeWidget {
  const BackTitleBar({
    super.key,
    required this.title,
    this.subtitle,
    this.titleLeading,
    this.onBack,
    this.actions,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String title;
  final String? subtitle;
  final Widget? titleLeading;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context) {
    final Color fg = foregroundColor ?? Theme.of(context).colorScheme.onSurface;
    final Color bg =
        backgroundColor ??
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Container(
        color: bg,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 56,
            child: Row(
              children: <Widget>[
                IconCircleButton(
                  icon: const Icon(Symbols.arrow_back_rounded),
                  iconColor: fg,
                  onPressed: onBack ??
                      () {
                        final NavigatorState nav = Navigator.of(context);
                        if (nav.canPop()) {
                          nav.maybePop();
                        } else {
                          GoRouter.maybeOf(context)?.go(AppRoutes.home);
                        }
                      },
                  tooltip: 'Back',
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (titleLeading != null) ...<Widget>[
                            titleLeading!,
                            const SizedBox(width: AppSpacing.xs),
                          ],
                          Flexible(
                            child: Text(
                              title,
                              style: subtitle == null
                                  ? AppTypography.headlineMd.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w600,
                                    )
                                  : AppTypography.headlineSm.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w600,
                                    ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                    ],
                  ),
                ),
                ...?actions,
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
