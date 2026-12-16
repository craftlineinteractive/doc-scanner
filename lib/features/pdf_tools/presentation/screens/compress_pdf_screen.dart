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
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/compression_estimator.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../widgets/pdf_source_card.dart';
import '../widgets/tool_sticky_footer.dart';

/// Compress PDF screen with Light/Recommended/Maximum levels and live savings.
class CompressPdfScreen extends ConsumerStatefulWidget {
  const CompressPdfScreen({
    super.key,
    this.initialSourceId,
    this.initialLevel,
    this.initialState,
  });

  final String? initialSourceId;
  final CompressionLevel? initialLevel;
  final String? initialState;

  @override
  ConsumerState<CompressPdfScreen> createState() => _CompressPdfScreenState();
}

class _CompressPdfScreenState extends ConsumerState<CompressPdfScreen> {
  PdfSource? _source;
  late CompressionLevel _level;
  bool _keepSearchable = true;

  @override
  void initState() {
    super.initState();
    _level = widget.initialLevel ?? CompressionLevel.recommended;
    if (widget.initialState == 'maximum') {
      _level = CompressionLevel.maximum;
    } else if (widget.initialState == 'alreadyOptimized') {
      _level = CompressionLevel.light;
    }

    final PdfSource? found = findPdfSourceById(ref, widget.initialSourceId);
    final List<PdfSource> sources =
        ref.read(pdfToolsRepositoryProvider).getSources();
    if (found != null) {
      _source = found;
    } else if (widget.initialState == 'alreadyOptimized' && sources.length > 2) {
      _source = sources[2];
    } else if (widget.initialState != null && sources.isNotEmpty) {
      _source = sources.length > 1 ? sources[1] : sources.first;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickSource(popIfCancelled: true);
      });
    }
  }

  Future<void> _pickSource({required bool popIfCancelled}) async {
    final PdfSource? picked = await PdfSourcePickerSheet.pickSingle(context);
    if (!mounted) return;
    if (picked == null) {
      if (popIfCancelled) {
        if (GoRouter.maybeOf(context)?.canPop() == true) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      }
      return;
    }
    setState(() => _source = picked);
  }

  @override
  Widget build(BuildContext context) {
    final PdfSource? source = _source;
    if (source == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const BackTitleBar(title: 'Compress PDF'),
        body: const SizedBox.shrink(),
      );
    }

    final double estimated = estimateCompressed(source.sizeMb, _level);
    final int savings = compressionSavingsPercent(source.sizeMb, estimated);
    final bool alreadyOpt =
        isAlreadyOptimized(source.sizeMb, estimated) ||
        widget.initialState == 'alreadyOptimized';
    final DocColors docColors = context.docColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Compress PDF'),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: <Widget>[
                PdfSourceCard(
                  source: source,
                  subtitleOverride: 'Current size ${source.sizeLabel}',
                  onChange: () => _pickSource(popIfCancelled: false),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final CompressionLevel level
                    in CompressionLevel.values) ...<Widget>[
                  _CompressionLevelCard(
                    level: level,
                    selected: _level == level,
                    estimatedLabel: formatPdfSizeMb(
                      estimateCompressed(source.sizeMb, level),
                    ),
                    onTap: () => setState(() => _level = level),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    borderRadius: AppRadii.roundedCard,
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        '${source.sizeLabel} → about ${formatPdfSizeMb(estimated)}',
                        style: AppTypography.headlineSm.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Saves $savings%',
                        style: AppTypography.labelMd.copyWith(
                          color: docColors.successText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppSwitch(
                  title: 'Keep text searchable',
                  value: _keepSearchable,
                  onChanged: (bool v) => setState(() => _keepSearchable = v),
                ),
                if (alreadyOpt) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  const InfoBanner(
                    title: 'Already optimised',
                    subtitle:
                        'This file is already well optimised. Compression may not reduce its size much.',
                    icon: Icon(Symbols.info_rounded),
                  ),
                ],
              ],
            ),
          ),
          ToolStickyFooter(
            buttonLabel: 'Compress PDF',
            onPressed: () {
              final String estLabel = formatPdfSizeMb(estimated);
              SimulatedJobDialog.run(
                context,
                ref,
                label: 'Compressing...',
                pageCount: source.pageCount,
                result: ToolResult(
                  title: 'PDF compressed',
                  fileNames: <String>['${source.baseName}_compressed.pdf'],
                  sizeLabel: estLabel,
                  pageCount: source.pageCount,
                  extraLine: 'Saved $savings% (${source.sizeLabel} to $estLabel)',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CompressionLevelCard extends StatelessWidget {
  const _CompressionLevelCard({
    required this.level,
    required this.selected,
    required this.estimatedLabel,
    required this.onTap,
  });

  final CompressionLevel level;
  final bool selected;
  final String estimatedLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return Semantics(
      button: true,
      selected: selected,
      label: '${level.label} compression, $estimatedLabel',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedCard,
        child: Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: selected ? docColors.primaryTint : surface,
            borderRadius: AppRadii.roundedCard,
            border: Border.all(
              color: selected ? primary : docColors.hairline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          level.label,
                          style: AppTypography.headlineSm.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        if (level == CompressionLevel.recommended)
                          const StatusChip(
                            label: 'Recommended',
                            variant: StatusChipVariant.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.description,
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (needsCompressionWarning(level)) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'Images may look softer',
                        style: AppTypography.labelSm.copyWith(
                          color: docColors.categoryAmber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                estimatedLabel,
                style: AppTypography.labelMd.copyWith(
                  color: primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
