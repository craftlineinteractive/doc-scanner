import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../data/legal_content.dart';
import '../../domain/legal_document.dart';

enum LegalDocumentKind { privacy, terms }

class LegalScreen extends ConsumerStatefulWidget {
  const LegalScreen({super.key, required this.kind});

  final LegalDocumentKind kind;

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends ConsumerState<LegalScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showBackToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final bool shouldShow =
        _scrollController.hasClients && _scrollController.offset > 200;
    if (shouldShow != _showBackToTop && mounted) {
      setState(() => _showBackToTop = shouldShow);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LegalRepository repo = ref.watch(legalRepositoryProvider);
    final LegalDocument doc = widget.kind == LegalDocumentKind.privacy
        ? repo.privacyPolicy()
        : repo.termsOfUse();

    final bool hasDraftNotice =
        !kLegalTextIsFinal &&
        doc.sections.isNotEmpty &&
        doc.sections.first.heading == 'Draft notice';
    final List<LegalSection> bodySections = hasDraftNotice
        ? doc.sections.sublist(1)
        : doc.sections;

    final ColorScheme colors = Theme.of(context).colorScheme;
    final DocColors docColors = context.docColors;

    return Scaffold(
      floatingActionButton: _showBackToTop
          ? FloatingActionButton.small(
              tooltip: 'Back to top',
              onPressed: () {
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                );
              },
              child: const Icon(Symbols.arrow_upward_rounded),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BackTitleBar(title: doc.title),
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: <Widget>[
                  if (hasDraftNotice)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          0,
                        ),
                        child: InfoBanner(
                          icon: const Icon(Symbols.warning_amber_rounded),
                          title: doc.sections.first.heading,
                          subtitle: doc.sections.first.paragraphs.join(' '),
                          isWarning: true,
                          subtitleMaxLines: 4,
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: Text(
                        doc.lastUpdatedLabel,
                        style: AppTypography.labelMd.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    sliver: SliverList.separated(
                      itemCount: bodySections.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.lg),
                      itemBuilder: (BuildContext context, int index) {
                        final LegalSection section = bodySections[index];
                        return _LegalSectionBlock(section: section);
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: InkWell(
                        borderRadius: AppRadii.roundedCard,
                        onTap: () => showAppSnackbar(
                          context: context,
                          message: 'Opening links is coming later',
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: AppRadii.roundedCard,
                            border: Border.all(color: docColors.hairline),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Symbols.open_in_new_rounded,
                                color: colors.primary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  'Open full policy on our website',
                                  style: AppTypography.bodyLg.copyWith(
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                              Icon(
                                Symbols.chevron_right_rounded,
                                color: colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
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

class _LegalSectionBlock extends StatelessWidget {
  const _LegalSectionBlock({required this.section});

  final LegalSection section;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            section.heading,
            style: AppTypography.headlineSm.copyWith(color: colors.onSurface),
          ),
        ),
        for (final String p in section.paragraphs) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            p,
            style: AppTypography.bodyMd.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
        for (final String b in section.bullets) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '•  ',
                style: AppTypography.bodyMd.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: SelectableText(
                  b,
                  style: AppTypography.bodyMd.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
