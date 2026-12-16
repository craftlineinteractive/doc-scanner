import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/segmented_pill.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_source.dart';
import '../../domain/split_plan.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../widgets/pdf_source_card.dart';
import '../widgets/split_mode_controls.dart';
import '../widgets/tool_sticky_footer.dart';

/// Split PDF screen supporting Ranges, Every N, Each page, and Pick pages.
class SplitPdfScreen extends ConsumerStatefulWidget {
  const SplitPdfScreen({
    super.key,
    this.initialSourceId,
    this.initialMode,
    this.initialState,
  });

  final String? initialSourceId;
  final SplitMode? initialMode;
  final String? initialState;

  @override
  ConsumerState<SplitPdfScreen> createState() => _SplitPdfScreenState();
}

class _SplitPdfScreenState extends ConsumerState<SplitPdfScreen> {
  PdfSource? _source;
  late SplitMode _mode;
  late final TextEditingController _rangesController;
  int _everyN = 3;
  final Set<int> _selectedPages = <int>{1, 2, 3};

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? SplitMode.ranges;
    _rangesController = TextEditingController(
      text: widget.initialState == 'rangesError'
          ? '15'
          : '1-3, 4-8, 9-12',
    );
    if (widget.initialState == 'everyN') _mode = SplitMode.everyN;
    if (widget.initialState == 'pickPages') _mode = SplitMode.extractSelected;

    final PdfSource? found = findPdfSourceById(ref, widget.initialSourceId);
    final List<PdfSource> sources =
        ref.read(pdfToolsRepositoryProvider).getSources();
    if (found != null) {
      _source = found;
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
    setState(() {
      _source = picked;
      _everyN = _everyN.clamp(1, (picked.pageCount - 1).clamp(1, 99));
      _selectedPages.removeWhere((int p) => p > picked.pageCount);
    });
  }

  @override
  void dispose() {
    _rangesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PdfSource? source = _source;
    if (source == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const BackTitleBar(title: 'Split PDF'),
        body: const SizedBox.shrink(),
      );
    }

    final SplitPlanResult plan = buildSplitPlan(
      _mode,
      source.pageCount,
      rangesInput: _rangesController.text,
      n: _everyN,
      selectedPages: _selectedPages.toList(),
    );
    final List<String> previewNames = plan.outputs
        .map((SplitOutput o) => o.fileName(source.baseName))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Split PDF'),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: <Widget>[
                PdfSourceCard(
                  source: source,
                  onChange: () => _pickSource(popIfCancelled: false),
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedPill<SplitMode>(
                  items: SplitMode.values,
                  selectedItem: _mode,
                  expandItems: true,
                  itemLabels: <SplitMode, String>{
                    for (final SplitMode m in SplitMode.values) m: m.label,
                  },
                  onSelected: (SplitMode m) => setState(() => _mode = m),
                ),
                const SizedBox(height: AppSpacing.md),
                SplitModeControls(
                  mode: _mode,
                  pageCount: source.pageCount,
                  rangesController: _rangesController,
                  everyN: _everyN,
                  selectedPages: _selectedPages,
                  plan: plan,
                  onRangesChanged: (_) => setState(() {}),
                  onEveryNChanged: (int v) => setState(() => _everyN = v),
                  onTogglePage: (int p) => setState(() {
                    if (_selectedPages.contains(p)) {
                      _selectedPages.remove(p);
                    } else {
                      _selectedPages.add(p);
                    }
                  }),
                  onSelectAllPages: () => setState(() {
                    _selectedPages
                      ..clear()
                      ..addAll(
                        List<int>.generate(source.pageCount, (int i) => i + 1),
                      );
                  }),
                  onClearPages: () => setState(_selectedPages.clear),
                ),
                if (previewNames.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  _OutputPreviewCard(fileNames: previewNames),
                ],
              ],
            ),
          ),
          ToolStickyFooter(
            buttonLabel: 'Split PDF',
            errorReason: plan.error,
            onPressed: plan.isValid
                ? () {
                    SimulatedJobDialog.run(
                      context,
                      ref,
                      label: 'Splitting PDF...',
                      pageCount: source.pageCount,
                      result: ToolResult(
                        title: previewNames.length == 1
                            ? 'PDF split'
                            : '${previewNames.length} files created',
                        fileNames: previewNames,
                        sizeLabel: source.sizeLabel,
                        pageCount: source.pageCount,
                      ),
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class _OutputPreviewCard extends StatelessWidget {
  const _OutputPreviewCard({required this.fileNames});

  final List<String> fileNames;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final List<String> shown = fileNames.take(5).toList();
    final int more = fileNames.length - shown.length;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        border: Border.all(color: docColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Output files',
            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final String name in shown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              ),
            ),
          if (more > 0)
            Text(
              '+ $more more',
              style: AppTypography.labelSm.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
        ],
      ),
    );
  }
}
