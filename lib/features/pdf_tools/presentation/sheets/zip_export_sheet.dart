import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/inputs/radio_tile.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../export/domain/file_name_validator.dart';
import '../../domain/compression_estimator.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../../domain/zip_estimator.dart';
import '../dialogs/simulated_job_dialog.dart';

/// Bottom sheet configuring and launching a simulated ZIP archive export.
class ZipExportSheet extends ConsumerStatefulWidget {
  const ZipExportSheet({super.key, required this.source});

  final PdfSource source;

  static Future<void> show(
    BuildContext context, {
    required PdfSource source,
  }) {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Export as ZIP',
      isScrollControlled: true,
      child: UncontrolledProviderScope(
        container: container,
        child: ZipExportSheet(source: source),
      ),
    );
  }

  @override
  ConsumerState<ZipExportSheet> createState() => _ZipExportSheetState();
}

class _ZipExportSheetState extends ConsumerState<ZipExportSheet> {
  ZipContent _content = ZipContent.pagesJpg;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: '${widget.source.baseName}_archive',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NameValidationResult nameVal = FileNameValidator.validate(
      _nameController.text,
    );
    final double estMb = estimateZipMb(
      widget.source.pageCount,
      widget.source.sizeMb,
      _content,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '${widget.source.name} • ${widget.source.summaryLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final ZipContent option in ZipContent.values)
            RadioTile<ZipContent>(
              title: option.label,
              subtitle: formatPdfSizeMb(
                estimateZipMb(
                  widget.source.pageCount,
                  widget.source.sizeMb,
                  option,
                ),
              ),
              value: option,
              groupValue: _content,
              onChanged: (ZipContent? v) {
                if (v != null) setState(() => _content = v);
              },
            ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _nameController,
            label: 'Archive name',
            errorText: nameVal.errorMessage,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '.zip',
                    style: AppTypography.labelMd.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'A ZIP archive can hold many files in one',
            style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Create ZIP',
                  onPressed: nameVal.isValid
                      ? () {
                          final NavigatorState nav = Navigator.of(context);
                          nav.pop();
                          SimulatedJobDialog.run(
                            nav.context,
                            ref,
                            label: 'Creating ZIP...',
                            pageCount: widget.source.pageCount,
                            result: ToolResult(
                              title: 'ZIP created',
                              fileNames: <String>['${nameVal.trimmed}.zip'],
                              sizeLabel: formatPdfSizeMb(estMb),
                              pageCount: widget.source.pageCount,
                            ),
                          );
                        }
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
