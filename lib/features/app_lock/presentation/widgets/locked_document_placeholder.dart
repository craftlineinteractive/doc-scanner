import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';

/// Tinted lock placeholder replacing document thumbnails when a document is locked.
class LockedDocumentPlaceholder extends StatelessWidget {
  const LockedDocumentPlaceholder({super.key, this.iconSize = 24});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    return Container(
      decoration: BoxDecoration(
        color: docColors.primaryTint,
        borderRadius: AppRadii.roundedInput,
        border: Border.all(color: docColors.hairline),
      ),
      child: Center(
        child: Icon(
          Symbols.lock_rounded,
          size: iconSize,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
