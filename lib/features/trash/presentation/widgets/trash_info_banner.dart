import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';

/// Top informational banner for the Trash view.
class TrashInfoBanner extends StatelessWidget {
  const TrashInfoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: docColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 12,
            backgroundColor: Theme.of(context).cardTheme.color ?? Colors.white,
            child: Icon(
              Symbols.schedule_rounded,
              color: primary,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Items in Trash are deleted automatically after 30 days.',
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w400,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
