import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes.dart';
import '../../../features/system_states/domain/storage_check.dart';
import '../../stubs/stub_action.dart';
import '../buttons/primary_button.dart';
import '../buttons/text_action_button.dart';
import 'app_dialog.dart';

/// Dialog displayed when available storage is insufficient for an export, PDF job, or restore.
class LowStorageDialog extends StatelessWidget {
  const LowStorageDialog({super.key, required this.shortfall});

  final double shortfall;

  static Future<void> show(
    BuildContext context, {
    required double shortfall,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext _) => LowStorageDialog(shortfall: shortfall),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String needLabel = formatMb(shortfall);
    return AppDialog(
      title: 'Not enough storage space',
      content: Text(
        'Doc Scanner needs about $needLabel more. Free up space and try again.',
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PrimaryButton(
          label: 'Manage storage',
          onPressed: () {
            final GoRouter? router = GoRouter.maybeOf(context);
            final NavigatorState nav = Navigator.of(context);
            nav.pop();
            if (router != null) {
              router.push(AppRoutes.storage);
            } else {
              showStubNotice(
                nav.context,
                StubKind.openSettings,
                'Opening storage settings',
                preview: true,
              );
            }
          },
        ),
      ],
    );
  }
}
