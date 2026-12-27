import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../constants/app_durations.dart';
import '../../stubs/stub_action.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';
import '../buttons/primary_button.dart';
import '../buttons/secondary_button.dart';
import '../buttons/text_action_button.dart';
import 'app_snackbar.dart';
import '../../theme/app_colors.dart';

/// Shared success confirmation layout used by Export and PDF Tools results.
class ToolResultView extends StatefulWidget {
  const ToolResultView({
    super.key,
    required this.heading,
    required this.fileNames,
    required this.sizeLabel,
    required this.pageCount,
    required this.locationLabel,
    required this.onBackToHome,
    this.extraLine,
    this.footer,
    this.onOpen,
    this.onShare,
  });

  final String heading;
  final List<String> fileNames;
  final String sizeLabel;
  final int pageCount;
  final String locationLabel;
  final VoidCallback onBackToHome;
  final String? extraLine;
  final Widget? footer;

  /// What the buttons do with a real result.
  final VoidCallback? onOpen;
  final VoidCallback? onShare;

  @override
  State<ToolResultView> createState() => _ToolResultViewState();
}

class _ToolResultViewState extends State<ToolResultView>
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
    final DocColors docColors = context.docColors;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final String pagesText = widget.pageCount == 1
        ? '1 page'
        : '${widget.pageCount} pages';
    final bool multiFile = widget.fileNames.length > 1;

    return SafeArea(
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
                        color: AppColors.success,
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
                  widget.heading,
                  style: AppTypography.headlineLg.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (!multiFile && widget.fileNames.isNotEmpty)
                  Text(
                    widget.fileNames.first,
                    style: AppTypography.headlineSm.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                if (multiFile) ...<Widget>[
                  Text(
                    '${widget.fileNames.length} files created',
                    style: AppTypography.headlineSm.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MultiFileList(fileNames: widget.fileNames),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${widget.sizeLabel} • $pagesText',
                  style: AppTypography.bodyMd.copyWith(
                    color: context.mutedText,
                  ),
                ),
                if (widget.extraLine != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.extraLine!,
                    style: AppTypography.labelMd.copyWith(
                      color: docColors.successText,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                _LocationChip(locationLabel: widget.locationLabel),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: PrimaryButton(
                        label: 'Open',
                        onPressed:
                            widget.onOpen ??
                            () => showStubNotice(
                              context,
                              StubKind.filePicker,
                              'Opening files',
                            ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SecondaryButton(
                        label: 'Share',
                        onPressed:
                            widget.onShare ??
                            () => showStubNotice(
                              context,
                              StubKind.share,
                              'Share',
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextActionButton(
                  label: 'Back to home',
                  onPressed: widget.onBackToHome,
                ),
                if (widget.footer != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  widget.footer!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MultiFileList extends StatelessWidget {
  const _MultiFileList({required this.fileNames});

  final List<String> fileNames;

  @override
  Widget build(BuildContext context) {
    final List<String> shown = fileNames.take(5).toList();
    final int remaining = fileNames.length - shown.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final String name in shown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySm.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          if (remaining > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '+ $remaining more',
                style: AppTypography.labelSm.copyWith(color: context.mutedText),
              ),
            ),
        ],
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.locationLabel});

  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedInput,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Symbols.folder_rounded, size: 18, color: context.mutedText),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              locationLabel,
              style: AppTypography.bodyMd.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconCircleButton(
            icon: const Icon(Symbols.content_copy_rounded, size: 18),
            tooltip: 'Copy path',
            onPressed: () =>
                showAppSnackbar(context: context, message: 'Path copied'),
          ),
        ],
      ),
    );
  }
}
