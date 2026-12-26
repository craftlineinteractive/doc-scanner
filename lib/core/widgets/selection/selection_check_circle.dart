import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../constants/app_durations.dart';
import '../../theme/doc_colors.dart';

/// Circular 24px selection indicator consistent with Trash selection mode.
class SelectionCheckCircle extends StatelessWidget {
  const SelectionCheckCircle({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final Color fill = context.docColors.accentButton;

    return Semantics(
      selected: isSelected,
      checked: isSelected,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isSelected ? fill : context.docColors.switchOff,
          shape: BoxShape.circle,
        ),
        child: isSelected
            ? Icon(
                Symbols.check_rounded,
                size: 16,
                color: context.docColors.onAccent,
              )
            : null,
      ),
    );
  }
}
