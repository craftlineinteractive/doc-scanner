import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/qr_history_provider.dart';
import '../../domain/qr_generator.dart';
import '../widgets/qr_generator_forms.dart';
import '../widgets/qr_placeholder_painter.dart';

/// Interactive QR Generator supporting Text, URL, Wi-Fi, and Contact payloads.
class QrGeneratorScreen extends ConsumerStatefulWidget {
  const QrGeneratorScreen({
    super.key,
    this.initialType,
    this.initialPrefill,
  });

  final QrGenerateType? initialType;
  final String? initialPrefill;

  @override
  ConsumerState<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends ConsumerState<QrGeneratorScreen> {
  late QrGenerateType _type;
  bool _hasEdited = false;

  final TextEditingController _textController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _wifiPassController = TextEditingController();
  WifiGenSecurity _wifiSecurity = WifiGenSecurity.wpa;
  bool _wifiHidden = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _orgController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _applyInitialParams();
  }

  @override
  void didUpdateWidget(covariant QrGeneratorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialType != widget.initialType ||
        oldWidget.initialPrefill != widget.initialPrefill) {
      _applyInitialParams();
    }
  }

  void _applyInitialParams() {
    _type = widget.initialType ?? QrGenerateType.text;
    _hasEdited = widget.initialPrefill == 'invalid';
    if (widget.initialPrefill == 'valid') {
      _textController.text = 'Doc Scanner Invoice #INV-2026-091';
      _urlController.text = 'docscanner.app/share/2026';
      _ssidController.text = 'DocScanner_Office';
      _wifiPassController.text = 'ScanFast2026!';
      _nameController.text = 'Aarav Mehta';
      _phoneController.text = '+1 415 555 0198';
      _emailController.text = 'aarav@docscanner.app';
      _orgController.text = 'Doc Scanner Global';
    } else if (widget.initialPrefill == 'invalid') {
      _urlController.text = 'not a valid url';
      _ssidController.text = 'Guest_Net';
      _wifiPassController.text = '123';
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _urlController.dispose();
    _ssidController.dispose();
    _wifiPassController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _orgController.dispose();
    super.dispose();
  }

  String? _currentValidPayload() {
    switch (_type) {
      case QrGenerateType.text:
        if (validateQrText(_textController.text) != null) return null;
        return buildTextPayload(_textController.text);
      case QrGenerateType.url:
        if (validateQrUrl(_urlController.text) != null) return null;
        return buildUrlPayload(_urlController.text);
      case QrGenerateType.wifi:
        if (validateWifiSsid(_ssidController.text) != null ||
            validateWifiPassword(_wifiPassController.text, _wifiSecurity) !=
                null) {
          return null;
        }
        return buildWifiPayload(
          ssid: _ssidController.text,
          password: _wifiPassController.text,
          security: _wifiSecurity,
          hidden: _wifiHidden,
        );
      case QrGenerateType.contact:
        if (validateContactName(_nameController.text) != null ||
            validateContactReachability(
                  phone: _phoneController.text,
                  email: _emailController.text,
                ) !=
                null) {
          return null;
        }
        return buildContactPayload(
          name: _nameController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          organisation: _orgController.text,
        );
    }
  }

  void _onChanged() => setState(() => _hasEdited = true);

  void _handleSave(String payload) {
    ref.read(qrHistoryProvider.notifier).add(payload, isGenerated: true);
    showAppSnackbar(
      context: context,
      message: 'Saving QR image is coming later',
    );
  }

  void _handleShare(String payload) {
    ref.read(qrHistoryProvider.notifier).add(payload, isGenerated: true);
    showAppSnackbar(context: context, message: 'Share is coming later');
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final String? validPayload = _currentValidPayload();
    final bool isValid = validPayload != null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'QR Generator'),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: AppSpacing.screenListPadding,
                children: <Widget>[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: QrGenerateType.values.map((QrGenerateType t) {
                        final bool selected = t == _type;
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: Semantics(
                            selected: selected,
                            button: true,
                            child: ChoiceChip(
                              label: Text(t.label),
                              selected: selected,
                              selectedColor: docColors.primaryTint,
                              backgroundColor: surface,
                              side: BorderSide(
                                color: selected ? primary : docColors.hairline,
                              ),
                              labelStyle: AppTypography.labelMd.copyWith(
                                color: selected ? primary : onSurface,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.roundedPill,
                              ),
                              onSelected: (_) => setState(() => _type = t),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: AppSpacing.cardPaddingLg,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: AppRadii.roundedCard,
                      border: Border.all(color: docColors.hairline),
                      boxShadow: isDark ? null : AppShadows.level1,
                    ),
                    child: switch (_type) {
                      QrGenerateType.text => QrTextForm(
                        controller: _textController,
                        showError: _hasEdited,
                        onChanged: _onChanged,
                      ),
                      QrGenerateType.url => QrUrlForm(
                        controller: _urlController,
                        showError: _hasEdited,
                        onChanged: _onChanged,
                      ),
                      QrGenerateType.wifi => QrWifiForm(
                        ssidController: _ssidController,
                        passwordController: _wifiPassController,
                        security: _wifiSecurity,
                        hidden: _wifiHidden,
                        showError: _hasEdited,
                        onSecurityChanged: (WifiGenSecurity s) =>
                            setState(() => _wifiSecurity = s),
                        onHiddenChanged: (bool v) =>
                            setState(() => _wifiHidden = v),
                        onChanged: _onChanged,
                      ),
                      QrGenerateType.contact => QrContactForm(
                        nameController: _nameController,
                        phoneController: _phoneController,
                        emailController: _emailController,
                        orgController: _orgController,
                        showError: _hasEdited,
                        onChanged: _onChanged,
                      ),
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: AppSpacing.cardPaddingLg,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: AppRadii.roundedCard,
                      border: Border.all(color: docColors.hairline),
                      boxShadow: isDark ? null : AppShadows.level1,
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'QR Preview',
                              style: AppTypography.labelMd.copyWith(
                                color: onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            StatusChip(
                              label: isValid ? 'Ready' : 'Preview',
                              variant: isValid
                                  ? StatusChipVariant.success
                                  : StatusChipVariant.neutral,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        // White quiet zone around QR preview in both light & dark modes
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: AppRadii.roundedInput,
                            border: Border.all(color: docColors.hairline),
                          ),
                          child: Opacity(
                            opacity: isValid ? 1.0 : 0.28,
                            child: CustomPaint(
                              size: const Size(164, 164),
                              painter: QrPlaceholderPainter(
                                payload: validPayload ?? 'docscanner-preview',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          isValid
                              ? validPayload
                              : 'Enter valid details above to generate your QR code.',
                          style: AppTypography.bodySm.copyWith(color: muted),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenMargin,
                AppSpacing.md,
                AppSpacing.screenMargin,
                AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: docColors.hairline)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: SecondaryButton(
                      label: 'Save image',
                      icon: const Icon(Symbols.download_rounded, size: 18),
                      onPressed: isValid
                          ? () => _handleSave(validPayload)
                          : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Share',
                      icon: const Icon(Symbols.share_rounded, size: 18),
                      onPressed: isValid
                          ? () => _handleShare(validPayload)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
