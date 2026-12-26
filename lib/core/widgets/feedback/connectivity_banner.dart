import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../features/system_states/application/system_state_providers.dart';
import '../../../features/system_states/domain/connectivity_status.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../theme/doc_colors.dart';
import '../buttons/icon_circle_button.dart';
import '../../theme/app_radii.dart';

/// Slim warning banner shown when the device is offline, dismissible for the session.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key, this.forceVisible, this.onDismiss});

  final bool? forceVisible;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isOffline =
        forceVisible ??
        (ref.watch(connectionStatusProvider) == ConnectionStatus.offline &&
            !ref.watch(offlineBannerDismissedProvider));
    if (!isOffline) return const SizedBox.shrink();

    final DocColors docColors = context.docColors;
    return Semantics(
      // Keeps the message and its close button apart for screen readers.
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          0,
          AppSpacing.screenMargin,
          AppSpacing.sm,
        ),
        child: Material(
          color: docColors.goldTint,
          borderRadius: AppRadii.roundedCard,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Symbols.wifi_off_rounded,
                  size: 18,
                  color: docColors.goldText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      "You're offline. Backup and downloads resume when you're back online.",
                      style: AppTypography.bodySm.copyWith(
                        color: docColors.goldText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                IconCircleButton(
                  icon: Icon(
                    Symbols.close_rounded,
                    size: 18,
                    color: docColors.goldText,
                  ),
                  tooltip: 'Dismiss offline banner',
                  size: 40,
                  onPressed:
                      onDismiss ??
                      () => ref
                          .read(offlineBannerDismissedProvider.notifier)
                          .dismiss(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
