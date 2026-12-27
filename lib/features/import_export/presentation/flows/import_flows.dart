import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../guide/application/guide_provider.dart';
import '../../../guide/domain/guide_rules.dart';
import '../../../../app/routes.dart';
import '../../../../core/models/scan_document.dart';
import '../../../../core/platform/device_files.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../home/domain/library_types.dart';
import '../../../pdf_tools/presentation/screens/tool_result_screen.dart';
import '../../../system_states/application/device_files_provider.dart';
import '../../../export/application/export_options_provider.dart';
import '../../../export/domain/export_estimator.dart';
import '../../../export/domain/export_format.dart';
import '../../../export/presentation/sheets/export_sheet.dart';
import '../../../home/application/library_store.dart';
import '../../../pdf_tools/domain/images_to_pdf_spec.dart';
import '../../../pdf_tools/domain/pdf_source.dart';
import '../../../pdf_tools/domain/tool_job.dart';
import '../../../pdf_tools/presentation/dialogs/simulated_job_dialog.dart';
import '../../../pdf_tools/presentation/sheets/image_picker_sheet.dart';
import '../../../pdf_tools/presentation/sheets/pdf_source_picker_sheet.dart';
import '../../application/import_providers.dart';
import '../../domain/import_rules.dart';
import '../dialogs/import_summary_dialog.dart';
import '../sheets/import_picker_sheet.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../camera/application/camera_settings_provider.dart';
import '../../../scan_review/application/scan_draft_provider.dart';
import '../../../scan_review/application/scan_session_provider.dart';
import '../../../scan_review/domain/page_photo.dart';
import '../../../scan_review/domain/scan_draft.dart';
import '../../../scan_review/domain/scan_page.dart';
import '../../domain/document_importer.dart';

/// Opens the multi-select file import picker, validates, and adds documents.
Future<void> runImportFilesFlow(
  BuildContext context, {
  String? folderId,
}) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  if (container.read(documentImporterProvider) != null) {
    return _importReal(context, container, (DeviceFiles d) => d.pickFiles(), folderId);
  }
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
Future<void> runImportGalleryFlow(
  BuildContext context, {
  String? folderId,
}) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  if (container.read(documentImporterProvider) != null) {
    return _importReal(
      context,
      container,
      (DeviceFiles d) => d.pickImages(max: kMaxImportBatchFiles),
      folderId,
    );
  }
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
Future<void> runPdfAsImageFlow(
  BuildContext context, {
  String? folderId,
}) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  if (container.read(documentImporterProvider) != null) {
    // Imported pages are pictures already.
    return _importReal(context, container, (DeviceFiles d) => d.pickFiles(), folderId);
  }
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

/// Lets the user choose with [pick], shows what will happen, and imports.
Future<void> _importReal(
  BuildContext context,
  ProviderContainer container,
  Future<List<PickedFile>> Function(DeviceFiles device) pick,
  String? folderId,
) async {
  final DeviceFiles? device = container.read(deviceFilesProvider);
  if (device == null) return;
  final List<PickedFile> files;
  try {
    files = await pick(device);
  } on DeviceFilesException catch (e) {
    if (context.mounted) {
      showAppSnackbar(
        context: context,
        message: deviceFilesMessage(e.problem),
      );
    }
    return;
  }
  if (files.isEmpty || !context.mounted) return;
  final ImportBatchPlan plan = validateImportBatch(<ImportCandidate>[
    for (final PickedFile f in files)
      ImportCandidate(
        id: f.uri,
        name: f.name.trim().isEmpty ? 'Import' : f.name,
        // A size that is not told is checked while reading.
        sizeMb: f.bytes == null ? 0.001 : f.bytes! / 1048576,
        mime: f.mime,
      ),
  ]);
  final bool? proceed = await ImportSummaryDialog.show(context, plan);
  if (proceed != true || !context.mounted) return;

  final CancellationToken cancel = CancellationToken();
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  final Future<ImportReport> work = container
      .read(importRunnerProvider.notifier)
      .run(plan.accepted, cancel: cancel, folderId: folderId);
  final DialogRoute<void> dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: _ImportProgressDialog(cancel: cancel),
    ),
  );
  navigator.push(dialog).ignore();
  final ImportReport report;
  try {
    report = await work;
  } finally {
    if (dialog.isActive) navigator.removeRoute(dialog);
  }
  if (report.saved.isNotEmpty) {
    container.read(guideProvider.notifier).markDone(HomeCard.importFiles);
  }
  if (!context.mounted) return;
  if (report.isCancelled) {
    final int done = report.saved.length;
    showAppSnackbar(
      context: context,
      message: done == 0
          ? 'Import cancelled'
          : 'Import cancelled. $done already imported',
    );
  }
  if (report.failed.isNotEmpty) {
    await ImportSummaryDialog.showFailed(context, report.failed);
  }
  if (report.isCancelled || report.saved.isEmpty || !context.mounted) return;

  final List<ScanDocument> docs = report.saved;
  final int pages = docs.fold(0, (int s, ScanDocument d) => s + d.pageCount);
  final int bytes = docs.fold(
    0,
    (int s, ScanDocument d) => s + (d.sizeBytesExact ?? 0),
  );
  final ScanDocument first = docs.first;
  final String? folder = first.folderId;
  final String place = folder == null
      ? ''
      : container.read(libraryStoreProvider).folderPathLabel(folder);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => Consumer(
        builder: (BuildContext context, WidgetRef ref, _) => ToolResultScreen(
          screenTitle: 'Import and Export',
          result: ToolResult(
            title:
                '${docs.length} ${docs.length == 1 ? 'document' : 'documents'} '
                'imported',
            fileNames: <String>[for (final ScanDocument d in docs) d.title],
            sizeLabel: formatEstimatedSize(bytes / 1048576),
            pageCount: pages,
            locationLabel:
                'Doc Scanner / ${place.isEmpty ? 'Library' : place}',
          ),
          onOpen: () => context.push('${AppRoutes.pageManager}?id=${first.id}'),
          onShare: () => ExportSheet.openForDocument(
            context,
            ref,
            ids: <String>[for (final ScanDocument d in docs) d.id],
            title: first.title,
            pageCount: pages,
          ),
        ),
      ),
    ),
  );
}

