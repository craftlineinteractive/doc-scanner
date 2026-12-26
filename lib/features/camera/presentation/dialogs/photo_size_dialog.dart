import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/photo_size.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/doc_colors.dart';

/// Modal dialog for ID Photo Editor with draggable reorderable 2-column size grid.
class PhotoSizeDialog extends StatefulWidget {
  const PhotoSizeDialog({
    super.key,
    required this.initialSelectedSize,
    required this.initialSizes,
    required this.onSizeSelected,
    this.onSizesUpdated,
  });

  final PhotoSize initialSelectedSize;
  final List<PhotoSize> initialSizes;
  final ValueChanged<PhotoSize> onSizeSelected;
  final ValueChanged<List<PhotoSize>>? onSizesUpdated;

  static Future<PhotoSize?> show(
    BuildContext context, {
    required PhotoSize initialSelectedSize,
    required List<PhotoSize> initialSizes,
    required ValueChanged<PhotoSize> onSizeSelected,
    ValueChanged<List<PhotoSize>>? onSizesUpdated,
  }) {
    return showDialog<PhotoSize>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => PhotoSizeDialog(
        initialSelectedSize: initialSelectedSize,
        initialSizes: initialSizes,
        onSizeSelected: onSizeSelected,
        onSizesUpdated: onSizesUpdated,
      ),
    );
  }

  @override
  State<PhotoSizeDialog> createState() => _PhotoSizeDialogState();
}

class _PhotoSizeDialogState extends State<PhotoSizeDialog> {
  late PhotoSize _selectedSize;
  late List<PhotoSize> _sizes;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.initialSelectedSize;
    _sizes = List<PhotoSize>.from(widget.initialSizes);
  }

  void _removeSize(PhotoSize size) {
    setState(() {
      _sizes.removeWhere((s) => s.id == size.id);
      if (_selectedSize.id == size.id && _sizes.isNotEmpty) {
        _selectedSize = _sizes.first;
      }
    });
    widget.onSizesUpdated?.call(_sizes);
  }

  void _addNewSize() {
    final customSize = PhotoSize(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      label: 'Custom 40 x 60 MM',
      detail: 'DPI 300',
      isCustom: true,
    );
    setState(() {
      _sizes.add(customSize);
      _selectedSize = customSize;
    });
    widget.onSizesUpdated?.call(_sizes);
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _sizes.removeAt(oldIndex);
      _sizes.insert(newIndex, item);
    });
    widget.onSizesUpdated?.call(_sizes);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'ID Photo Editor',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Select photo size',
            style: AppTypography.headlineSm.copyWith(
              fontSize: 15,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            'Long press and drag to rearrange',
            style: AppTypography.bodySm.copyWith(color: context.mutedText),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final double cell = (box.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_sizes.length, (index) {
                  final size = _sizes[index];
                  return DragTarget<int>(
                    onWillAcceptWithDetails: (details) => details.data != index,
                    onAcceptWithDetails: (details) =>
                        _reorder(details.data, index),
                    builder: (context, candidateData, rejectedData) {
                      return LongPressDraggable<int>(
                        data: index,
                        feedback: Material(
                          type: MaterialType.transparency,
                          borderRadius: AppRadii.roundedInput,
                          child: SizedBox(
                            width: cell,
                            height: 76,
                            child: _buildSizeCard(size),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.3,
                          child: SizedBox(
                            width: cell,
                            height: 76,
                            child: _buildSizeCard(size),
                          ),
                        ),
                        child: SizedBox(
                          width: cell,
                          height: 76,
                          child: _buildSizeCard(size),
                        ),
                      );
                    },
                  );
                }),
              );
            },
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextActionButton(label: 'Add New', onPressed: _addNewSize),
        TextActionButton(
          label: 'Select',
          onPressed: () {
            widget.onSizeSelected(_selectedSize);
            Navigator.of(context).pop(_selectedSize);
          },
        ),
      ],
    );
  }

  Widget _buildSizeCard(PhotoSize size) {
    final DocColors docColors = context.docColors;
    final bool isSelected = size.id == _selectedSize.id;
    final Color fg = isSelected
        ? docColors.onAccent
        : Theme.of(context).colorScheme.onSurface;
    final Color quiet = isSelected
        ? fg.withValues(alpha: 0.8)
        : context.mutedText;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? docColors.accentButton : docColors.surfaceSubdued,
        borderRadius: AppRadii.roundedInput,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _selectedSize = size),
          child: Stack(
            children: <Widget>[
              Positioned(
                top: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () => _removeSize(size),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(Symbols.close_rounded, size: 16, color: quiet),
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                right: 10,
                child: Icon(Symbols.person_rounded, size: 16, color: quiet),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 34, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      size.label,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 13,
                        color: fg,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      size.detail,
                      style: AppTypography.labelSm.copyWith(
                        color: quiet,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
