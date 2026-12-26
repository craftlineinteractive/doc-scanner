import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';

/// Modal dialog for renaming a document with NameValidator enforcement.
class DocNameDialog extends StatefulWidget {
  const DocNameDialog({
    super.key,
    required this.initialName,
    required this.onSave,
    this.existingNames = const <String>[],
  });

  final String initialName;
  final ValueChanged<String> onSave;
  final List<String> existingNames;

  static Future<String?> show(
    BuildContext context, {
    required String initialName,
    required ValueChanged<String> onSave,
    List<String> existingNames = const <String>[],
  }) {
    return showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (BuildContext ctx) => DocNameDialog(
        initialName: initialName,
        onSave: onSave,
        existingNames: existingNames,
      ),
    );
  }

  @override
  State<DocNameDialog> createState() => _DocNameDialogState();
}

class _DocNameDialogState extends State<DocNameDialog> {
  late final TextEditingController _controller;
  late NameValidationResult _validation;
  bool _hasEdited = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialName.length,
    );
    _validation = _runValidation();
    _controller.addListener(_updateSaveState);
  }

  NameValidationResult _runValidation() {
    return NameValidator.validateDocumentName(
      _controller.text,
      existingNames: widget.existingNames,
      excludeName: widget.initialName,
    );
  }

  void _updateSaveState() {
    setState(() {
      _hasEdited = true;
      _validation = _runValidation();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_updateSaveState);
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final NameValidationResult res = _runValidation();
    if (res.isValid) {
      widget.onSave(res.trimmed);
      Navigator.of(context).pop(res.trimmed);
    } else {
      setState(() {
        _hasEdited = true;
        _validation = res;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Document name',
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: NameValidator.maxLength,
        style: AppTypography.bodyLg.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          counterText: '',
          errorText: !_validation.isValid && _hasEdited
              ? _validation.errorMessage
              : null,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextActionButton(
          label: 'Save',
          onPressed: _validation.isValid ? _submit : null,
        ),
      ],
    );
  }
}
