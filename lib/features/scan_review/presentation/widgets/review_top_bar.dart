import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';

/// Top bar for Review Scan screen with back button, editable document title, and rename trigger.
class ReviewTopBar extends StatelessWidget {
  const ReviewTopBar({
    super.key,
    required this.docName,
    required this.onBack,
    required this.onRename,
  });

  final String docName;
  final VoidCallback onBack;
  final VoidCallback onRename;

  @override
  Widget build(BuildContext context) {
    return BackTitleBar(
      title: docName,
      onBack: onBack,
      titleWidget: InkWell(
        onTap: onRename,
        borderRadius: AppRadii.roundedMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  docName,
                  style: AppTypography.headlineSm.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Symbols.edit_rounded, size: 16, color: context.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}
