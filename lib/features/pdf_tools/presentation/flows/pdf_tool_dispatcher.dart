import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../export/application/export_options_provider.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_source.dart';
import '../dialogs/insert_images_dialog.dart';
import '../flows/pdf_protection_flows.dart';
import '../sheets/google_drive_link_sheet.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../sheets/zip_export_sheet.dart';

/// Opens the PDF source picker, enforces unlock if encrypted, then opens PDF Viewer.
Future<void> runOpenPdfFlow(BuildContext context, WidgetRef ref) async {
  final PdfSource? picked = await PdfSourcePickerSheet.pickSingle(context);
  if (picked == null || !context.mounted) return;
  final bool unlocked = await requireUnlocked(context, ref, picked);
  if (!unlocked || !context.mounted) return;
  final String encodedTitle = Uri.encodeComponent(picked.name);
  GoRouter.maybeOf(context)?.push('${AppRoutes.pdfViewer}?title=$encodedTitle');
}

/// Dispatches any PDF Toolkit or Hub tool ID to its interactive screen or flow.
Future<void> dispatchPdfTool(
  BuildContext context,
  WidgetRef ref,
  String toolId, {
  PdfSource? currentSource,
}) async {
  final GoRouter? router = GoRouter.maybeOf(context);
  final String sourceQuery = currentSource != null
      ? '?source=${currentSource.id}'
      : '';

  switch (toolId) {
    case 'open_pdf':
      await runOpenPdfFlow(context, ref);
      return;
    case 'merge_files':
      router?.push('${AppRoutes.mergePdf}$sourceQuery');
      return;
    case 'add_gallery':
      await runAddImagesToPdfFlow(context, ref, source: currentSource);
      return;
    case 'split_pdf':
      router?.push('${AppRoutes.splitPdf}$sourceQuery');
      return;
    case 'page_size':
      router?.push('${AppRoutes.pdfPageSize}$sourceQuery');
      return;
    case 'rotate_del':
      router?.push('${AppRoutes.pdfPages}$sourceQuery');
      return;
    case 'compress_pdf':
      router?.push('${AppRoutes.compressPdf}$sourceQuery');
      return;
    case 'add_pass':
      await runAddPasswordFlow(context, ref, source: currentSource);
      return;
    case 'unlock':
      await runUnlockPdfFlow(context, ref, source: currentSource);
      return;
    case 'signature':
      router?.push(AppRoutes.signPlacement);
      return;
    case 'to_image':
      if (currentSource != null) {
        ref
            .read(exportOptionsProvider.notifier)
            .configure(
              ids: <String>[currentSource.id],
              title: currentSource.baseName,
              pageCount: currentSource.pageCount,
              format: ExportFormat.jpg,
            );
      }
      await ExportSheet.show(context, initialFormat: ExportFormat.jpg);
      return;
    case 'to_text':
      router?.push(AppRoutes.ocrResult);
      return;
    case 'to_zip':
      final PdfSource? target =
          currentSource ?? await PdfSourcePickerSheet.pickSingle(context);
      if (target != null && context.mounted) {
        await ZipExportSheet.show(context, source: target);
      }
      return;
    case 'image_to_pdf':
      router?.push(AppRoutes.imagesToPdf);
      return;
    case 'text_to_pdf':
      router?.push(AppRoutes.textToPdf);
      return;
    case 'share_long_image':
      if (currentSource != null) {
        ref
            .read(exportOptionsProvider.notifier)
            .configure(
              ids: <String>[currentSource.id],
              title: currentSource.baseName,
              pageCount: currentSource.pageCount,
              format: ExportFormat.jpg,
            );
      }
      ref.read(exportOptionsProvider.notifier).setMergePagesIntoLongImage(true);
      await ExportSheet.show(context, initialFormat: ExportFormat.jpg);
      return;
    case 'share_secure_link':
      await GoogleDriveLinkSheet.show(context);
      return;
  }
}
