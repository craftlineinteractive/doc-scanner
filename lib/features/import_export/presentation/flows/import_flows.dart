import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../export/application/export_options_provider.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../home/application/library_store.dart';
import '../../../pdf_tools/domain/images_to_pdf_spec.dart';
import '../../../pdf_tools/domain/pdf_source.dart';
import '../../../pdf_tools/domain/tool_job.dart';
import '../../../pdf_tools/presentation/dialogs/simulated_job_dialog.dart';
import '../../../pdf_tools/presentation/sheets/image_picker_sheet.dart';
import '../../../pdf_tools/presentation/sheets/pdf_source_picker_sheet.dart';
import '../../domain/import_rules.dart';
import '../dialogs/import_summary_dialog.dart';
import '../sheets/import_picker_sheet.dart';

/// Opens the multi-select file import picker, validates, and adds documents.
Future<void> runImportFilesFlow(BuildContext context) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  final List<ImportCandidate>? picked = await ImportPickerSheet.pick(context);
  if (picked == null || picked.isEmpty || !context.mounted) return;

  final ImportBatchPlan plan = validateImportBatch(picked);
  final bool? proceed = await ImportSummaryDialog.show(context, plan);
  if (proceed != true || !context.mounted || plan.accepted.isEmpty) return;

  final List<AcceptedImport> ok = plan.accepted;
  final double totalMb = ok.fold<double>(0.0, (double s, a) => s + a.sizeMb);
  container.read(libraryStoreProvider.notifier).addImportedDocuments(ok);

  final String word = ok.length == 1 ? 'document' : 'documents';
  await SimulatedJobDialog.runWithContext(
    context,
    label: 'Importing ${ok.length} $word...',
    screenTitle: 'Import and Export',
    pageCount: ok.length,
    result: ToolResult(
      title: '${ok.length} $word imported',
      fileNames: ok.map((AcceptedImport a) => a.finalTitle).toList(),
      sizeLabel: '${totalMb.toStringAsFixed(1)} MB',
      pageCount: ok.length,
      locationLabel: 'Doc Scanner / Library',
    ),
  );
}

/// Opens the gallery image picker, runs a simulated import job, and adds documents.
Future<void> runImportGalleryFlow(BuildContext context) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  final List<ImageItem>? images = await ImagePickerSheet.pick(context);
  if (images == null || images.isEmpty || !context.mounted) return;

  final List<AcceptedImport> items = images
      .map(
        (ImageItem img) => AcceptedImport(
          finalTitle: img.name,
          sourceName: '${img.name}.jpg',
          sizeMb: img.sizeMb,
          isImage: true,
        ),
      )
      .toList(growable: false);

  final double totalMb = items.fold<double>(0.0, (double s, a) => s + a.sizeMb);
  container.read(libraryStoreProvider.notifier).addImportedDocuments(items);

  final String word = items.length == 1 ? 'document' : 'documents';
  await SimulatedJobDialog.runWithContext(
    context,
    label: 'Importing ${items.length} $word...',
    screenTitle: 'Import and Export',
    pageCount: items.length,
    result: ToolResult(
      title: '${items.length} $word imported',
      fileNames: items.map((AcceptedImport a) => a.finalTitle).toList(),
      sizeLabel: '${totalMb.toStringAsFixed(1)} MB',
      pageCount: items.length,
      locationLabel: 'Doc Scanner / Library',
    ),
  );
}

/// Picks one PDF source and opens the Export sheet preconfigured for JPG images.
Future<void> runPdfAsImageFlow(BuildContext context) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  final PdfSource? picked = await PdfSourcePickerSheet.pickSingle(context);
  if (picked == null || !context.mounted) return;

  container
      .read(exportOptionsProvider.notifier)
      .configure(
        title: picked.baseName,
        pageCount: picked.pageCount,
        format: ExportFormat.jpg,
      );
  await ExportSheet.show(context, initialFormat: ExportFormat.jpg);
}
