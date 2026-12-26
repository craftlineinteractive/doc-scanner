import 'package:flutter/material.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_strings.dart';
import '../../theme/app_radii.dart';

SnackBar _buildAppSnackBar({
  required String message,
  Color? undoColor,
  VoidCallback? onUndo,
  required String undoLabel,
  required Duration duration,
}) {
  return SnackBar(
    content: Text(message),
    behavior: SnackBarBehavior.floating,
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
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    _buildAppSnackBar(
      message: message,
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
  Color? undoColor,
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
