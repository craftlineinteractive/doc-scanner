import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../drawer/application/drawer_providers.dart';

/// Info sheet explaining Google Drive link sharing and routing signed-out users to sign-in.
class GoogleDriveLinkSheet extends ConsumerWidget {
  const GoogleDriveLinkSheet({super.key});

  static Future<void> show(BuildContext context) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Share via Google Drive link',
      child: UncontrolledProviderScope(
        container: container,
        child: const GoogleDriveLinkSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DocColors docColors = context.docColors;
    final bool signedIn = ref.watch(drawerUserProvider) != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: docColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Symbols.cloud_sync_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Doc Scanner never stores your files on its own servers. '
                'To share a link, the file is uploaded to your own Google Drive '
                'and you control who can open it.',
                style: AppTypography.bodyMd.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: SecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PrimaryButton(
                label: 'Continue',
                onPressed: () {
                  final NavigatorState nav = Navigator.of(context);
                  nav.pop();
                  if (signedIn) {
                    showAppSnackbar(
                      context: nav.context,
                      message: 'Drive sharing is coming later',
                    );
                  } else {
                    GoRouter.maybeOf(nav.context)?.push(AppRoutes.signIn);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
