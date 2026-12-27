import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../premium/domain/premium_plan.dart';

/// Short look at what Pro offers. When it comes is decided in `GuideRules`.
class ProPopup extends StatelessWidget {
  const ProPopup({super.key});

  static Future<void> show(BuildContext context) async {
    final bool? goOn = await showDialog<bool>(
      context: context,
      builder: (_) => const ProPopup(),
    );
    if (goOn == true && context.mounted) {
      await context.push<void>(AppRoutes.premium);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors doc = context.docColors;
    return AppDialog(
      title: 'Do more with Pro',
      onClose: () => Navigator.of(context).pop(),
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: doc.goldTint,
          borderRadius: AppRadii.roundedTile,
        ),
        child: Icon(
          Symbols.workspace_premium_rounded,
          fill: 1,
          size: 30,
          color: doc.goldText,
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final String feature in proFeatures.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: <Widget>[
                  Icon(Symbols.check_rounded, size: 18, color: doc.successText),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      feature,
                      style: AppTypography.bodyMd.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'See Pro',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}
