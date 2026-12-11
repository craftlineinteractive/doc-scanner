import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/inputs/app_switch.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../domain/qr_generator.dart';

/// Text input form with 1000-character counter and validation.
class QrTextForm extends StatelessWidget {
  const QrTextForm({
    super.key,
    required this.controller,
    required this.showError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool showError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final String? error = showError ? validateQrText(controller.text) : null;
    final int len = controller.text.trim().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppTextField(
          controller: controller,
          label: 'Text content',
          hintText: 'Enter notes, invoice ID, or message',
          maxLines: 3,
          errorText: error,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '$len / 1000',
            style: AppTypography.labelSm.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// URL input form with live validation helper.
class QrUrlForm extends StatelessWidget {
  const QrUrlForm({
    super.key,
    required this.controller,
    required this.showError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool showError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final String? error = showError ? validateQrUrl(controller.text) : null;
    return AppTextField(
      controller: controller,
      label: 'Website URL',
      hintText: 'https://example.com',
      keyboardType: TextInputType.url,
      errorText: error,
      onChanged: (_) => onChanged(),
    );
  }
}

/// Wi-Fi credential form with security selector, password validation, and hidden toggle.
class QrWifiForm extends StatefulWidget {
  const QrWifiForm({
    super.key,
    required this.ssidController,
    required this.passwordController,
    required this.security,
    required this.hidden,
    required this.showError,
    required this.onSecurityChanged,
    required this.onHiddenChanged,
    required this.onChanged,
  });

  final TextEditingController ssidController;
  final TextEditingController passwordController;
  final WifiGenSecurity security;
  final bool hidden;
  final bool showError;
  final ValueChanged<WifiGenSecurity> onSecurityChanged;
  final ValueChanged<bool> onHiddenChanged;
  final VoidCallback onChanged;

  @override
  State<QrWifiForm> createState() => _QrWifiFormState();
}

class _QrWifiFormState extends State<QrWifiForm> {
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final String? ssidError = widget.showError
        ? validateWifiSsid(widget.ssidController.text)
        : null;
    final String? passError = widget.showError
        ? validateWifiPassword(
            widget.passwordController.text,
            widget.security,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppTextField(
          controller: widget.ssidController,
          label: 'Network name (SSID)',
          hintText: 'e.g. Office_WiFi',
          errorText: ssidError,
          onChanged: (_) => widget.onChanged(),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Security',
          style: AppTypography.labelMd.copyWith(color: onSurface),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: WifiGenSecurity.values.map((WifiGenSecurity sec) {
            final bool selected = sec == widget.security;
            return ChoiceChip(
              label: Text(sec.label),
              selected: selected,
              selectedColor: docColors.primaryTint,
              side: BorderSide(color: selected ? primary : docColors.hairline),
              labelStyle: AppTypography.labelMd.copyWith(
                color: selected ? primary : onSurface,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.roundedPill,
              ),
              onSelected: (_) => widget.onSecurityChanged(sec),
            );
          }).toList(),
        ),
        if (widget.security != WifiGenSecurity.open) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: widget.passwordController,
            label: 'Password',
            hintText: widget.security == WifiGenSecurity.wpa
                ? '8–63 characters'
                : '5 or 13 characters',
            obscureText: _obscurePassword,
            errorText: passError,
            suffixIcon: IconCircleButton(
              icon: Icon(
                _obscurePassword
                    ? Symbols.visibility_rounded
                    : Symbols.visibility_off_rounded,
                size: 20,
              ),
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            onChanged: (_) => widget.onChanged(),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        AppSwitch(
          title: 'Hidden network',
          value: widget.hidden,
          onChanged: widget.onHiddenChanged,
        ),
      ],
    );
  }
}

/// Contact vCard form (Name, Phone, Email, Organisation).
class QrContactForm extends StatelessWidget {
  const QrContactForm({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.orgController,
    required this.showError,
    required this.onChanged,
  });

  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController orgController;
  final bool showError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final String? nameError = showError
        ? validateContactName(nameController.text)
        : null;
    final String? contactError = showError
        ? validateContactReachability(
            phone: phoneController.text,
            email: emailController.text,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppTextField(
          controller: nameController,
          label: 'Full name',
          hintText: 'e.g. Aarav Mehta',
          errorText: nameError,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: phoneController,
          label: 'Phone number',
          hintText: '+1 415 555 0198',
          keyboardType: TextInputType.phone,
          errorText: contactError != null && phoneController.text.trim().isNotEmpty
              ? contactError
              : null,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: emailController,
          label: 'Email address',
          hintText: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
          errorText: contactError != null &&
                  (emailController.text.trim().isNotEmpty ||
                      phoneController.text.trim().isEmpty)
              ? contactError
              : null,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: orgController,
          label: 'Organisation (optional)',
          hintText: 'Doc Scanner Global',
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}
