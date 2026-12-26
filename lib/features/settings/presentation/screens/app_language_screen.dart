import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/expandable_search_title_bar.dart';
import '../../application/settings_sub_providers.dart';
import '../../domain/app_language.dart';

/// Settings sub-screen for selecting the app display language (UI preview only).
class AppLanguageScreen extends ConsumerStatefulWidget {
  const AppLanguageScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<AppLanguageScreen> createState() => _AppLanguageScreenState();
}

class _AppLanguageScreenState extends ConsumerState<AppLanguageScreen> {
  String _query = '';

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
  }

  @override
  void didUpdateWidget(covariant AppLanguageScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) {
      setState(() => _query = widget.initialQuery);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final AppLanguage selected = ref.watch(appLanguageProvider);
    final List<AppLanguage> filtered = searchAppLanguages(_query);

    return Scaffold(
      body: Column(
        children: <Widget>[
          ExpandableSearchTitleBar(
            title: 'App Language',
            hintText: 'Search languages',
            initialQuery: _query,
            onQueryChanged: (String v) => setState(() => _query = v),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Column(
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screenMargin,
                      AppSpacing.sm,
                      AppSpacing.screenMargin,
                      0,
                    ),
                    child: InfoBanner(
                      icon: Icon(Symbols.info_rounded),
                      title: 'Preview only',
                      subtitle: 'App text stays in English while testing.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: EmptyState(
                              showScanHints: false,
                              title: 'No languages found',
                              description:
                                  'Try searching by English or native language name.',
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(
                              AppSpacing.screenMargin,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (BuildContext context, int index) {
                              final AppLanguage lang = filtered[index];
                              final bool isSelected =
                                  lang.code == selected.code;
                              return Semantics(
                                selected: isSelected,
                                button: true,
                                child: Material(
                                  color: isSelected
                                      ? docColors.accentButton
                                      : Theme.of(context).cardTheme.color,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadii.roundedCard,
                                  ),
                                  child: InkWell(
                                    borderRadius: AppRadii.roundedCard,
                                    onTap: () {
                                      ref
                                          .read(appLanguageProvider.notifier)
                                          .select(lang);
                                      showAppSnackbar(
                                        context: context,
                                        message:
                                            'Language set to ${lang.englishName}',
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.md,
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  lang.nativeName,
                                                  style: AppTypography.bodyLg
                                                      .copyWith(
                                                        color: isSelected
                                                            ? docColors.onAccent
                                                            : Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurface,
                                                        fontWeight: isSelected
                                                            ? FontWeight.w600
                                                            : FontWeight.w500,
                                                      ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  lang.englishName,
                                                  style: AppTypography.bodySm
                                                      .copyWith(
                                                        color: isSelected
                                                            ? docColors.onAccent
                                                                  .withValues(
                                                                    alpha: 0.78,
                                                                  )
                                                            : context.mutedText,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (isSelected)
                                            Icon(
                                              Symbols.check_rounded,
                                              color: docColors.onAccent,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
