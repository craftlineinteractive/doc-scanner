import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Top informational banner for the Trash view.
class TrashInfoBanner extends StatelessWidget {
  const TrashInfoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: <Widget>[
          Icon(Symbols.schedule_rounded, color: context.mutedText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Items in Trash are deleted automatically after 30 days.',
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}
