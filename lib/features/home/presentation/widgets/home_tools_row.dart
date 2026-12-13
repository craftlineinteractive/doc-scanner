import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';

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
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _kShortcuts.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final _HomeShortcut item = _kShortcuts[index];
          return Semantics(
            button: true,
            label: item.label,
            child: InkWell(
              onTap: () => GoRouter.maybeOf(context)?.push(item.route),
              borderRadius: AppRadii.roundedCard,
              child: Container(
                width: 72,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: AppRadii.roundedCard,
                  border: Border.all(color: docColors.hairline),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: docColors.primaryTint,
                        borderRadius: AppRadii.roundedInput,
                      ),
                      child: Icon(item.icon, size: 18, color: primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
