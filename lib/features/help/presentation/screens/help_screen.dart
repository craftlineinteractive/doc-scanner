import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/help_providers.dart';
import '../../domain/faq.dart';
import '../widgets/faq_accordion_card.dart';

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({
    super.key,
    this.initialQuery,
    this.initialCategory,
    this.initialOpenId,
  });

  final String? initialQuery;
  final String? initialCategory;
  final String? initialOpenId;

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  late final TextEditingController _searchController;
  final Set<String> _expandedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    if (widget.initialOpenId != null && widget.initialOpenId!.isNotEmpty) {
      _expandedIds.add(widget.initialOpenId!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialParams());
  }

  @override
  void didUpdateWidget(covariant HelpScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery ||
        oldWidget.initialCategory != widget.initialCategory ||
        oldWidget.initialOpenId != widget.initialOpenId) {
      _searchController.text = widget.initialQuery ?? '';
      _expandedIds.clear();
      if (widget.initialOpenId != null && widget.initialOpenId!.isNotEmpty) {
        _expandedIds.add(widget.initialOpenId!);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialParams());
    }
  }

  void _applyInitialParams() {
    if (!mounted) return;
    final HelpSearchNotifier notifier = ref.read(helpSearchProvider.notifier);
    notifier.setQuery(widget.initialQuery ?? '');
    notifier.setCategory(_parseCategory(widget.initialCategory));
  }

  FaqCategory? _parseCategory(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final FaqCategory c in FaqCategory.values) {
      if (c.name == raw) return c;
    }
    return null;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFeedback(String type) {
    context.push('${AppRoutes.feedback}?type=$type');
  }

  @override
  Widget build(BuildContext context) {
    final HelpSearchState search = ref.watch(helpSearchProvider);
    final List<FaqItem> items = ref.watch(filteredFaqProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isSearching = search.query.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const BackTitleBar(title: 'Help and FAQ'),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: AppSearchField(
                controller: _searchController,
                hintText: 'Search help',
                onChanged: ref.read(helpSearchProvider.notifier).setQuery,
                trailingAction: isSearching
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Symbols.close_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(helpSearchProvider.notifier).setQuery('');
                        },
                      )
                    : null,
              ),
            ),
            if (isSearching)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  '${items.length} ${items.length == 1 ? 'answer' : 'answers'}',
                  style: AppTypography.labelMd.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: search.category == null,
                      onSelected: (_) => ref
                          .read(helpSearchProvider.notifier)
                          .setCategory(null),
                    ),
                  ),
                  for (final FaqCategory category in FaqCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(category.label),
                        selected: search.category == category,
                        onSelected: (_) => ref
                            .read(helpSearchProvider.notifier)
                            .setCategory(category),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      primaryIcon: Symbols.help_outline_rounded,
                      title: 'No answers found',
                      description: 'Try different words or contact us.',
                      action: PrimaryButton(
                        label: 'Contact us',
                        onPressed: () => _openFeedback('question'),
                      ),
                      showScanHints: false,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      itemCount: items.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (BuildContext context, int index) {
                        if (index == items.length) {
                          return HelpFooterCard(
                            onContactUs: () => _openFeedback('question'),
                            onSendFeedback: () => _openFeedback('problem'),
                          );
                        }
                        final FaqItem item = items[index];
                        final bool expanded = _expandedIds.contains(item.id);
                        return FaqAccordionCard(
                          item: item,
                          isExpanded: expanded,
                          query: search.query,
                          onToggle: () {
                            setState(() {
                              if (expanded) {
                                _expandedIds.remove(item.id);
                              } else {
                                _expandedIds.add(item.id);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
