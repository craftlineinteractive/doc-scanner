import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../scan_review/domain/crop_shape.dart';

/// 3rd-tier elevated crop toolbar with aspect ratios, auto detect, flip, and apply.
class PostScanCropToolbar extends StatelessWidget {
  const PostScanCropToolbar({
    super.key,
    required this.selectedShape,
    required this.onShapeSelected,
    required this.onAutoDetect,
    required this.onFlip,
    required this.onCancel,
    required this.onApply,
  });

  final CropShape selectedShape;
  final ValueChanged<CropShape> onShapeSelected;
  final VoidCallback onAutoDetect;
  final VoidCallback onFlip;
  final VoidCallback onCancel;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: docColors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                _AspectPill(
                  label: 'Free',
                  isSelected: selectedShape == CropShape.free,
                  onTap: () => onShapeSelected(CropShape.free),
                ),
                _AspectPill(
                  label: 'Original',
                  isSelected: selectedShape == CropShape.original,
                  onTap: () => onShapeSelected(CropShape.original),
                ),
                _AspectPill(
                  label: 'A4',
                  isSelected: selectedShape == CropShape.a4,
                  onTap: () => onShapeSelected(CropShape.a4),
                ),
                _ActionChip(
                  icon: Symbols.auto_fix_high_rounded,
                  label: 'Auto',
                  onTap: onAutoDetect,
                ),
                _ActionChip(
                  icon: Symbols.flip_rounded,
                  label: 'Flip',
                  onTap: onFlip,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Symbols.close_rounded, color: muted),
            onPressed: onCancel,
          ),
          IconButton(
            icon: Icon(
              Symbols.check_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: onApply,
          ),
        ],
      ),
    );
  }
}

class _AspectPill extends StatelessWidget {
  const _AspectPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected
                  ? context.docColors.primaryTint
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 14, color: onSurface),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
