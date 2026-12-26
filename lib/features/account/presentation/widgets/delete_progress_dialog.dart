import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../application/account_providers.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';

class DeleteProgressDialog extends ConsumerWidget {
  const DeleteProgressDialog({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<DeleteAccountState>(deleteAccountControllerProvider, (
      DeleteAccountState? prev,
      DeleteAccountState next,
    ) {
      if (prev?.phase != DeleteAccountPhase.done &&
          next.phase == DeleteAccountPhase.done) {
        onCompleted();
      }
    });

    final DeleteAccountState state = ref.watch(deleteAccountControllerProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    final int total = state.steps.isEmpty ? 1 : state.steps.length;
    final int doneCount = state.stepIndex.clamp(0, total);
    final String semanticsLabel = state.phase == DeleteAccountPhase.failed
        ? 'Account deletion failed at step ${state.stepIndex + 1} of $total'
        : 'Deleting account, step ${doneCount + 1} of $total';

    return PopScope(
      canPop: state.phase == DeleteAccountPhase.failed,
      child: Semantics(
        label: semanticsLabel,
        liveRegion: true,
        child: AppDialog(
          title: state.phase == DeleteAccountPhase.failed
              ? 'Deletion paused'
              : 'Deleting account',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < state.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _StepRow(
                    label: state.steps[i],
                    isDone: i < state.stepIndex,
                    isActive:
                        i == state.stepIndex &&
                        state.phase == DeleteAccountPhase.running,
                    isFailed:
                        i == state.stepIndex &&
                        state.phase == DeleteAccountPhase.failed,
                  ),
                ),
              if (state.phase == DeleteAccountPhase.failed &&
                  state.failureReason != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  state.failureReason!,
                  style: AppTypography.bodySm.copyWith(color: doc.destructive),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SecondaryButton(
                        label: 'Close',
                        onPressed: () {
                          ref
                              .read(deleteAccountControllerProvider.notifier)
                              .reset();
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Retry',
                        onPressed: () => ref
                            .read(deleteAccountControllerProvider.notifier)
                            .retry(),
                      ),
                    ),
                  ],
                ),
              ],
              if (state.phase == DeleteAccountPhase.running) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Please wait...',
                  style: AppTypography.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.isDone,
    required this.isActive,
    required this.isFailed,
  });

  final String label;
  final bool isDone;
  final bool isActive;
  final bool isFailed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors doc = context.docColors;

    final Widget leading;
    if (isDone) {
      leading = Icon(
        Symbols.check_circle_rounded,
        size: 20,
        color: doc.success,
      );
    } else if (isFailed) {
      leading = Icon(Symbols.error_rounded, size: 20, color: doc.destructive);
    } else if (isActive) {
      leading = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else {
      leading = Icon(
        Symbols.radio_button_unchecked_rounded,
        size: 20,
        color: colors.onSurfaceVariant,
      );
    }

    return Row(
      children: <Widget>[
        leading,
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMd.copyWith(
              color: isFailed ? doc.destructive : colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
