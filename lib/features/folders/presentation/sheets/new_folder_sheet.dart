import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/scan_folder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/theme/folder_style_tokens.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/folder_tile.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../home/application/library_store.dart';
import '../widgets/folder_style_pickers.dart';

/// Modal bottom sheet to create a new folder or edit an existing folder's style.
class NewFolderSheet extends ConsumerStatefulWidget {
  const NewFolderSheet({
    super.key,
    this.editingFolder,
    this.initialDuplicateError = false,
  });

  final ScanFolder? editingFolder;
  final bool initialDuplicateError;

  static bool _isShowing = false;

  static Future<ScanFolder?> show(
    BuildContext context, {
    ScanFolder? editingFolder,
    bool initialDuplicateError = false,
  }) async {
    if (_isShowing) return null;
    _isShowing = true;
    final bool isEdit = editingFolder != null;
    try {
      return await AppBottomSheet.show<ScanFolder>(
        context: context,
        title: isEdit ? 'Edit Folder' : 'New Folder',
        child: NewFolderSheet(
          editingFolder: editingFolder,
          initialDuplicateError: initialDuplicateError,
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  ConsumerState<NewFolderSheet> createState() => _NewFolderSheetState();
}

class _NewFolderSheetState extends ConsumerState<NewFolderSheet> {
  late final TextEditingController _controller;
  late String _colorKey;
  late IconData _icon;
  late bool _hasInteracted;

  bool get _isEdit => widget.editingFolder != null;

  @override
  void initState() {
    super.initState();
    final ScanFolder? existing = widget.editingFolder;
    _controller = TextEditingController(
      text: widget.initialDuplicateError
          ? (ref.read(libraryStoreProvider).folders.isNotEmpty
              ? ref.read(libraryStoreProvider).folders.first.name
              : 'Folder')
          : (existing?.name ?? ''),
    );
    _colorKey = existing?.categoryColorKey ?? FolderStyleTokens.colorKeys.first;
    _icon = existing?.icon ?? FolderStyleTokens.icons.first.icon;
    _hasInteracted = widget.initialDuplicateError;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  NameValidationResult _validate(LibraryState library) {
    final List<String> existingNames = library.folders
        .where((f) => f.id != widget.editingFolder?.id)
        .map((f) => f.name)
        .toList();
    return NameValidator.validateFolderName(
      _controller.text,
      existingNames: existingNames,
    );
  }

  void _submit() {
    final LibraryState library = ref.read(libraryStoreProvider);
    final NameValidationResult result = _validate(library);
    if (!result.isValid) {
      setState(() => _hasInteracted = true);
      return;
    }

    final LibraryStoreNotifier store = ref.read(libraryStoreProvider.notifier);
    late final ScanFolder savedFolder;
    if (_isEdit) {
      final ScanFolder existing = widget.editingFolder!;
      store.updateFolderStyle(
        existing.id,
        name: result.trimmed,
        categoryColorKey: _colorKey,
        icon: _icon,
      );
      savedFolder = existing.copyWith(
        name: result.trimmed,
        categoryColorKey: _colorKey,
        icon: _icon,
      );
    } else {
      savedFolder = store.createFolder(
        name: result.trimmed,
        categoryColorKey: _colorKey,
        icon: _icon,
      );
    }

    final NavigatorState navigator = Navigator.of(context);
    navigator.pop(savedFolder);
    showAppSnackbar(
      context: navigator.context,
      message: _isEdit ? 'Folder updated' : 'Folder created',
    );
  }

  @override
  Widget build(BuildContext context) {
    final LibraryState library = ref.watch(libraryStoreProvider);
    final DocColors docColors = context.docColors;
    final NameValidationResult validation = _validate(library);
    final bool showError =
        !validation.isValid &&
        (_hasInteracted || _controller.text.isNotEmpty);
    final (Color accent, Color tint) = FolderStyleTokens.resolveColors(
      _colorKey,
      docColors,
    );
    final String previewName = _controller.text.trim().isEmpty
        ? 'Folder name'
        : _controller.text.trim();
    final int previewCount = widget.editingFolder == null
        ? 0
        : library.folderItemCount(widget.editingFolder!.id);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _controller,
              autofocus: !widget.initialDuplicateError,
              maxLength: NameValidator.maxLength,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _hasInteracted = true),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Folder name',
                hintText: 'e.g. Invoices',
                counterText:
                    '${_controller.text.length}/${NameValidator.maxLength}',
                errorText: showError ? validation.errorMessage : null,
                errorMaxLines: 2,
                errorStyle: AppTypography.bodySm.copyWith(
                  color: docColors.destructive,
                ),
                border: OutlineInputBorder(borderRadius: AppRadii.roundedInput),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Color',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FolderColorPicker(
              selectedKey: _colorKey,
              onSelected: (String key) => setState(() => _colorKey = key),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Icon',
              style: AppTypography.labelMd.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FolderIconPicker(
              selectedIcon: _icon,
              selectedColorKey: _colorKey,
              onSelected: (IconData icon) => setState(() => _icon = icon),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: FolderTile(
                  title: previewName,
                  itemCountText:
                      '$previewCount ${previewCount == 1 ? 'item' : 'items'}',
                  icon: Icon(_icon),
                  accentColor: accent,
                  pastelBackgroundColor: tint,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: _isEdit ? 'Save' : 'Create',
                    onPressed: validation.isValid ? _submit : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
