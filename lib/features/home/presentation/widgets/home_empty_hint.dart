import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../sheets/add_document_sheet.dart';

/// Compact inline guidance card displayed under Home's Documents header when
/// the user has zero documents (no illustration and no privacy footer).
class HomeEmptyHint extends StatelessWidget {
  const HomeEmptyHint({super.key, this.onCameraTap, this.onImportTap});

  final VoidCallback? onCameraTap;
  final VoidCallback? onImportTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPaddingLg,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            AppStrings.scanFirstDoc,
            style: AppTypography.headlineSm.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Digitize receipts, ID cards, notes, or import existing files effortlessly.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          _HintActionRow(
            icon: Symbols.photo_camera_rounded,
            iconColor: colors.primary,
            iconBg: docColors.primaryTint,
            label: AppStrings.hintCamera,
            onTap: onCameraTap ?? () => context.push(AppRoutes.camera),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HintActionRow(
            icon: Symbols.add_photo_alternate_rounded,
            iconColor: docColors.success,
            iconBg: docColors.successTint,
            label: AppStrings.hintPlus,
            onTap: onImportTap ?? () => AddDocumentSheet.show(context),
          ),
        ],
      ),
    );
  }
}

class _HintActionRow extends StatelessWidget {
  const _HintActionRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedInput,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.roundedInput,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: iconColor),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.bodyMd.copyWith(
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const Icon(
                    Symbols.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
