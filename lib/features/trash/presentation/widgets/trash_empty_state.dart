import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_radii.dart';

/// Empty state illustration and message displayed when the Trash container is empty.
class TrashEmptyState extends StatelessWidget {
  const TrashEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: AppRadii.roundedCard,
              ),
              alignment: Alignment.center,
              child: Icon(Symbols.delete_rounded, color: muted, size: 44),
            ),
            const SizedBox(height: 24),
            Text(
              'Trash is empty',
              style: AppTypography.headlineMd.copyWith(color: onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              'Deleted documents appear here for 30 days.',
              style: AppTypography.bodyMd.copyWith(color: muted, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
