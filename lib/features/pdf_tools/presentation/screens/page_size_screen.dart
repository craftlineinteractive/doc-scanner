import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../settings/application/settings_sub_providers.dart';
import '../../../settings/domain/pdf_defaults.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/inputs/segmented_pill.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/page_size_spec.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../widgets/page_size_preview.dart';
import '../widgets/pdf_source_card.dart';
import '../widgets/tool_sticky_footer.dart';
import '../../../../core/theme/doc_colors.dart';

/// Page size, orientation, margin, and content-fit configurator for a PDF.
class PageSizeScreen extends ConsumerStatefulWidget {
  const PageSizeScreen({super.key, this.initialSourceId, this.initialState});

  final String? initialSourceId;
  final String? initialState;

  @override
  ConsumerState<PageSizeScreen> createState() => _PageSizeScreenState();
}

class _PageSizeScreenState extends ConsumerState<PageSizeScreen> {
  PdfSource? _source;
  PageSizePreset _preset = PageSizePreset.a4;
  PdfPageOrientation _orientation = PdfPageOrientation.auto;
  PageFitMode _fitMode = PageFitMode.fit;
  PdfPageMargin _margin = PdfPageMargin.small;
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;

  @override
  void initState() {
    super.initState();
    final PdfDefaults defaults = ref.read(pdfDefaultsProvider);
    final bool customErr = widget.initialState == 'customError';
    if (customErr) {
      _preset = PageSizePreset.custom;
    } else {
      _preset = switch (defaults.pageSize) {
        PdfDefaultPageSize.a4 => PageSizePreset.a4,
        PdfDefaultPageSize.letter => PageSizePreset.letter,
        PdfDefaultPageSize.legal => PageSizePreset.legal,
        PdfDefaultPageSize.original => PageSizePreset.a4,
      };
      _orientation = switch (defaults.orientation) {
        PdfDefaultOrientation.auto => PdfPageOrientation.auto,
        PdfDefaultOrientation.portrait => PdfPageOrientation.portrait,
        PdfDefaultOrientation.landscape => PdfPageOrientation.landscape,
      };
      _margin = switch (defaults.margin) {
        PdfDefaultMargin.none => PdfPageMargin.none,
        PdfDefaultMargin.small => PdfPageMargin.small,
        PdfDefaultMargin.large => PdfPageMargin.large,
      };
    }
    _widthController = TextEditingController(text: customErr ? '20' : '210');
    _heightController = TextEditingController(text: '297');

    final PdfSource? found = findPdfSourceById(ref, widget.initialSourceId);
    final List<PdfSource> sources = ref
        .read(pdfToolsRepositoryProvider)
        .getSources();
    if (found != null) {
      _source = found;
    } else if (widget.initialState != null && sources.isNotEmpty) {
      _source = sources.first;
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
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PdfSource? source = _source;
    if (source == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: const BackTitleBar(title: 'Page Size'),
        body: const SizedBox.shrink(),
      );
    }

    final CustomSizeValidation customVal = validateCustomSize(
      _widthController.text,
      _heightController.text,
    );
    final bool isCustom = _preset == PageSizePreset.custom;
    final String? error = isCustom
        ? (customVal.widthError ?? customVal.heightError)
        : null;
    final PureSize activeMm = isCustom && customVal.isValid
        ? PureSize(customVal.widthMm!, customVal.heightMm!)
        : _preset.mmSize;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Page Size'),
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
                PageSizePreview(
                  pageMm: activeMm,
                  margin: _margin,
                  orientation: _orientation,
                  fitMode: _fitMode,
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Page size', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final PageSizePreset p in PageSizePreset.values)
                      ChoiceChip(
                        label: Text(p.label),
                        selected: _preset == p,
                        onSelected: (_) => setState(() => _preset = p),
                      ),
                  ],
                ),
                if (isCustom) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: AppTextField(
                          controller: _widthController,
                          label: 'Width (mm)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          errorText: customVal.widthError,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppTextField(
                          controller: _heightController,
                          label: 'Height (mm)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          errorText: customVal.heightError,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text('Orientation', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                SegmentedPill<PdfPageOrientation>(
                  items: PdfPageOrientation.values,
                  selectedItem: _orientation,
                  expandItems: true,
                  itemLabels: <PdfPageOrientation, String>{
                    for (final PdfPageOrientation o
                        in PdfPageOrientation.values)
                      o: o.label,
                  },
                  onSelected: (PdfPageOrientation o) =>
                      setState(() => _orientation = o),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Content fit', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                SegmentedPill<PageFitMode>(
                  items: PageFitMode.values,
                  selectedItem: _fitMode,
                  expandItems: true,
                  itemLabels: <PageFitMode, String>{
                    for (final PageFitMode f in PageFitMode.values) f: f.label,
                  },
                  onSelected: (PageFitMode f) => setState(() => _fitMode = f),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _fitMode.description,
                  style: AppTypography.bodySm.copyWith(
                    color: context.mutedText,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Margins', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final PdfPageMargin m in PdfPageMargin.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: _margin == m,
                        onSelected: (_) => setState(() => _margin = m),
                      ),
                  ],
                ),
              ],
            ),
          ),
          ToolStickyFooter(
            buttonLabel: 'Apply page size',
            errorReason: error,
            onPressed: error == null
                ? () {
                    SimulatedJobDialog.run(
                      context,
                      ref,
                      label: 'Applying page size...',
                      pageCount: source.pageCount,
                      result: ToolResult(
                        title: 'Page size updated',
                        fileNames: <String>[
                          '${source.baseName}_${_preset.label}.pdf',
                        ],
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
