import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inputs/settings_section.dart';
import '../../../../core/widgets/inputs/settings_tile.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/application/library_store.dart';
import '../../../pdf_tools/domain/pdf_source.dart';
import '../../../pdf_tools/presentation/sheets/zip_export_sheet.dart';
import '../flows/import_flows.dart';

class DocumentImportExportScreen extends ConsumerWidget {
  const DocumentImportExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ScanDocument> docs = ref.watch(libraryStoreProvider).documents;
    final bool hasDocs = docs.isNotEmpty;
    final int totalPages = docs.fold<int>(
      0,
      (int s, ScanDocument d) => s + d.pageCount,
    );
    final double totalMb = docs.fold<double>(
      0.0,
      (double s, ScanDocument d) => s + d.sizeMb,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const BackTitleBar(large: true, title: 'Import and Export'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  SettingsSection(
                    isInset: false,
                    title: 'Import',
                    children: <Widget>[
                      SettingsTile(
                        title: 'Import PDFs and images',
                        subtitle:
                            'Supported: PDF, JPG, PNG, WebP (up to 200 MB)',
                        icon: const Icon(Symbols.upload_file_rounded),
                        onTap: () => runImportFilesFlow(context),
                      ),
                      SettingsTile(
                        title: 'Import from gallery',
                        subtitle: 'Pick photos from your device library',
                        icon: const Icon(Symbols.photo_library_rounded),
                        onTap: () => runImportGalleryFlow(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SettingsSection(
                    isInset: false,
                    title: 'Export',
                    children: <Widget>[
                      SettingsTile(
                        title: 'Export all documents as ZIP',
                        subtitle: hasDocs
                            ? 'All documents (${docs.length})'
                            : 'No documents to export',
                        icon: const Icon(Symbols.folder_zip_rounded),
                        isEnabled: hasDocs,
                        onTap: hasDocs
                            ? () => ZipExportSheet.show(
                                context,
                                source: PdfSource(
                                  id: 'all_documents',
                                  name: 'All documents (${docs.length}).pdf',
                                  pageCount: totalPages.clamp(1, 500),
                                  sizeMb: totalMb.clamp(0.1, 1000.0),
                                ),
                              )
                            : null,
                      ),
                      SettingsTile(
                        title: 'Create a backup file',
                        subtitle: 'Save a restorable archive on this device',
                        icon: const Icon(Symbols.shield_rounded),
                        onTap: () => context.push(AppRoutes.localBackup),
                      ),
                    ],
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
