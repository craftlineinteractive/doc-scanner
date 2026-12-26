import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/account_providers.dart';
import '../../domain/account_rules.dart';
import '../widgets/delete_progress_dialog.dart';
import '../../../../core/theme/surface_theme.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({
    super.key,
    this.initialAcknowledged = false,
    this.initialConfirmed = false,
  });

  final bool initialAcknowledged;
  final bool initialConfirmed;

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _alsoDeleteDriveBackups = false;
  late bool _acknowledged;
  late bool _reauthenticated;

  @override
  void initState() {
    super.initState();
    _acknowledged = widget.initialAcknowledged;
    _reauthenticated = widget.initialConfirmed;
  }

  Future<void> _confirmAndRun() async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Delete account permanently?',
      message: 'Your account and subscription record will be removed.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Delete account',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    ref
        .read(deleteAccountControllerProvider.notifier)
        .startDeletion(
          DeleteAccountOptions(alsoDeleteDriveBackups: _alsoDeleteDriveBackups),
        );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => DeleteProgressDialog(
        onCompleted: () {
          Navigator.of(dialogContext).pop();
          if (mounted) {
            showAppSnackbar(context: context, message: 'Account deleted');
            context.go(AppRoutes.home);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AccountUser? user = ref.watch(accountUserProvider);
    final DeleteAccountState delState = ref.watch(
      deleteAccountControllerProvider,
    );
    final bool inProgress = delState.phase == DeleteAccountPhase.running;
    final bool canDelete = canConfirmDeletion(
      acknowledged: _acknowledged,
      reauthenticated: _reauthenticated,
      inProgress: inProgress,
    );
    final bool showProWarning =
        user != null && subscriptionWarningNeeded(user.plan);

    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(large: true, title: 'Delete account'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  Text(
                    'Delete your account?',
                    style: AppTypography.headlineLg.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: AppRadii.roundedCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'What happens',
                          style: AppTypography.headlineSm.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Will be deleted',
                          style: AppTypography.labelMd.copyWith(
                            color: doc.destructive,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const _BulletLine(
                          'Your account and email on our servers',
                        ),
                        const _BulletLine('Your subscription record'),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Will stay',
                          style: AppTypography.labelMd.copyWith(
                            color: doc.success,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const _BulletLine('Documents on this device'),
                        const _BulletLine(
                          'Backups already in your Google Drive unless you choose to delete them',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: AppRadii.roundedCard,
                    ),
                    child: AppSwitch(
                      title:
                          'Also delete my Doc Scanner backups from Google Drive',
                      value: _alsoDeleteDriveBackups,
                      onChanged: (bool v) =>
                          setState(() => _alsoDeleteDriveBackups = v),
                    ),
                  ),
                  if (showProWarning) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(
                      icon: Icon(Symbols.warning_amber_rounded),
                      title: 'Active Pro subscription',
                      subtitle:
                          'Deleting your account does not cancel your subscription. Cancel it in Google Play first to avoid further charges.',
                      isWarning: true,
                      subtitleMaxLines: 4,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  CheckboxListTile(
                    value: _acknowledged,
                    onChanged: (bool? v) =>
                        setState(() => _acknowledged = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      "I understand this can't be undone",
                      style: AppTypography.bodyMd.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SurfaceTheme(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: AppRadii.roundedCard,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  "Confirm it's you",
                                  style: AppTypography.headlineSm.copyWith(
                                    color: colors.onSurface,
                                  ),
                                ),
                              ),
                              if (_reauthenticated)
                                const StatusChip(
                                  label: 'Confirmed',
                                  variant: StatusChipVariant.success,
                                ),
                            ],
                          ),
                          if (!_reauthenticated) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            SecondaryButton(
                              label: 'Confirm with Google',
                              onPressed: () =>
                                  setState(() => _reauthenticated = true),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SecondaryButton(
                    label: 'Delete my account',
                    isDestructive: true,
                    onPressed: canDelete ? _confirmAndRun : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '•  ',
            style: AppTypography.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMd.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
