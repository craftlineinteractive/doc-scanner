import 'package:flutter/material.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';

SnackBar _buildAppSnackBar({
  required String message,
  required Color undoColor,
  VoidCallback? onUndo,
  required String undoLabel,
  required Duration duration,
}) {
  return SnackBar(
    content: Text(
      message,
      style: AppTypography.bodyMd.copyWith(color: Colors.white),
    ),
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.textPrimary,
    shape: const RoundedRectangleBorder(borderRadius: AppRadii.roundedInput),
    duration: duration,
    action: onUndo != null
        ? SnackBarAction(
            label: undoLabel,
            textColor: undoColor,
            onPressed: onUndo,
          )
        : null,
  );
}

/// Shows a standard floating feedback snackbar with an optional Undo action.
void showAppSnackbar({
  required BuildContext context,
  required String message,
  VoidCallback? onUndo,
  String undoLabel = AppStrings.undo,
  Duration duration = AppDurations.snackbarDuration,
}) {
  final DocColors docColors = context.docColors;
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    _buildAppSnackBar(
      message: message,
      undoColor: docColors.gold,
      onUndo: onUndo,
      undoLabel: undoLabel,
      duration: duration,
    ),
  );
}

/// Shows the app's floating feedback snackbar directly through a root
/// [ScaffoldMessengerState] (used by app-level failure listeners).
void showAppSnackbarOnMessenger({
  required ScaffoldMessengerState messenger,
  required String message,
  Color undoColor = AppColors.gold,
  VoidCallback? onUndo,
  String undoLabel = AppStrings.undo,
  Duration duration = AppDurations.snackbarDuration,
}) {
  messenger.showSnackBar(
    _buildAppSnackBar(
      message: message,
      undoColor: undoColor,
      onUndo: onUndo,
      undoLabel: undoLabel,
      duration: duration,
    ),
  );
}
