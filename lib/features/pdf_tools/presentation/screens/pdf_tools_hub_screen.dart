import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/expandable_search_title_bar.dart';
import '../../data/mock_pdf_tools.dart';
import '../../domain/pdf_tool.dart';
import '../flows/pdf_tool_dispatcher.dart';

class _HubSection {
  const _HubSection(this.title, this.tools);

  final String title;
  final List<PdfTool> tools;
}

const PdfTool _kCompressTool = PdfTool(
  id: 'compress_pdf',
  label: 'Compress',
  icon: Symbols.compress_rounded,
  group: PdfToolGroup.pdfDocumentTools,
);

/// Searchable PDF Tools Hub grouping Organise, Optimise, Create, Convert, and Open tools.
class PdfToolsHubScreen extends ConsumerStatefulWidget {
  const PdfToolsHubScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<PdfToolsHubScreen> createState() => _PdfToolsHubScreenState();
}

class _PdfToolsHubScreenState extends ConsumerState<PdfToolsHubScreen> {
  String _query = '';

  static final List<_HubSection> _sections = <_HubSection>[
    _HubSection('Organise', <PdfTool>[
      MockPdfTools.documentTools[1], // Merge Files
      MockPdfTools.documentTools[3], // Split PDF
      MockPdfTools.documentTools[5], // Rotate/Del
      MockPdfTools.documentTools[4], // Page Size
    ]),
    _HubSection('Optimise and protect', <PdfTool>[
      _kCompressTool,
      MockPdfTools.documentTools[6], // Add Pass
      MockPdfTools.documentTools[7], // Unlock
    ]),
    _HubSection('Create', <PdfTool>[
      MockPdfTools.formatToPdf[0], // Image to PDF
      MockPdfTools.formatToPdf[1], // Text to PDF
      MockPdfTools.documentTools[2], // Add Gallery
    ]),
    _HubSection('Convert', <PdfTool>[
      MockPdfTools.toOtherFormat[2], // To ZIP
      MockPdfTools.toOtherFormat[0], // To Image
      MockPdfTools.toOtherFormat[1], // To Text
    ]),
    _HubSection('Open', <PdfTool>[
      MockPdfTools.documentTools[0], // Open PDF
    ]),
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
  }

  @override
  void didUpdateWidget(covariant PdfToolsHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) {
      setState(() => _query = widget.initialQuery);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    final List<_HubSection> visible = <_HubSection>[];
    for (final _HubSection section in _sections) {
      final List<PdfTool> matched = q.isEmpty
          ? section.tools
          : section.tools
                .where((PdfTool t) => t.label.toLowerCase().contains(q))
                .toList();
      if (matched.isNotEmpty) {
        visible.add(_HubSection(section.title, matched));
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: <Widget>[
          ExpandableSearchTitleBar(
            title: 'PDF Tools',
            hintText: 'Search PDF tools...',
            initialQuery: _query,
            onQueryChanged: (String v) => setState(() => _query = v),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: visible.isEmpty
                  ? EmptyState(
                      illustration: Icon(
                        Symbols.search_off_rounded,
                        size: 48,
                        color: context.mutedText,
                      ),
                      title: 'No tools found',
                      description:
                          'Try a different keyword like Merge, Split, or ZIP.',
                      showScanHints: false,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.screenMargin),
                      itemCount: visible.length,
                      itemBuilder: (BuildContext context, int index) {
                        final _HubSection sec = visible[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                sec.title,
                                style: AppTypography.headlineSm.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              GridView.builder(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      mainAxisSpacing: AppSpacing.sm,
                                      crossAxisSpacing: AppSpacing.sm,
                                      mainAxisExtent:
                                          78 +
                                          MediaQuery.textScalerOf(
                                                context,
                                              ).scale(13) *
                                              4,
                                    ),
                                itemCount: sec.tools.length,
                                itemBuilder: (BuildContext context, int tIdx) {
                                  final PdfTool tool = sec.tools[tIdx];
                                  return _HubToolTile(
                                    tool: tool,
                                    onTap: () =>
                                        dispatchPdfTool(context, ref, tool.id),
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubToolTile extends StatelessWidget {
  const _HubToolTile({required this.tool, required this.onTap});

  final PdfTool tool;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: tool.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.roundedCard,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: AppRadii.roundedCard,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedInput,
                ),
                child: Icon(tool.icon, color: primary, size: 22),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tool.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.labelSm.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (tool.subtitle != null) ...<Widget>[
                const SizedBox(height: 1),
                Text(
                  tool.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelSm.copyWith(
                    color: context.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
