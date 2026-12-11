import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../domain/password_strength.dart';

/// Modal dialog to configure a PDF protection password with strength meter.
class SetPasswordDialog extends StatefulWidget {
  const SetPasswordDialog({super.key, this.initialMismatchError = false});

  final bool initialMismatchError;

  static Future<String?> show(
    BuildContext context, {
    bool initialMismatchError = false,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          SetPasswordDialog(initialMismatchError: initialMismatchError),
    );
  }

  @override
  State<SetPasswordDialog> createState() => _SetPasswordDialogState();
}

class _SetPasswordDialogState extends State<SetPasswordDialog> {
  late final TextEditingController _passController;
  late final TextEditingController _confirmController;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  late bool _hasEditedConfirm;

  @override
  void initState() {
    super.initState();
    _passController = TextEditingController(
      text: widget.initialMismatchError ? 'Secur3!Pass#2026' : '',
    );
    _confirmController = TextEditingController(
      text: widget.initialMismatchError ? 'Secur3!Pass#2025' : '',
    );
    _hasEditedConfirm = widget.initialMismatchError;
  }

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Color _strengthColor(PasswordStrengthLevel level, DocColors docColors) {
    switch (level) {
      case PasswordStrengthLevel.empty:
        return docColors.hairline;
      case PasswordStrengthLevel.weak:
        return docColors.categoryOrange;
      case PasswordStrengthLevel.good:
        return Theme.of(context).colorScheme.primary;
      case PasswordStrengthLevel.strong:
        return docColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final String pass = _passController.text;
    final String confirm = _confirmController.text;
    final PasswordStrengthResult strength = evaluatePasswordStrength(pass);
    final bool hasMinLength = pass.length >= 6;
    final bool matches = pass == confirm;
    final bool showMismatch =
        (_hasEditedConfirm || confirm.isNotEmpty) && !matches;
    final bool canSet = hasMinLength && matches;
    final Color barColor = _strengthColor(strength.level, docColors);

    return AppDialog(
      title: 'Protect PDF',
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                controller: _passController,
                obscureText: _obscurePass,
                autofocus: !widget.initialMismatchError,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.roundedInput,
                  ),
                  suffixIcon: IconCircleButton(
                    icon: Icon(
                      _obscurePass
                          ? Symbols.visibility_rounded
                          : Symbols.visibility_off_rounded,
                    ),
                    tooltip: _obscurePass ? 'Show password' : 'Hide password',
                    onPressed: () =>
                        setState(() => _obscurePass = !_obscurePass),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ClipRRect(
                      borderRadius: AppRadii.roundedPill,
                      child: LinearProgressIndicator(
                        value: strength.score,
                        minHeight: 6,
                        backgroundColor: docColors.hairline,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      ),
                    ),
                  ),
                  if (strength.level != PasswordStrengthLevel.empty) ...<Widget>[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      strength.level.label,
                      style: AppTypography.labelSm.copyWith(
                        color: barColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() => _hasEditedConfirm = true),
                onSubmitted: (_) {
                  if (canSet) Navigator.of(context).pop(pass);
                },
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  errorText: showMismatch ? "Passwords don't match" : null,
                  errorMaxLines: 2,
                  errorStyle: AppTypography.bodySm.copyWith(
                    color: docColors.destructive,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.roundedInput,
                  ),
                  suffixIcon: IconCircleButton(
                    icon: Icon(
                      _obscureConfirm
                          ? Symbols.visibility_rounded
                          : Symbols.visibility_off_rounded,
                    ),
                    tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                "You'll need this password to open the file. We can't recover it.",
                style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextActionButton(
          label: AppStrings.cancel,
          color: AppColors.textMuted,
          onPressed: () => Navigator.of(context).pop(null),
        ),
        TextActionButton(
          label: 'Set password',
          color: canSet ? null : AppColors.textMuted.withValues(alpha: 0.45),
          onPressed: canSet ? () => Navigator.of(context).pop(pass) : null,
        ),
      ],
    );
  }
}
