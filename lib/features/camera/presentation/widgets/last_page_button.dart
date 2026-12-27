import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../scan_review/application/page_look_provider.dart';
import '../../../scan_review/application/scan_session_provider.dart';
import '../../../scan_review/domain/scan_page.dart';
import '../../../scan_review/presentation/widgets/looked_page_view.dart';

/// Small picture of the page taken last with the number of pages. Opens
/// Review.
class LastPageButton extends ConsumerWidget {
  const LastPageButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (ScanPage? page, int count) = ref.watch(
      scanSessionProvider.select(
        (ScanSessionState s) => (s.pages.lastOrNull, s.pageCount),
      ),
    );
    if (page == null) return const SizedBox.shrink();
    final String? path = page.photo?.path;
    final Widget picture;
    if (path == null) {
      picture = const Icon(Symbols.description_rounded, color: Colors.white);
    } else if (page.photo!.degrees == null) {
      // Not cropped yet: the photo as it was taken.
      picture = Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: 160,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else {
      picture = LookedPageView(
        key: ValueKey<String>(page.id),
        picture: stripPicture(page, page.filter),
        fit: BoxFit.cover,
      );
    }
    return Semantics(
      button: true,
      label: count == 1 ? '1 page, open review' : '$count pages, open review',
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: 'Review',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 56,
            height: 70,
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: Container(
                    width: 46,
                    height: 62,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: AppRadii.roundedSm,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: picture,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    height: 20,
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.cameraAccent,
                      borderRadius: AppRadii.roundedPill,
                    ),
                    child: Text(
                      '$count',
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
