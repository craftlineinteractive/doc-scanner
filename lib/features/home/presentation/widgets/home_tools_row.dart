import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class _HomeShortcut {
  const _HomeShortcut(this.label, this.icon, this.route);

  final String label;
  final IconData icon;
  final String route;
}

const List<_HomeShortcut> _kShortcuts = <_HomeShortcut>[
  _HomeShortcut('Merge PDF', Symbols.merge_type_rounded, AppRoutes.mergePdf),
  _HomeShortcut('Compress', Symbols.compress_rounded, AppRoutes.compressPdf),
  _HomeShortcut('Signature', Symbols.draw_rounded, AppRoutes.signatures),
  _HomeShortcut(
    'QR Scanner',
    Symbols.qr_code_scanner_rounded,
    '${AppRoutes.camera}?mode=qrScanner',
  ),
  _HomeShortcut(
    'Images to PDF',
    Symbols.photo_library_rounded,
    AppRoutes.imagesToPdf,
  ),
  _HomeShortcut('Text to PDF', Symbols.notes_rounded, AppRoutes.textToPdf),
];

/// Compact horizontal shortcut row shown on Home when Settings Tools Shortcut is on.
class HomeToolsRow extends StatelessWidget {
  const HomeToolsRow({super.key});

  @override
  Widget build(BuildContext context) {
    // Read here, not in the list: list items do not follow a live theme change.
    final Color? tile = Theme.of(context).cardTheme.color;
    final Color ink = Theme.of(context).colorScheme.onSurface;
    final double labelSize = MediaQuery.textScalerOf(context).scale(12);
    return SizedBox(
      height: 70 + labelSize * 2.9,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _kShortcuts.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (BuildContext context, int index) {
          final _HomeShortcut item = _kShortcuts[index];
          return Semantics(
            button: true,
            label: item.label,
            excludeSemantics: true,
            onTap: () => GoRouter.maybeOf(context)?.push(item.route),
            child: SizedBox(
              width: math.max(76, labelSize * 5.6),
              child: Column(
                children: <Widget>[
                  Material(
                    color: tile,
                    borderRadius: AppRadii.roundedCard,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => GoRouter.maybeOf(context)?.push(item.route),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: Icon(
                          item.icon,
                          size: 26,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSm.copyWith(
                      fontWeight: FontWeight.w500,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
