import 'package:flutter/material.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../data/mock_pdf_tools.dart';
import '../../domain/pdf_tool.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../../core/widgets/sheets/sheet_option_tile.dart';
import '../../../../core/widgets/chips/status_chip.dart';

/// Full-height Toolkit Drawer modal implementing Frame 2 of Suite 06.
class PdfToolkitDrawer extends StatelessWidget {
  const PdfToolkitDrawer({
    super.key,
    required this.onClose,
    required this.onToolSelected,
    required this.onNavigateToOcr,
    required this.onShowAddPassword,
    this.onToolIdSelected,
  });

  final VoidCallback onClose;
  final ValueChanged<String> onToolSelected;
  final VoidCallback onNavigateToOcr;
  final VoidCallback onShowAddPassword;
  final ValueChanged<String>? onToolIdSelected;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onToolSelected,
    required VoidCallback onNavigateToOcr,
    required VoidCallback onShowAddPassword,
    ValueChanged<String>? onToolIdSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => PdfToolkitDrawer(
        onClose: () => Navigator.of(context).pop(),
        onToolSelected: onToolSelected,
        onNavigateToOcr: onNavigateToOcr,
        onShowAddPassword: onShowAddPassword,
        onToolIdSelected: onToolIdSelected,
      ),
    );
  }

  void _handleToolTap(BuildContext context, PdfTool tool) {
    Navigator.of(context).pop();
    if (onToolIdSelected != null) {
      onToolIdSelected!(tool.id);
      return;
    }
    if (tool.id == 'to_text') {
      onNavigateToOcr();
    } else if (tool.id == 'add_pass') {
      onShowAddPassword();
    } else {
      onToolSelected(tool.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final bool largeText = MediaQuery.textScalerOf(context).scale(12) > 13.5;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: AppBottomSheet(
        title: 'PDF Toolkit',
        subtitle: 'Manage, convert, and secure your PDF documents',
        onClose: onClose,
        trailing: const Padding(
          padding: EdgeInsets.only(top: AppSpacing.sm),
          child: StatusChip(label: '14 tools'),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Scrollable Tools Body
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: <Widget>[
                  // Section 1: PDF Document Tools (9 actions)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'PDF Document Tools',
                          style: AppTypography.headlineSm.copyWith(
                            color: onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '9 actions',
                        style: AppTypography.bodySm.copyWith(
                          fontSize: 12,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: largeText ? 3 : 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      mainAxisExtent:
                          48 + MediaQuery.textScalerOf(context).scale(12) * 3,
                    ),
                    itemCount: MockPdfTools.documentTools.length,
                    itemBuilder: (BuildContext context, int index) {
                      final PdfTool tool = MockPdfTools.documentTools[index];
                      return InkWell(
                        onTap: () => _handleToolTap(context, tool),
                        borderRadius: AppRadii.roundedInput,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: docColors.surfaceSubdued,
                            borderRadius: AppRadii.roundedInput,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: AppRadii.roundedMd,
                                ),
                                child: Icon(
                                  tool.icon,
                                  size: 20,
                                  color: onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tool.label,
                                style: AppTypography.labelSm.copyWith(
                                  color: onSurface,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Section 2: PDF to Other Format (3 cols)
                  Text(
                    'PDF to Other Format',
                    style: AppTypography.headlineSm.copyWith(color: onSurface),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: MockPdfTools.toOtherFormat.map((PdfTool tool) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            onTap: () => _handleToolTap(context, tool),
                            borderRadius: AppRadii.roundedInput,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: docColors.surfaceSubdued,
                                borderRadius: AppRadii.roundedInput,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: surface,
                                      borderRadius: AppRadii.roundedMd,
                                    ),
                                    child: Icon(
                                      tool.icon,
                                      size: 18,
                                      color: onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          tool.label,
                                          style: AppTypography.labelSm.copyWith(
                                            color: onSurface,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          tool.subtitle ?? '',
                                          style: AppTypography.bodySm.copyWith(
                                            fontSize: 12,
                                            color: muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Section 3: Other Format to PDF (2 cols)
                  Text(
                    'Other Format to PDF',
                    style: AppTypography.headlineSm.copyWith(color: onSurface),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: MockPdfTools.formatToPdf.map((PdfTool tool) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: InkWell(
                            onTap: () => _handleToolTap(context, tool),
                            borderRadius: AppRadii.roundedInput,
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: docColors.surfaceSubdued,
                                borderRadius: AppRadii.roundedInput,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: surface,
                                      borderRadius: AppRadii.roundedMd,
                                    ),
                                    child: Icon(
                                      tool.icon,
                                      size: 20,
                                      color: onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          tool.label,
                                          style: AppTypography.labelSm.copyWith(
                                            color: onSurface,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          tool.subtitle ?? '',
                                          style: AppTypography.bodySm.copyWith(
                                            fontSize: 12,
                                            color: muted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Section 4: More Options (2 list rows)
                  Text(
                    'More Options',
                    style: AppTypography.headlineSm.copyWith(color: onSurface),
                  ),
                  const SizedBox(height: 6),
                  for (final PdfTool tool in MockPdfTools.moreOptions)
                    SheetOptionTile(
                      icon: tool.icon,
                      label: tool.label,
                      onTap: () => _handleToolTap(context, tool),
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
