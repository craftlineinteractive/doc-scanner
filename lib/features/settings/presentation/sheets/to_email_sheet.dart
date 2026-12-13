import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/settings_sub_providers.dart';
import '../../domain/email_rules.dart';

/// Bottom sheet allowing the user to send a document to a saved email address.
class ToEmailSheet extends ConsumerStatefulWidget {
  const ToEmailSheet({
    super.key,
    required this.documentTitle,
    required this.sizeMb,
  });

  final String documentTitle;
  final double sizeMb;

  static Future<void> show(
    BuildContext context, {
    required String documentTitle,
    required double sizeMb,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      isScrollControlled: true,
      child: ToEmailSheet(documentTitle: documentTitle, sizeMb: sizeMb),
    );
  }

  @override
  ConsumerState<ToEmailSheet> createState() => _ToEmailSheetState();
}

class _ToEmailSheetState extends ConsumerState<ToEmailSheet> {
  String? _selectedId;
  String _format = 'PDF';

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final List<SavedEmail> emails = ref.watch(savedEmailsProvider);
    final SavedEmail? activeEmail = emails.isEmpty
        ? null
        : emails.firstWhere(
            (SavedEmail e) => e.id == _selectedId,
            orElse: () => emails.firstWhere(
              (SavedEmail e) => e.isDefault,
              orElse: () => emails.first,
            ),
          );
    final bool overLimit = widget.sizeMb > 20.0;
    final String sizeText = widget.sizeMb < 1.0
        ? '${(widget.sizeMb * 1024).round()} KB'
        : '${widget.sizeMb.toStringAsFixed(1)} MB';

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.xs,
          AppSpacing.screenMargin,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Send to Email',
                        style: AppTypography.headlineSm.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.documentTitle} · $sizeText',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconCircleButton(
                  icon: const Icon(Symbols.close_rounded),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (overLimit) ...<Widget>[
              const InfoBanner(
                icon: Icon(Symbols.warning_rounded),
                isWarning: true,
                title: 'Large attachment',
                subtitle:
                    'Attachment exceeds 20 MB. Consider compressing the PDF before sending.',
                subtitleMaxLines: 2,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: <Widget>[
                Text(
                  'Recipient',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push(AppRoutes.savedEmails);
                  },
                  child: const Text('Manage addresses'),
                ),
              ],
            ),
            if (emails.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SecondaryButton(
                  label: 'Add an email address',
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('${AppRoutes.savedEmails}?state=add');
                  },
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedCard,
                  border: Border.all(color: docColors.hairline),
                ),
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < emails.length; i++) ...<Widget>[
                      if (i > 0) Divider(height: 1, color: docColors.hairline),
                      RadioTile<String>(
                        title: emails[i].address,
                        value: emails[i].id,
                        groupValue: activeEmail?.id ?? '',
                        trailing: emails[i].isDefault
                            ? const StatusChip(label: 'Default')
                            : null,
                        onChanged: (String? v) {
                          if (v != null) setState(() => _selectedId = v);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Format',
              style: AppTypography.labelSm.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                for (final String fmt in <String>['PDF', 'JPG']) ...<Widget>[
                  ChoiceChip(
                    label: Text(fmt),
                    selected: _format == fmt,
                    onSelected: (_) => setState(() => _format = fmt),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Send $_format',
              onPressed: activeEmail == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      showAppSnackbar(
                        context: context,
                        message:
                            'Sent $_format to ${activeEmail.address} (simulated)',
                      );
                    },
            ),
          ],
        ),
      ),
    );
  }
}