class _ImportProgressDialog extends ConsumerStatefulWidget {
  const _ImportProgressDialog({required this.cancel});

  final CancellationToken cancel;

  @override
  ConsumerState<_ImportProgressDialog> createState() =>
      _ImportProgressDialogState();
}

class _ImportProgressDialogState extends ConsumerState<_ImportProgressDialog> {
  @override
  Widget build(BuildContext context) {
    final ImportProgress? now = ref.watch(importRunnerProvider);
    final int files = now?.files ?? 1, file = now?.file ?? files - 1;
    return JobProgressDialog(
      title: files == 1 ? 'Importing 1 file...' : 'Importing $files files...',
      progress: (file + (now?.part ?? 1)) / files,
      subtitle: widget.cancel.isCancelled
          ? 'Stopping...'
          : 'File ${file + 1} of $files',
      onCancel: () => setState(widget.cancel.cancel),
    );
  }
}

/// Adds chosen pictures to the scan that is open, or gives the page that is
/// being retaken its new picture. Returns whether any page was added.
Future<bool> addPicturesToScan(BuildContext context, WidgetRef ref) async {
  final DeviceFiles? device = ref.read(deviceFilesProvider);
  final DocumentImporter? importer = ref.read(documentImporterProvider);
  final ScanDraftStore? drafts = ref.read(scanDraftStoreProvider);
  if (device == null || importer == null || drafts == null) return false;
  final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
  final bool isRetake = ref.read(scanSessionProvider).retakeId != null;
  final ImportSettings settings = importSettingsOf(
    ref.read(cameraSettingsProvider),
  );
  final List<PickedFile> files;
  try {
    files = await device.pickImages(max: isRetake ? 1 : kMaxImportBatchFiles);
  } on DeviceFilesException catch (e) {
    if (context.mounted) {
      showAppSnackbar(context: context, message: deviceFilesMessage(e.problem));
    }
    return false;
  }
  if (files.isEmpty || !context.mounted) return false;
  final List<PickedFile> use = files
      .take(isRetake ? 1 : kMaxImportBatchFiles)
      .toList();

  final CancellationToken cancel = CancellationToken();
  final ValueNotifier<int> at = ValueNotifier<int>(0);
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  final DialogRoute<void> dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ValueListenableBuilder<int>(
      valueListenable: at,
      builder: (_, int done, _) => JobProgressDialog(
        title: use.length == 1
            ? 'Adding 1 picture...'
            : 'Adding ${use.length} pictures...',
        progress: done / use.length,
        subtitle: 'Picture ${(done + 1).clamp(1, use.length)} of ${use.length}',
        onCancel: cancel.cancel,
      ),
    ),
  );
  navigator.push(dialog).ignore();
  final List<RejectedImport> failed = <RejectedImport>[];
  int added = 0;
  try {
    await session.restoreDraft();
    for (final PickedFile file in use) {
      if (cancel.isCancelled) break;
      final String id = IdGenerator().nextId();
      try {
        final ScanPage page = await importer.photo(
          file,
          id,
          await drafts.newPhotoPath(id),
          settings,
        );
        final PagePhoto photo = page.photo!;
        session.addPhoto(
          id: id,
          path: await drafts.keep(id, extension: photo.path.split('.').last),
          focal: photo.focal,
          filter: page.filter,
          corners: photo.corners,
        );
        added++;
      } on ImportNotPossible catch (e) {
        failed.add(RejectedImport(name: file.name, reason: e.reason));
      } on AppException catch (e) {
        failed.add(
          RejectedImport(name: file.name, reason: userMessage(e.failure).title),
        );
        if (e.failure is StorageFullFailure) break;
      } finally {
        await drafts.dropUnfinished(id);
      }
      at.value++;
    }
  } finally {
    if (dialog.isActive) navigator.removeRoute(dialog);
  }
  if (failed.isNotEmpty && context.mounted) {
    await ImportSummaryDialog.showFailed(context, failed);
  }
  return added > 0;
}

/// Puts chosen pictures behind the pages of a saved document, after the user
/// has seen them in the review.
Future<void> addPicturesToDocument(
  BuildContext context,
  WidgetRef ref,
  String documentId,
) async {
  if (ref.read(documentImporterProvider) == null) {
    showAppSnackbar(
      context: context,
      message: 'Select image or document to import',
    );
    return;
  }
  final GoRouter router = GoRouter.of(context);
  final ScanSessionNotifier session = ref.read(scanSessionProvider.notifier);
  await session.restoreDraft();
  if (!context.mounted) return;
  if (ref.read(scanSessionProvider).pages.isNotEmpty) {
    // Its pages belong to another document.
    showAppSnackbar(
      context: context,
      message: 'Save or discard the scan you started first',
    );
    router.go(AppRoutes.reviewScan);
    return;
  }
  session.startIn(null, addTo: documentId);
  if (await addPicturesToScan(context, ref)) {
    router.go(AppRoutes.reviewScan);
  } else {
    session.startIn(null);
  }
}
