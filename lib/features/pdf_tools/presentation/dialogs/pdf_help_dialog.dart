import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Contextual Help Modal explaining key PDF tool operations matching Frame 4.
class PdfHelpDialog extends StatelessWidget {
  const PdfHelpDialog({super.key, required this.onGotIt});

  final VoidCallback onGotIt;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onGotIt,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (BuildContext context) => PdfHelpDialog(
        onGotIt: () {
          Navigator.of(context).pop();
          onGotIt();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'How to Use PDF Tools',
      icon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: context.docColors.surfaceSubdued,
          borderRadius: AppRadii.roundedTile,
        ),
        child: Icon(
          Symbols.help_center_rounded,
          size: 26,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Master key operations in your Doc Scanner mobile suite',
            style: AppTypography.bodyMd.copyWith(color: context.mutedText),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _HelpItem(
            number: '1',
            title: 'View & Navigate',
            desc:
                'Swipe pages smoothly or pinch with two fingers to zoom up to 400%.',
          ),
          const _HelpItem(
            number: '2',
            title: 'PDF Toolkit Hub',
            desc:
                'Tap ‘Toolkit’ on the bottom dock to merge multiple PDFs, extract pages, or reorder sheets.',
          ),
          const _HelpItem(
            number: '3',
            title: 'Convert & Export',
            desc:
                'Transform PDFs to high-res PNGs or raw OCR text, or package entire books into ZIP files.',
          ),
          const _HelpItem(
            number: '4',
            title: 'Search in Document',
            desc:
                'Tap the magnifying glass on top to highlight text occurrences with forward/backward jumps.',
          ),
          const _HelpItem(
            number: '5',
            title: '256-Bit Encryption',
            desc:
                'Protect proprietary contracts by tapping ‘Add Password’ before distributing externally.',
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(label: 'Got It, Let’s Start', onPressed: onGotIt),
      ],
    );
  }
}

class _HelpItem extends StatelessWidget {
  const _HelpItem({
    required this.number,
    required this.title,
    required this.desc,
  });

  final String number;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: docColors.surfaceSubdued,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: AppTypography.labelSm.copyWith(color: onSurface),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypography.headlineSm.copyWith(
                    fontSize: 15,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(desc, style: AppTypography.bodySm.copyWith(color: muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
