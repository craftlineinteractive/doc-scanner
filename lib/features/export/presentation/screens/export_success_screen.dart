import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/platform/device_files.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/tool_result_view.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/export_controller.dart';
import '../../application/export_options_provider.dart';
import '../../../system_states/application/device_files_provider.dart';
import '../../domain/document_exporter.dart';
import '../../domain/export_job.dart';
import '../../domain/export_options.dart';
import '../widgets/export_success_drive_card.dart';

/// Full-screen confirmation after a completed export with open, share, and Drive card.
class ExportSuccessScreen extends ConsumerWidget {
  const ExportSuccessScreen({super.key, this.initialDestination});

  final ExportDestination? initialDestination;

  Future<void> _use(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(DeviceFiles device, ExportedFiles files) what,
    ExportedFiles files,
  ) async {
    try {
      await what(ref.read(deviceFilesProvider)!, files);
    } on DeviceFilesException catch (e) {
      if (context.mounted) {
        showAppSnackbar(
          context: context,
          message: deviceFilesMessage(e.problem),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ExportJobState job = ref.watch(exportControllerProvider);
    final ExportResult previewFallback = ref.watch(exportPreviewResultProvider);
    final ExportResult result = job is ExportSuccess
        ? job.result
        : ExportResult(
            fileName: previewFallback.fileName,
            sizeLabel: previewFallback.sizeLabel,
            pageCount: previewFallback.pageCount,
            format: previewFallback.format,
            destination: initialDestination ?? previewFallback.destination,
          );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        title: 'Export',
        onBack: () => context.go(AppRoutes.home),
      ),
      body: ToolResultView(
        heading: 'Exported successfully',
        fileNames: <String>[result.fileName],
        sizeLabel: result.sizeLabel,
        pageCount: result.pageCount,
        locationLabel: result.locationLabel,
        onBackToHome: () {
          ref.read(exportControllerProvider.notifier).reset();
          context.go(AppRoutes.home);
        },
        onOpen: result.files == null
            ? null
            : () => _use(
                context,
                ref,
                (DeviceFiles d, ExportedFiles f) =>
                    d.open(f.paths.first, mime: f.mime),
                result.files!,
              ),
        onShare: result.files == null
            ? null
            : () => _use(
                context,
                ref,
                (DeviceFiles d, ExportedFiles f) =>
                    d.share(f.paths, mime: f.mime),
                result.files!,
              ),
        footer: ExportSuccessDriveCard(
          alreadyQueued: result.destination == ExportDestination.drive,
        ),
      ),
    );
  }
}
