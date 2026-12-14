import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../export/domain/file_name_validator.dart';
import '../../domain/compression_estimator.dart';
import '../../domain/page_size_spec.dart';
import '../../domain/text_pagination.dart';
import '../../domain/tool_job.dart';
import '../../domain/tool_limits.dart';
import '../dialogs/simulated_job_dialog.dart';
import '../widgets/tool_sticky_footer.dart';

const String _kSampleText =
    'Meeting Summary — Q3 Roadmap\n\n'
    '1. On-device OCR pipeline reached 99.4% accuracy on printed English invoices.\n'
    '2. PDF Tools hub now groups Organise, Optimise, Create, and Convert actions.\n'
    '3. Cloud backup stays strictly scoped to the user Google Drive app folder.';

/// Converts user-entered plain text into a paginated PDF preview.
class TextToPdfScreen extends ConsumerStatefulWidget {
  const TextToPdfScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<TextToPdfScreen> createState() => _TextToPdfScreenState();
}

class _TextToPdfScreenState extends ConsumerState<TextToPdfScreen> {
  late final TextEditingController _textController;
  final TextEditingController _nameController = TextEditingController(
    text: 'Text_Document',
  );
  TextPdfFontSize _fontSize = TextPdfFontSize.medium;
  TextPdfPageSize _pageSize = TextPdfPageSize.a4;
  PdfPageMargin _margin = PdfPageMargin.small;
  String _previewText = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final String initial = widget.initialState == 'seeded'
        ? List<String>.filled(20, _kSampleText).join('\n\n')
        : '';
    _textController = TextEditingController(text: initial);
    _previewText = initial;
  }

  void _onTextChanged(String raw) {
    final String cleaned = stripControlCharacters(raw);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _previewText = cleaned);
    });
    setState(() {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _textController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String rawText = _textController.text;
    final String? textError = validatePdfText(rawText);
    final NameValidationResult nameVal = FileNameValidator.validate(
      _nameController.text,
    );
    final String? error = textError ?? nameVal.errorMessage;
    final int pages = estimateTextPages(rawText.length, _fontSize);
    final DocColors docColors = context.docColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Text to PDF'),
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
                        '${rawText.length}/${PdfToolLimits.maxTextChars}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSm.copyWith(
                          color: rawText.length > PdfToolLimits.maxTextChars
                              ? docColors.destructiveText
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    TextActionButton(
                      label: 'Import .txt',
                      onPressed: () => showStubNotice(
                        context,
                        StubKind.filePicker,
                        'Importing files',
                        plural: true,
                      ),
                    ),
                  ],
                ),
                AppTextField(
                  controller: _textController,
                  hintText: 'Paste or type text to turn into a PDF...',
                  maxLines: 6,
                  errorText: textError,
                  onChanged: _onTextChanged,
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Font size', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final TextPdfFontSize f in TextPdfFontSize.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: _fontSize == f,
                        onSelected: (_) => setState(() => _fontSize = f),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Page size', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final TextPdfPageSize p in TextPdfPageSize.values)
                      ChoiceChip(
                        label: Text(p.label),
                        selected: _pageSize == p,
                        onSelected: (_) => setState(() => _pageSize = p),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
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
                const SizedBox(height: AppSpacing.md),
                Text(
                  'About $pages ${pages == 1 ? 'page' : 'pages'}',
                  style: AppTypography.labelMd.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 120,
                  padding: EdgeInsets.all(_margin.mm * 0.6 + 8),
                  decoration: BoxDecoration(
                    // Paper preview stays white to reflect exported PDF page.
                    color: AppColors.surface,
                    borderRadius: AppRadii.roundedCard,
                    border: Border.all(color: docColors.hairline),
                    boxShadow: AppShadows.level1,
                  ),
                  child: Text(
                    _previewText.trim().isEmpty
                        ? 'First page preview appears here...'
                        : _previewText,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: _fontSize == TextPdfFontSize.small
                          ? 10
                          : (_fontSize == TextPdfFontSize.large ? 14 : 12),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _nameController,
                  label: 'File name',
                  hintText: 'Text_Document',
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
                      pageCount: pages,
                      result: ToolResult(
                        title: 'PDF created',
                        fileNames: <String>['${nameVal.trimmed}.pdf'],
                        sizeLabel: formatPdfSizeMb(pages * 0.04),
                        pageCount: pages,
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
