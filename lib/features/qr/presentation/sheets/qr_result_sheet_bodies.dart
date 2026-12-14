import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../domain/qr_payload.dart';

/// URL result layout inside [QrResultSheet].
class QrUrlResultBody extends StatelessWidget {
  const QrUrlResultBody({super.key, required this.payload});

  final UrlPayload payload;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            StatusChip(
              label: payload.isSecure ? 'HTTPS Secure' : 'Not encrypted (HTTP)',
              variant: payload.isSecure
                  ? StatusChipVariant.success
                  : StatusChipVariant.warning,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPaddingLg,
          decoration: BoxDecoration(
            color: docColors.surfaceSubdued,
            borderRadius: AppRadii.roundedInput,
            border: Border.all(color: docColors.hairline),
          ),
          child: Text(
            payload.url,
            style: AppTypography.bodyMd.copyWith(color: onSurface),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Open Link',
          icon: const Icon(Symbols.open_in_new_rounded, size: 18),
          onPressed: () => showStubNotice(
            context,
            StubKind.openLink,
            'Opening link',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: SecondaryButton(
                label: 'Copy',
                icon: const Icon(Symbols.content_copy_rounded, size: 18),
                onPressed: () => showAppSnackbar(
                  context: context,
                  message: 'Copied to Clipboard!',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SecondaryButton(
                label: 'Share',
                icon: const Icon(Symbols.share_rounded, size: 18),
                onPressed: () => showStubNotice(
                  context,
                  StubKind.share,
                  'Share',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Wi-Fi credential result layout inside [QrResultSheet].
class QrWifiResultBody extends StatefulWidget {
  const QrWifiResultBody({super.key, required this.payload});

  final WifiPayload payload;

  @override
  State<QrWifiResultBody> createState() => _QrWifiResultBodyState();
}

class _QrWifiResultBodyState extends State<QrWifiResultBody> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    final WifiPayload payload = widget.payload;
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final bool hasPassword =
        payload.security != WifiSecurity.open && payload.password.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            StatusChip(
              label: payload.security.label,
              variant: payload.security == WifiSecurity.open
                  ? StatusChipVariant.warning
                  : StatusChipVariant.primary,
            ),
            if (payload.hidden)
              const StatusChip(
                label: 'Hidden network',
                variant: StatusChipVariant.neutral,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPaddingLg,
          decoration: BoxDecoration(
            color: docColors.surfaceSubdued,
            borderRadius: AppRadii.roundedInput,
            border: Border.all(color: docColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'NETWORK (SSID)',
                style: AppTypography.labelSm.copyWith(color: muted),
              ),
              const SizedBox(height: 2),
              Text(
                payload.ssid,
                style: AppTypography.headlineSm.copyWith(color: onSurface),
              ),
              const SizedBox(height: AppSpacing.md),
              if (payload.security == WifiSecurity.open)
                Text(
                  'Open network — no password required',
                  style: AppTypography.bodyMd.copyWith(color: muted),
                )
              else ...<Widget>[
                Text(
                  'PASSWORD',
                  style: AppTypography.labelSm.copyWith(color: muted),
                ),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _showPassword
                            ? payload.password
                            : '•' * payload.password.length.clamp(6, 12),
                        style: AppTypography.bodyLg.copyWith(color: onSurface),
                      ),
                    ),
                    IconCircleButton(
                      icon: Icon(
                        _showPassword
                            ? Symbols.visibility_off_rounded
                            : Symbols.visibility_rounded,
                        size: 20,
                      ),
                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Connect to Wi-Fi',
          icon: const Icon(Symbols.wifi_rounded, size: 18),
          onPressed: () => showStubNotice(
            context,
            StubKind.nativeFeature,
            'Connecting to ${payload.ssid}',
          ),
        ),
        if (hasPassword) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Copy Password',
            icon: const Icon(Symbols.content_copy_rounded, size: 18),
            onPressed: () => showAppSnackbar(
              context: context,
              message: 'Copied to Clipboard!',
            ),
          ),
        ],
      ],
    );
  }
}

/// Contact vCard result layout inside [QrResultSheet].
class QrContactResultBody extends StatelessWidget {
  const QrContactResultBody({super.key, required this.payload});

  final ContactPayload payload;

  String _initials(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: AppSpacing.cardPaddingLg,
          decoration: BoxDecoration(
            color: docColors.surfaceSubdued,
            borderRadius: AppRadii.roundedInput,
            border: Border.all(color: docColors.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: docColors.primaryTint,
                    child: Text(
                      _initials(payload.name),
                      style: AppTypography.headlineSm.copyWith(color: primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          payload.name,
                          style: AppTypography.headlineSm.copyWith(
                            color: onSurface,
                          ),
                        ),
                        if (payload.organisation != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            payload.organisation!,
                            style: AppTypography.bodySm.copyWith(color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              for (final String phone in payload.phones) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Icon(Symbols.call_rounded, size: 18, color: muted),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        phone,
                        style: AppTypography.bodyMd.copyWith(color: onSurface),
                      ),
                    ),
                  ],
                ),
              ],
              for (final String email in payload.emails) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Icon(Symbols.mail_rounded, size: 18, color: muted),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        email,
                        style: AppTypography.bodyMd.copyWith(color: onSurface),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Add Contact',
          icon: const Icon(Symbols.person_add_rounded, size: 18),
          onPressed: () => showStubNotice(
            context,
            StubKind.nativeFeature,
            'Contacts integration',
          ),
        ),
        if (payload.phones.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Call',
            icon: const Icon(Symbols.call_rounded, size: 18),
            onPressed: () => showStubNotice(
              context,
              StubKind.nativeFeature,
              'Calling ${payload.phones.first}',
            ),
          ),
        ],
      ],
    );
  }
}

/// Plain text result layout inside [QrResultSheet].
class QrTextResultBody extends StatelessWidget {
  const QrTextResultBody({super.key, required this.payload});

  final TextPayload payload;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: Container(
            padding: AppSpacing.cardPaddingLg,
            decoration: BoxDecoration(
              color: docColors.surfaceSubdued,
              borderRadius: AppRadii.roundedInput,
              border: Border.all(color: docColors.hairline),
            ),
            child: SingleChildScrollView(
              child: Text(
                payload.text.isEmpty ? '(Empty QR code)' : payload.text,
                style: AppTypography.bodyMd.copyWith(
                  color: onSurface,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: SecondaryButton(
                label: 'Copy',
                icon: const Icon(Symbols.content_copy_rounded, size: 18),
                onPressed: () => showAppSnackbar(
                  context: context,
                  message: 'Copied to Clipboard!',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PrimaryButton(
                label: 'Share',
                icon: const Icon(Symbols.share_rounded, size: 18),
                onPressed: () => showStubNotice(
                  context,
                  StubKind.share,
                  'Share',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
