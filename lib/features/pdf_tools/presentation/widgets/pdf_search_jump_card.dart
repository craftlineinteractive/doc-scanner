import 'package:flutter/material.dart';
import '../../domain/pdf_search_match.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';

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
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: AppRadii.roundedCard,
        boxShadow: AppShadows.floating,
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
                  style: AppTypography.labelSm.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  match.snippet,
                  style: AppTypography.bodySm.copyWith(
                    color: scheme.onSurfaceVariant,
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
            child: Text('Jump', style: AppTypography.labelSm),
          ),
        ],
      ),
    );
  }
}
