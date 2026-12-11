import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/utils/name_validator.dart';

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
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Document name',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E2340),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE0E7FF)),
                ),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  maxLength: NameValidator.maxLength,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E2340),
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              if (!_validation.isValid && _hasEdited) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  _validation.errorMessage!,
                  style: AppTypography.bodySm.copyWith(
                    color: context.docColors.destructive,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF8A90A6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _validation.isValid ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.docColors.accentButton,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: context
                          .docColors
                          .accentButton
                          .withValues(alpha: 0.5),
                      disabledForegroundColor: Colors.white70,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
