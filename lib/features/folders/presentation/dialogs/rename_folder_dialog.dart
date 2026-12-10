import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../home/application/library_store.dart';

/// Modal dialog for renaming an existing folder with live validation.
class RenameFolderDialog extends ConsumerStatefulWidget {
  const RenameFolderDialog({super.key, required this.folder});

  final ScanFolder folder;

  static Future<bool?> show(
    BuildContext context, {
    required ScanFolder folder,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => RenameFolderDialog(folder: folder),
    );
  }

  @override
  ConsumerState<RenameFolderDialog> createState() => _RenameFolderDialogState();
}

class _RenameFolderDialogState extends ConsumerState<RenameFolderDialog> {
  late final TextEditingController _controller;
  bool _hasEdited = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.folder.name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  NameValidationResult _validate(LibraryState library) {
    final List<String> others = library.folders
        .where((f) => f.id != widget.folder.id)
        .map((f) => f.name)
        .toList();
    return NameValidator.validateFolderName(
      _controller.text,
      existingNames: others,
    );
  }

  void _save() {
    final LibraryState library = ref.read(libraryStoreProvider);
    final NameValidationResult result = _validate(library);
    if (!result.isValid) {
      setState(() => _hasEdited = true);
      return;
    }
    ref
        .read(libraryStoreProvider.notifier)
        .renameFolder(widget.folder.id, result.trimmed);
    final NavigatorState nav = Navigator.of(context);
    nav.pop(true);
    showAppSnackbar(context: nav.context, message: 'Folder renamed');
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final DocColors docColors = context.docColors;
    final NameValidationResult validation = _validate(library);
    final bool showError =
        !validation.isValid && (_hasEdited || _controller.text.isNotEmpty);

    return AppDialog(
      title: 'Rename folder',
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: NameValidator.maxLength,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() => _hasEdited = true),
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: 'Folder name',
          counterText: '${_controller.text.length}/${NameValidator.maxLength}',
          errorText: showError ? validation.errorMessage : null,
          errorMaxLines: 2,
          errorStyle: AppTypography.bodySm.copyWith(
            color: docColors.destructive,
          ),
          border: OutlineInputBorder(borderRadius: AppRadii.roundedInput),
        ),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          color: AppColors.textMuted,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        TextActionButton(
          label: 'Save',
          onPressed: validation.isValid ? _save : null,
        ),
      ],
    );
  }
}
