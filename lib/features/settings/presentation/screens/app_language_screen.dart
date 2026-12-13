import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/cards/info_banner.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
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
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _searchController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DocColors docColors = context.docColors;
    final AppLanguage selected = ref.watch(appLanguageProvider);
    final List<AppLanguage> filtered = searchAppLanguages(_query);

    return Scaffold(
      appBar: const BackTitleBar(title: 'App Language'),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.sm,
              AppSpacing.screenMargin,
              AppSpacing.sm,
            ),
            child: AppSearchField(
              controller: _searchController,
              hintText: 'Search languages',
              onChanged: (String v) => setState(() => _query = v),
              trailingAction: _query.isEmpty
                  ? null
                  : IconCircleButton(
                      icon: const Icon(Symbols.close_rounded, size: 18),
                      tooltip: 'Clear search',
                      size: 36,
                      onPressed: () => setState(() {
                        _searchController.clear();
                        _query = '';
                      }),
                    ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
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
                    padding: const EdgeInsets.all(AppSpacing.screenMargin),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (BuildContext context, int index) {
                      final AppLanguage lang = filtered[index];
                      final bool isSelected = lang.code == selected.code;
                      return Semantics(
                        selected: isSelected,
                        button: true,
                        child: Material(
                          color: isSelected
                              ? docColors.primaryTint
                              : Theme.of(context).cardTheme.color,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadii.roundedCard,
                            side: BorderSide(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : docColors.hairline,
                            ),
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
                                          style: AppTypography.bodyLg.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lang.englishName,
                                          style: AppTypography.bodySm.copyWith(
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      Symbols.check_rounded,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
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
    );
  }
}
