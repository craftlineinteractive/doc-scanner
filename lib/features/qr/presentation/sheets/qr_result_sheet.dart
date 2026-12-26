import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../domain/qr_payload.dart';
import 'qr_result_sheet_bodies.dart';

/// Modal bottom sheet displaying parsed QR code results with type-specific actions.
class QrResultSheet extends StatelessWidget {
  const QrResultSheet({super.key, required this.payload});

  final QrPayload payload;

  static Future<void> show(BuildContext context, {required QrPayload payload}) {
    return AppBottomSheet.show<void>(
      context: context,
      child: QrResultSheet(payload: payload),
    );
  }

  IconData _iconForPayload(QrPayload payload) {
    return switch (payload) {
      UrlPayload() => Symbols.language_rounded,
      WifiPayload() => Symbols.wifi_rounded,
      ContactPayload() => Symbols.person_rounded,
      TextPayload() => Symbols.notes_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedInput,
                ),
                alignment: Alignment.center,
                child: Icon(_iconForPayload(payload), size: 22, color: primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      payload.displayTitle.isEmpty
                          ? 'QR Result'
                          : payload.displayTitle,
                      style: AppTypography.headlineSm.copyWith(
                        color: onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payload.typeLabel,
                      style: AppTypography.bodySm.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              // Leaves room for the sheet's close button.
              const SizedBox(width: 48),
            ],
          ),
          if (payload.isTruncated) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            const InfoBanner(
              title: 'Content shortened',
              subtitle: 'Long QR payloads are trimmed to 4,000 characters.',
              icon: Icon(Symbols.info_rounded),
              subtitleMaxLines: 2,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          switch (payload) {
            final UrlPayload url => QrUrlResultBody(payload: url),
            final WifiPayload wifi => QrWifiResultBody(payload: wifi),
            final ContactPayload contact => QrContactResultBody(
              payload: contact,
            ),
            final TextPayload text => QrTextResultBody(payload: text),
          },
        ],
      ),
    );
  }
}
