import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../domain/crop_shape.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';

/// Modal bottom sheet for choosing crop aspect ratio shapes (Free, Original, A4, Letter, Square).
class CropShapeSheet extends StatelessWidget {
  const CropShapeSheet({
    super.key,
    required this.currentShape,
    required this.onShapeSelected,
  });

  final CropShape currentShape;
  final ValueChanged<CropShape> onShapeSelected;

  static Future<CropShape?> show(
    BuildContext context, {
    required CropShape currentShape,
    required ValueChanged<CropShape> onShapeSelected,
  }) {
    return showModalBottomSheet<CropShape>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => CropShapeSheet(
        currentShape: currentShape,
        onShapeSelected: onShapeSelected,
      ),
    );
  }

  IconData _iconForShape(CropShape shape) {
    switch (shape) {
      case CropShape.free:
        return Symbols.crop_rounded;
      case CropShape.original:
        return Symbols.aspect_ratio_rounded;
      case CropShape.a4:
        return Symbols.crop_portrait_rounded;
      case CropShape.letter:
        return Symbols.crop_7_5_rounded;
      case CropShape.square:
        return Symbols.crop_square_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Crop shape',
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final CropShape shape in CropShape.values)
              SheetOptionTile(
                icon: _iconForShape(shape),
                label: shape.label,
                isSelected: shape == currentShape,
                showChevron: false,
                onTap: () {
                  onShapeSelected(shape);
                  Navigator.of(context).pop(shape);
                },
              ),
          ],
        ),
      ),
    );
  }
}
