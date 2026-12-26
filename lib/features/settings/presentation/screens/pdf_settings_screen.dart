import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/dialogs/radio_dialog.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/settings_sub_providers.dart';
import '../../domain/pdf_defaults.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/inputs/app_switch.dart';

/// Settings sub-screen for default PDF page size, orientation, margins, quality, and OCR.
class PdfSettingsScreen extends ConsumerWidget {
  const PdfSettingsScreen({super.key, this.initialDialog});

  final String? initialDialog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PdfDefaults defaults = ref.watch(pdfDefaultsProvider);
    final PdfDefaultsNotifier notifier = ref.read(pdfDefaultsProvider.notifier);

    return Scaffold(
      appBar: const BackTitleBar(large: true, title: 'PDF Settings'),
      body: ListView(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.xl,
        ),
        children: <Widget>[
          SettingsSection(
            title: 'Defaults',
            children: <Widget>[
              SettingsTile(
                title: 'Default page size',
                subtitle: 'Used for new exports and page size tools',
                icon: const Icon(Symbols.description_rounded),
                valueText: defaults.pageSize.label,
                onTap: () async {
                  final PdfDefaultPageSize? picked =
                      await RadioDialog.show<PdfDefaultPageSize>(
                        context: context,
                        title: 'Default page size',
                        options: PdfDefaultPageSize.values,
                        initialValue: defaults.pageSize,
                        optionLabels: <PdfDefaultPageSize, String>{
                          for (final PdfDefaultPageSize v
                              in PdfDefaultPageSize.values)
                            v: v.label,
                        },
                      );
                  if (picked != null) notifier.setPageSize(picked);
                },
              ),
              SettingsTile(
                title: 'Orientation',
                subtitle: 'Page rotation for exported PDFs',
                icon: const Icon(Symbols.screen_rotation_rounded),
                valueText: defaults.orientation.label,
                onTap: () async {
                  final PdfDefaultOrientation? picked =
                      await RadioDialog.show<PdfDefaultOrientation>(
                        context: context,
                        title: 'Orientation',
                        options: PdfDefaultOrientation.values,
                        initialValue: defaults.orientation,
                        optionLabels: <PdfDefaultOrientation, String>{
                          for (final PdfDefaultOrientation v
                              in PdfDefaultOrientation.values)
                            v: v.label,
                        },
                      );
                  if (picked != null) notifier.setOrientation(picked);
                },
              ),
              SettingsTile(
                title: 'Margins',
                subtitle: 'White space around scanned pages',
                icon: const Icon(Symbols.margin_rounded),
                valueText: defaults.margin.label,
                onTap: () async {
                  final PdfDefaultMargin? picked =
                      await RadioDialog.show<PdfDefaultMargin>(
                        context: context,
                        title: 'Margins',
                        options: PdfDefaultMargin.values,
                        initialValue: defaults.margin,
                        optionLabels: <PdfDefaultMargin, String>{
                          for (final PdfDefaultMargin v
                              in PdfDefaultMargin.values)
                            v: v.label,
                        },
                      );
                  if (picked != null) notifier.setMargin(picked);
                },
              ),
              SettingsTile(
                title: 'Default quality',
                subtitle: 'Compression balance for exported PDFs',
                icon: const Icon(Symbols.tune_rounded),
                valueText: defaults.quality.label,
                onTap: () async {
                  final PdfDefaultQuality? picked =
                      await RadioDialog.show<PdfDefaultQuality>(
                        context: context,
                        title: 'Default quality',
                        options: PdfDefaultQuality.values,
                        initialValue: defaults.quality,
                        optionLabels: <PdfDefaultQuality, String>{
                          for (final PdfDefaultQuality v
                              in PdfDefaultQuality.values)
                            v: v.label,
                        },
                      );
                  if (picked != null) notifier.setQuality(picked);
                },
              ),
              SettingsTile(
                title: 'Searchable PDF by default',
                subtitle: 'Adds an OCR text layer to exported PDFs',
                icon: const Icon(Symbols.document_scanner_rounded),
                onTap: () => notifier.setSearchableByDefault(
                  !defaults.searchableByDefault,
                ),
                trailing: PillSwitch(
                  value: defaults.searchableByDefault,
                  onChanged: notifier.setSearchableByDefault,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenMargin,
              vertical: AppSpacing.md,
            ),
            child: Text(
              'These defaults apply automatically when opening Export or Page Size.',
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}
