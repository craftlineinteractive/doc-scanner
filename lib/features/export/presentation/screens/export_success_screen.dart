import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/export_controller.dart';
import '../../domain/export_format.dart';
import '../../domain/export_job.dart';
import '../../domain/export_options.dart';
import '../widgets/export_success_drive_card.dart';

/// Full-screen confirmation after a completed export with open, share, and Drive card.
class ExportSuccessScreen extends ConsumerStatefulWidget {
  const ExportSuccessScreen({super.key, this.initialDestination});

  final ExportDestination? initialDestination;

  @override
  ConsumerState<ExportSuccessScreen> createState() =>
      _ExportSuccessScreenState();
}

class _ExportSuccessScreenState extends ConsumerState<ExportSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkController;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: AppDurations.normal,
    )..forward();
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ExportJobState job = ref.watch(exportControllerProvider);
    final ExportResult result = job is ExportSuccess
        ? job.result
        : ExportResult(
            fileName: 'Rent_Agreement_2026.pdf',
            sizeLabel: '3.4 MB',
            pageCount: 12,
            format: ExportFormat.pdf,
            destination: widget.initialDestination ?? ExportDestination.device,
          );
    final DocColors docColors = context.docColors;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final String pagesText = result.pageCount == 1
        ? '1 page'
        : '${result.pageCount} pages';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: 'Export',
        onBack: () => context.go(AppRoutes.home),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  ScaleTransition(
                    scale: disableAnimations
                        ? const AlwaysStoppedAnimation<double>(1.0)
                        : CurvedAnimation(
                            parent: _checkController,
                            curve: Curves.easeOutBack,
                          ),
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: docColors.successTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: docColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Symbols.check_rounded,
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Exported successfully',
                    style: AppTypography.headlineLg.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    result.fileName,
                    style: AppTypography.headlineSm.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${result.sizeLabel} • $pagesText',
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardTheme.color,
                      borderRadius: AppRadii.roundedInput,
                      border: Border.all(color: docColors.hairline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Symbols.folder_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            result.locationLabel,
                            style: AppTypography.bodyMd.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        IconCircleButton(
                          icon: const Icon(
                            Symbols.content_copy_rounded,
                            size: 18,
                          ),
                          tooltip: 'Copy path',
                          onPressed: () => showAppSnackbar(
                            context: context,
                            message: 'Path copied',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: PrimaryButton(
                          label: 'Open',
                          onPressed: () => showAppSnackbar(
                            context: context,
                            message: 'Opening files is coming later',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: SecondaryButton(
                          label: 'Share',
                          onPressed: () => showAppSnackbar(
                            context: context,
                            message: 'Share is coming later',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextActionButton(
                    label: 'Back to home',
                    onPressed: () {
                      ref.read(exportControllerProvider.notifier).reset();
                      context.go(AppRoutes.home);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ExportSuccessDriveCard(
                    alreadyQueued:
                        result.destination == ExportDestination.drive,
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
