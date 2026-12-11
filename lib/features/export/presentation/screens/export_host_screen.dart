import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/export_controller.dart';
import '../../application/export_options_provider.dart';
import '../../domain/export_format.dart';
import '../../domain/export_job.dart';
import '../dialogs/export_progress_dialog.dart';
import '../dialogs/set_password_dialog.dart';
import '../sheets/export_sheet.dart';

/// Gallery host route displaying [ExportSheet] or export modal dialogs cleanly
/// via query parameters (`format`, `state`) without altering other screens.
class ExportHostScreen extends ConsumerStatefulWidget {
  const ExportHostScreen({super.key, this.initialFormat, this.initialState});

  final ExportFormat? initialFormat;
  final String? initialState;

  @override
  ConsumerState<ExportHostScreen> createState() => _ExportHostScreenState();
}

class _ExportHostScreenState extends ConsumerState<ExportHostScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
  }

  @override
  void didUpdateWidget(covariant ExportHostScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFormat != widget.initialFormat ||
        oldWidget.initialState != widget.initialState) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _dismissHostedModals();
        _applyInitialState();
      });
    }
  }

  void _dismissHostedModals() {
    final ModalRoute<dynamic>? hostRoute = ModalRoute.of(context);
    if (hostRoute != null && !hostRoute.isCurrent) {
      Navigator.of(context).popUntil((Route<dynamic> r) => r == hostRoute);
    }
  }

  void _applyInitialState() {
    if (!mounted) return;
    ref
        .read(exportOptionsProvider.notifier)
        .configure(
          title: 'Rent Agreement 2026',
          pageCount: 12,
          format: widget.initialFormat,
        );

    switch (widget.initialState) {
      case 'passwordEmpty':
        SetPasswordDialog.show(context);
        break;
      case 'passwordMismatch':
        SetPasswordDialog.show(context, initialMismatchError: true);
        break;
      case 'progress':
        ref
            .read(exportControllerProvider.notifier)
            .freezeState(
              const ExportRunning(
                progress: 0.58,
                currentPage: 7,
                totalPages: 12,
                format: ExportFormat.pdf,
              ),
            );
        ExportProgressDialog.show(context, navigateOnSuccess: false);
        break;
      case 'failed':
        ref
            .read(exportControllerProvider.notifier)
            .freezeState(const ExportFailed('Not enough storage space'));
        ExportProgressDialog.show(context, navigateOnSuccess: false);
        break;
      default:
        ExportSheet.show(
          context,
          initialFormat: widget.initialFormat,
          initialState: widget.initialState,
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const BackTitleBar(title: 'Export Preview'),
      body: Center(
        child: Text('Export preview host', style: AppTypography.bodyMd),
      ),
    );
  }
}
