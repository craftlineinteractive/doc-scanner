import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../ocr_languages/application/ocr_language_providers.dart';
import '../../../ocr_languages/domain/ocr_language.dart';
import '../../../ocr_languages/presentation/sheets/language_picker_sheet.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/chips/status_chip.dart';

/// Modal dialog introducing OCR text recognition mode.
class OcrModeDialog extends ConsumerWidget {
  const OcrModeDialog({super.key, this.onContinue});

  final VoidCallback? onContinue;

  static Future<void> show(BuildContext context, {VoidCallback? onContinue}) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => OcrModeDialog(onContinue: onContinue),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OcrLanguage selectedLanguage = ref.watch(selectedOcrLanguageProvider);

    return AppDialog(
      title: 'OCR Recognition',
      icon: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.docColors.surfaceSubdued,
              borderRadius: AppRadii.roundedTile,
            ),
            child: Icon(
              Symbols.find_in_page_rounded,
              color: Theme.of(context).colorScheme.onSurface,
              size: 26,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const Flexible(
            child: StatusChip(
              label: 'Edge AI Model',
              variant: StatusChipVariant.success,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Convert scans into editable, searchable text',
            style: AppTypography.bodyMd.copyWith(color: context.mutedText),
          ),
          const SizedBox(height: AppSpacing.md),
          SheetOptionTile(
            icon: Symbols.translate_rounded,
            label: selectedLanguage.englishName,
            subtitle: 'OCR language',
            onTap: () => LanguagePickerSheet.show(context),
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextActionButton(
          label: 'Continue',
          onPressed: () {
            Navigator.of(context).pop();
            onContinue?.call();
          },
        ),
      ],
    );
  }
}
