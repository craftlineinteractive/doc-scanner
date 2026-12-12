import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_source.dart';

/// Password unlock dialog for encrypted PDFs; never logs or persists passwords.
class UnlockDialog extends ConsumerStatefulWidget {
  const UnlockDialog({
    super.key,
    required this.source,
    this.initialWrongError = false,
  });

  final PdfSource source;
  final bool initialWrongError;

  static Future<bool> show(
    BuildContext context, {
    required PdfSource source,
    bool initialWrongError = false,
  }) async {
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: UnlockDialog(
          source: source,
          initialWrongError: initialWrongError,
        ),
      ),
    );
    return result == true;
  }

  @override
  ConsumerState<UnlockDialog> createState() => _UnlockDialogState();
}

class _UnlockDialogState extends ConsumerState<UnlockDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    if (widget.initialWrongError) {
      _errorText = 'Incorrect password. Try again.';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _attemptUnlock() {
    final String entered = _controller.text;
    final bool ok = ref
        .read(pdfPasswordCheckerProvider)
        .matches(widget.source.id, entered);
    if (!ok) {
      setState(() => _errorText = 'Incorrect password. Try again.');
      return;
    }
    ref.read(unlockedPdfIdsProvider.notifier).markUnlocked(widget.source.id);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasInput = _controller.text.isNotEmpty;

    return AppDialog(
      title: 'Enter password',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            widget.source.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _controller,
            label: 'Password',
            hintText: 'Enter PDF password',
            obscureText: _obscure,
            autofocus: true,
            errorText: _errorText,
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              } else {
                setState(() {});
              }
            },
            suffixIcon: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Symbols.visibility_rounded
                    : Symbols.visibility_off_rounded,
              ),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextActionButton(
          label: 'Cancel',
          color: AppColors.textMuted,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        SizedBox(
          width: 120,
          child: PrimaryButton(
            label: 'Unlock',
            onPressed: hasInput ? _attemptUnlock : null,
          ),
        ),
      ],
    );
  }
}
