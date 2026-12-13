import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/icon_circle_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/connectivity_banner.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/ocr_language_providers.dart';
import '../../data/mock_language_catalog.dart';
import '../../domain/language_rules.dart';
import '../../domain/language_search.dart';
import '../../domain/ocr_language.dart';
import '../dialogs/language_dialogs.dart';
import '../sheets/language_picker_sheet.dart';
import '../widgets/language_manager_widgets.dart';
import '../widgets/language_row_tile.dart';

/// Full-screen manager for downloaded and available OCR language models.
class OcrLanguageManagerScreen extends ConsumerStatefulWidget {
  const OcrLanguageManagerScreen({
    super.key,
    this.initialState,
    this.initialQuery,
  });

  final String? initialState;
  final String? initialQuery;

  @override
  ConsumerState<OcrLanguageManagerScreen> createState() =>
      _OcrLanguageManagerScreenState();
}

class _OcrLanguageManagerScreenState
    extends ConsumerState<OcrLanguageManagerScreen> {
  final TextEditingController _searchController = TextEditingController();
  late OcrLanguageTab _tab;
  bool _searchOpen = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tab = _initialTabForState(widget.initialState);
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchOpen = true;
      _query = widget.initialQuery!;
      _searchController.text = _query;
    }
    if (widget.initialState != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
    }
  }

  @override
  void didUpdateWidget(covariant OcrLanguageManagerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState ||
        oldWidget.initialQuery != widget.initialQuery) {
      setState(() {
        _tab = _initialTabForState(widget.initialState);
        _query = widget.initialQuery ?? '';
        _searchController.text = _query;
        _searchOpen = _query.isNotEmpty;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final ModalRoute<dynamic>? hostRoute = ModalRoute.of(context);
        if (hostRoute != null && !hostRoute.isCurrent) {
          Navigator.of(context).popUntil((Route<dynamic> r) => r == hostRoute);
        }
        _applyInitialState();
      });
    }
  }

  OcrLanguageTab _initialTabForState(String? state) {
    if (state == 'available' || state == 'availableStates') {
      return OcrLanguageTab.available;
    }
    return OcrLanguageTab.downloaded;
  }

  void _applyInitialState() {
    if (!mounted) return;
    final OcrLanguagesController controller = ref.read(
      ocrLanguagesProvider.notifier,
    );
    switch (widget.initialState) {
      case 'picker':
        controller.freezeState(mockLanguageCatalog);
        LanguagePickerSheet.show(context);
      case 'pickerDownloading':
        controller.freezeState(<OcrLanguage>[
          for (final OcrLanguage lang in mockLanguageCatalog)
            if (lang.code == 'gu')
              lang.copyWith(
                status: LanguageStatus.downloading,
                downloadProgress: 0.62,
              )
            else
              lang,
        ]);
        LanguagePickerSheet.show(context);
      case 'availableStates':
        controller.freezeState(<OcrLanguage>[
          for (final OcrLanguage lang in mockLanguageCatalog)
            if (lang.code == 'gu')
              lang.copyWith(
                status: LanguageStatus.downloading,
                downloadProgress: 0.62,
              )
            else if (lang.code == 'mr')
              lang.copyWith(status: LanguageStatus.failed)
            else
              lang,
        ]);
      case 'updateAvailable':
        controller.freezeState(mockLanguageCatalog);
      case 'noResults':
        controller.freezeState(mockLanguageCatalog);
        setState(() {
          _searchOpen = true;
          _query = 'klingon';
          _searchController.text = _query;
        });
      case 'mobileDataDialog':
        controller.freezeState(mockLanguageCatalog);
        MobileDataDownloadDialog.show(
          context,
          mockLanguageCatalog.firstWhere((OcrLanguage l) => l.code == 'gu'),
        );
      case 'deleteDialog':
        controller.freezeState(mockLanguageCatalog);
        DeleteLanguageDialog.show(
          context,
          mockLanguageCatalog.firstWhere((OcrLanguage l) => l.code == 'hi'),
        );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<OcrLanguage> all = ref.watch(ocrLanguagesProvider);
    final String defaultCode = ref.watch(ocrDefaultLanguageProvider);
    final bool wifiOnly = ref.watch(languageDownloadSettingsProvider);

    final int downloadedTotal = all.where(LanguageRules.isDownloaded).length;
    final int availableTotal = all.length - downloadedTotal;
    final int usedMb = LanguageRules.storageUsedMb(all);
    final List<OcrLanguage> filtered = filterLanguages(all, _query);
    final List<OcrLanguage> tabItems = filtered
        .where(
          (OcrLanguage l) => _tab == OcrLanguageTab.downloaded
              ? LanguageRules.isDownloaded(l)
              : !LanguageRules.isDownloaded(l),
        )
        .toList(growable: false);

    final DocColors docColors = context.docColors;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BackTitleBar(
              title: 'OCR Languages',
              actions: <Widget>[
                IconCircleButton(
                  icon: Icon(
                    _searchOpen
                        ? Symbols.close_rounded
                        : Symbols.search_rounded,
                  ),
                  tooltip: _searchOpen ? 'Close search' : 'Search languages',
                  onPressed: () {
                    setState(() {
                      _searchOpen = !_searchOpen;
                      if (!_searchOpen) {
                        _query = '';
                        _searchController.clear();
                      }
                    });
                  },
                ),
              ],
            ),
            const ConnectivityBanner(),
            if (_searchOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  0,
                  AppSpacing.screenMargin,
                  AppSpacing.sm,
                ),
                child: AppSearchField(
                  controller: _searchController,
                  autofocus: widget.initialState != 'noResults',
                  hintText: 'Search languages',
                  onChanged: (String v) => setState(() => _query = v),
                ),
              ),
            LanguageSummaryBanner(
              downloadedTotal: downloadedTotal,
              usedMb: usedMb,
            ),
            const SizedBox(height: AppSpacing.md),
            LanguageTabBar(
              selected: _tab,
              downloadedCount: downloadedTotal,
              availableCount: availableTotal,
              onChanged: (OcrLanguageTab tab) => setState(() => _tab = tab),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: tabItems.isEmpty
                  ? Center(
                      child: Text(
                        'No languages found',
                        style: AppTypography.bodyMd.copyWith(color: muted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenMargin,
                      ),
                      itemCount: tabItems.length,
                      itemBuilder: (BuildContext context, int index) {
                        final OcrLanguage lang = tabItems[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadii.roundedCard,
                            side: BorderSide(color: docColors.hairline),
                          ),
                          child: LanguageRowTile(
                            language: lang,
                            isDefault: lang.code == defaultCode,
                            isPickerMode: false,
                            onSelect: () => _onSelectDefault(lang),
                            onDownload: () => triggerLanguageDownloadWithPrompt(
                              context,
                              ref,
                              lang,
                            ),
                            onUpdate: () => triggerLanguageDownloadWithPrompt(
                              context,
                              ref,
                              lang,
                              isUpdate: true,
                            ),
                            onCancelDownload: () => ref
                                .read(ocrLanguagesProvider.notifier)
                                .cancel(lang.code),
                            onRetry: () => ref
                                .read(ocrLanguagesProvider.notifier)
                                .retry(lang.code),
                            onDelete: () => _confirmDelete(lang),
                          ),
                        );
                      },
                    ),
            ),
            LanguageWifiFooter(
              wifiOnly: wifiOnly,
              usedMb: usedMb,
              onChanged: (bool v) => ref
                  .read(languageDownloadSettingsProvider.notifier)
                  .setWifiOnly(v),
            ),
          ],
        ),
      ),
    );
  }

  void _onSelectDefault(OcrLanguage lang) {
    final bool changed = ref
        .read(ocrLanguagesProvider.notifier)
        .setDefault(lang.code);
    if (changed) {
      showAppSnackbar(
        context: context,
        message: '${lang.englishName} is now the default OCR language',
      );
    }
  }

  Future<void> _confirmDelete(OcrLanguage lang) async {
    final bool? confirmed = await DeleteLanguageDialog.show(context, lang);
    if (confirmed == true) {
      ref.read(ocrLanguagesProvider.notifier).delete(lang.code);
    }
  }
}
