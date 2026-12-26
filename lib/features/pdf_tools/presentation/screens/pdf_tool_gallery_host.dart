import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/dialogs/job_progress_dialog.dart';
import '../../../export/presentation/dialogs/set_password_dialog.dart';
import '../../application/tool_source_providers.dart';
import '../../domain/pdf_source.dart';
import '../../domain/tool_job.dart';
import '../dialogs/insert_images_dialog.dart';
import '../dialogs/unlock_dialog.dart';
import '../screens/pdf_tools_hub_screen.dart';
import '../screens/tool_result_screen.dart';
import '../sheets/google_drive_link_sheet.dart';
import '../sheets/image_picker_sheet.dart';
import '../sheets/pdf_source_picker_sheet.dart';
import '../sheets/zip_export_sheet.dart';

/// Gallery host presenting M16 modal/dialog/result states without starting timers.
class PdfToolGalleryHost extends ConsumerStatefulWidget {
  const PdfToolGalleryHost({super.key, required this.galleryState});

  final String galleryState;

  @override
  ConsumerState<PdfToolGalleryHost> createState() => _PdfToolGalleryHostState();
}

class _PdfToolGalleryHostState extends ConsumerState<PdfToolGalleryHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _present(widget.galleryState);
    });
  }

  void _present(String state) {
    final List<PdfSource> sources = ref
        .read(pdfToolsRepositoryProvider)
        .getSources();
    final PdfSource annual = sources.isNotEmpty
        ? sources.first
        : const PdfSource(
            id: 'pdf_sample',
            name: 'Document.pdf',
            pageCount: 6,
            sizeMb: 2.1,
          );
    final PdfSource bank = sources.firstWhere(
      (PdfSource s) => s.isEncrypted,
      orElse: () => const PdfSource(
        id: 'pdf_locked',
        name: 'Protected.pdf',
        pageCount: 8,
        sizeMb: 1.6,
        isEncrypted: true,
      ),
    );

    switch (state) {
      case 'addPass':
        SetPasswordDialog.show(context);
        return;
      case 'unlockEmpty':
        UnlockDialog.show(context, source: bank);
        return;
      case 'unlockError':
        UnlockDialog.show(context, source: bank, initialWrongError: true);
        return;
      case 'notProtected':
        showDialog<void>(
          context: context,
          builder: (BuildContext ctx) => AppDialog(
            title: 'Not password protected',
            content: const Text("This PDF isn't password protected."),
            actions: <Widget>[
              TextActionButton(
                label: 'OK',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
        return;
      case 'imagePicker4':
        ImagePickerSheet.pick(
          context,
          initialSelectedIds: const <String>[
            'img_001',
            'img_002',
            'img_003',
            'img_004',
          ],
        );
        return;
      case 'zipSheet':
        ZipExportSheet.show(context, source: annual);
        return;
      case 'insertError':
        InsertImagesDialog.show(
          context,
          pageCount: 6,
          initialAfterPageError: true,
        );
        return;
      case 'pickerSingle':
        PdfSourcePickerSheet.pickSingle(context);
        return;
      case 'pickerMulti':
        PdfSourcePickerSheet.pickMultiple(
          context,
          alreadySelectedIds: <String>{annual.id},
        );
        return;
      case 'driveLink':
        GoogleDriveLinkSheet.show(context);
        return;
      case 'jobFailed':
        showDialog<void>(
          context: context,
          builder: (BuildContext ctx) => JobFailedDialog(
            title: 'Operation failed',
            reason: 'Not enough storage space',
            onClose: () => Navigator.of(ctx).pop(),
            onRetry: () => Navigator.of(ctx).pop(),
          ),
        );
        return;
      case 'jobProgress62':
        showDialog<void>(
          context: context,
          builder: (BuildContext ctx) => JobProgressDialog(
            title: 'Merging PDFs...',
            progress: 0.62,
            subtitle: '62% complete',
            onCancel: () => Navigator.of(ctx).pop(),
          ),
        );
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<PdfSource> sources = ref
        .read(pdfToolsRepositoryProvider)
        .getSources();
    final String baseName = sources.length > 1
        ? sources[1].baseName
        : (sources.isNotEmpty ? sources.first.baseName : 'Document');
    if (widget.galleryState == 'resultSplit') {
      return ToolResultScreen(
        result: ToolResult(
          title: '3 files created',
          fileNames: <String>[
            '${baseName}_pages_1-3.pdf',
            '${baseName}_pages_4-8.pdf',
            '${baseName}_pages_9-12.pdf',
          ],
          sizeLabel: '3.4 MB',
          pageCount: 12,
        ),
      );
    }
    if (widget.galleryState == 'resultCompress') {
      return ToolResultScreen(
        result: ToolResult(
          title: 'PDF compressed',
          fileNames: <String>['${baseName}_compressed.pdf'],
          sizeLabel: '1.9 MB',
          pageCount: 12,
          extraLine: 'Saved 44% (3.4 MB to 1.9 MB)',
        ),
      );
    }
    return const PdfToolsHubScreen();
  }
}
