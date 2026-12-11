import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../application/ocr_language_providers.dart';
import '../../domain/language_rules.dart';
import '../../domain/language_search.dart';
import '../../domain/ocr_language.dart';
import '../dialogs/language_dialogs.dart';
import '../widgets/language_row_tile.dart';

/// Quick modal sheet to pick an installed OCR language or download a new pack.
class LanguagePickerSheet extends ConsumerStatefulWidget {
  const LanguagePickerSheet({super.key});

  /// Opens [LanguagePickerSheet] inside [AppBottomSheet].
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppBottomSheet(
        title: 'OCR Language',
        onClose: () => Navigator.of(context).pop(),
        child: const LanguagePickerSheet(),
      ),
    );
  }

  @override
  ConsumerState<LanguagePickerSheet> createState() =>
      _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends ConsumerState<LanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<OcrLanguage> all = ref.watch(ocrLanguagesProvider);
    final String defaultCode = ref.watch(ocrDefaultLanguageProvider);
    final List<OcrLanguage> filtered = filterLanguages(all, _query);
    final List<OcrLanguage> downloaded = filtered
        .where(LanguageRules.isDownloaded)
        .toList(growable: false);
    final List<OcrLanguage> available = filtered
        .where((OcrLanguage l) => !LanguageRules.isDownloaded(l))
        .toList(growable: false);

    final List<Widget> listItems = <Widget>[
      if (downloaded.isNotEmpty) ...<Widget>[
        const _SectionLabel(title: 'Downloaded'),
        for (final OcrLanguage lang in downloaded)
          LanguageRowTile(
            language: lang,
            isDefault: lang.code == defaultCode,
            isPickerMode: true,
            onSelect: () {
              ref.read(ocrLanguagesProvider.notifier).setDefault(lang.code);
              Navigator.of(context).pop();
            },
          ),
      ],
      if (available.isNotEmpty) ...<Widget>[
        const _SectionLabel(title: 'Available'),
        for (final OcrLanguage lang in available)
          LanguageRowTile(
            language: lang,
            isDefault: false,
            isPickerMode: true,
            onDownload: () =>
                triggerLanguageDownloadWithPrompt(context, ref, lang),
            onCancelDownload: () =>
                ref.read(ocrLanguagesProvider.notifier).cancel(lang.code),
          ),
      ],
    ];

    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final DocColors docColors = context.docColors;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppSearchField(
              controller: _searchController,
              hintText: 'Search languages',
              onChanged: (String v) => setState(() => _query = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: listItems.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: Text(
                        'No languages found',
                        style: AppTypography.bodyMd.copyWith(color: muted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: listItems.length,
                      itemBuilder: (_, int index) => listItems[index],
                    ),
            ),
            Divider(height: AppSpacing.md, color: docColors.hairline),
            Center(
              child: TextActionButton(
                label: 'Manage languages',
                onPressed: () {
                  final NavigatorState nav = Navigator.of(context);
                  nav.pop();
                  nav.context.push(AppRoutes.ocrLanguages);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.labelSm.copyWith(
          color: muted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}
