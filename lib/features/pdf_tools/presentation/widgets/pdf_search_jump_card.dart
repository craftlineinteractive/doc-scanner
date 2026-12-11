import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../domain/pdf_search_match.dart';

/// Floating snippet action card with Jump button matching Frame 3.
class PdfSearchJumpCard extends StatelessWidget {
  const PdfSearchJumpCard({
    super.key,
    required this.match,
    required this.totalMatches,
    required this.onJump,
  });

  final PdfSearchMatch match;
  final int totalMatches;
  final VoidCallback onJump;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final DocColors docColors = context.docColors;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? docColors.surfaceSubdued : AppColors.textPrimary,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: docColors.hairline) : null,
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Match ${match.matchIndex + 1} of $totalMatches (Page ${match.pageIndex + 1})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? Theme.of(context).colorScheme.primary
                        : const Color(0xFFC3C0FF),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  match.snippet,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onJump,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.docColors.accentButton,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              visualDensity: VisualDensity.compact,
            ),
            child: const Text(
              'Jump',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
