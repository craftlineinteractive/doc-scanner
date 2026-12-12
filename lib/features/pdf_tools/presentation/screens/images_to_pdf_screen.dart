import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/inputs/segmented_pill.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../export/domain/file_name_validator.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/compression_estimator.dart';
import '../../domain/images_to_pdf_spec.dart';
import '../../domain/page_size_spec.dart';
import '../../domain/tool_job.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../sheets/image_picker_sheet.dart';
import '../widgets/images_order_row.dart';
import '../widgets/tool_sticky_footer.dart';

/// Converts a reorderable list of mock images into a PDF.
class ImagesToPdfScreen extends ConsumerStatefulWidget {
  const ImagesToPdfScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<ImagesToPdfScreen> createState() => _ImagesToPdfScreenState();
}

class _ImagesToPdfScreenState extends ConsumerState<ImagesToPdfScreen> {
  final List<ImageItem> _images = <ImageItem>[];
  ImagesToPdfOptions _options = const ImagesToPdfOptions();
  final TextEditingController _nameController = TextEditingController(
    text: 'Scan_Images',
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialState == 'seeded6') {
      _images.addAll(
        ref.read(pdfToolsRepositoryProvider).getMockImages().take(6),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addImages() async {
    final List<ImageItem>? picked = await ImagePickerSheet.pick(
      context,
      existingCount: _images.length,
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      setState(() => _images.addAll(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? imgError = validateImages(_images);
    final NameValidationResult nameVal = FileNameValidator.validate(
      _nameController.text,
    );
    final String? error = imgError ?? nameVal.errorMessage;
    final double estMb = estimateImagesPdfMb(_images, _options.quality);
    final DocColors docColors = context.docColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Image to PDF'),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Images (${_images.length})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineSm.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      width: 150,
                      child: SecondaryButton(
                        label: 'Add images',
                        icon: const Icon(Symbols.add_rounded, size: 18),
                        onPressed: _addImages,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_images.isNotEmpty)
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _images.length,
                    onReorderItem: (int oldIndex, int newIndex) {
                      setState(() {
                        final ImageItem moved = _images.removeAt(oldIndex);
                        _images.insert(newIndex, moved);
                      });
                    },
                    itemBuilder: (BuildContext context, int index) {
                      final ImageItem item = _images[index];
                      return ImagesOrderRow(
                        key: ValueKey<String>('${item.id}_$index'),
                        index: index,
                        image: item,
                        onRemove: () => setState(() => _images.removeAt(index)),
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text('Page size', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final ImagesPageSize s in ImagesPageSize.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _options.pageSize == s,
                        onSelected: (_) => setState(
                          () => _options = _options.copyWith(pageSize: s),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Orientation', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                SegmentedPill<PdfPageOrientation>(
                  items: PdfPageOrientation.values,
                  selectedItem: _options.orientation,
                  expandItems: true,
                  itemLabels: <PdfPageOrientation, String>{
                    for (final PdfPageOrientation o in PdfPageOrientation.values)
                      o: o.label,
                  },
                  onSelected: (PdfPageOrientation o) => setState(
                    () => _options = _options.copyWith(orientation: o),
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
                        selected: _options.margin == m,
                        onSelected: (_) => setState(
                          () => _options = _options.copyWith(margin: m),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Quality', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final ImagePdfQuality q in ImagePdfQuality.values)
                      ChoiceChip(
                        label: Text(
                          '${q.label} · ${formatPdfSizeMb(estimateImagesPdfMb(_images, q))}',
                        ),
                        selected: _options.quality == q,
                        onSelected: (_) => setState(
                          () => _options = _options.copyWith(quality: q),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: docColors.primaryTint,
                    borderRadius: AppRadii.roundedCard,
                  ),
                  child: Text(
                    '${_images.length} ${_images.length == 1 ? 'image' : 'images'} • '
                    'about ${formatPdfSizeMb(estMb)}',
                    style: AppTypography.labelMd.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _nameController,
                  label: 'File name',
                  hintText: 'Scan_Images',
                  errorText: nameVal.errorMessage,
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          '.pdf',
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          ToolStickyFooter(
            buttonLabel: 'Create PDF',
            errorReason: error,
            onPressed: error == null
                ? () {
                    SimulatedJobDialog.run(
                      context,
                      ref,
                      label: 'Creating PDF...',
                      pageCount: _images.length,
                      result: ToolResult(
                        title: 'PDF created',
                        fileNames: <String>['${nameVal.trimmed}.pdf'],
                        sizeLabel: formatPdfSizeMb(estMb),
                        pageCount: _images.length,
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
