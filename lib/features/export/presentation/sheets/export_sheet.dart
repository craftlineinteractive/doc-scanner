import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes.dart';
import '../../../../core/stubs/stub_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/name_validator.dart';
import '../../../../core/widgets/dialogs/low_storage_dialog.dart';
import '../../../../core/widgets/sheets/app_bottom_sheet.dart';
import '../../../system_states/application/system_state_providers.dart';
import '../../../system_states/domain/storage_check.dart';
import '../../application/export_controller.dart';
import '../../application/export_options_provider.dart';
import '../../domain/export_estimator.dart';
import '../../domain/export_format.dart';
import '../../domain/export_options.dart';
import '../../domain/file_name_validator.dart';
import '../dialogs/export_progress_dialog.dart';
import '../dialogs/set_password_dialog.dart';
import '../widgets/export_choice_chips.dart';
import '../widgets/export_format_options.dart';
import '../widgets/export_sheet_footer.dart';
import '../../../../core/theme/doc_colors.dart';

/// Scrollable modal sheet configuring export format, quality, name, and destination.
class ExportSheet extends ConsumerStatefulWidget {
  const ExportSheet({
    super.key,
    this.initialFormat,
    this.initialState,
    this.onRequestPassword,
    this.onStartExport,
  });

  final ExportFormat? initialFormat;
  final String? initialState;
  final Future<String?> Function(BuildContext context)? onRequestPassword;
  final void Function(BuildContext hostContext, ExportDestination dest)?
  onStartExport;

  static Future<void> show(
    BuildContext context, {
    ExportFormat? initialFormat,
    String? initialState,
    Future<String?> Function(BuildContext context)? onRequestPassword,
    void Function(BuildContext hostContext, ExportDestination dest)?
    onStartExport,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      title: 'Export',
      child: ExportSheet(
        initialFormat: initialFormat,
        initialState: initialState,
        onRequestPassword: onRequestPassword,
        onStartExport: onStartExport,
      ),
    );
  }

  /// Configures export context and opens [ExportSheet] for a specific entry point.
  static Future<void> openForDocument(
    BuildContext context,
    WidgetRef ref, {
    List<String> ids = const <String>[],
    String title = 'Rent Agreement 2026',
    int pageCount = 12,
    ExportFormat? format,
    ExportQuality? quality,
  }) {
    ref
        .read(exportOptionsProvider.notifier)
        .configure(
          ids: ids,
          title: title,
          pageCount: pageCount,
          format: format,
          quality: quality,
        );
    return show(context, initialFormat: format);
  }

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  late final TextEditingController _nameController;
  bool _hasEditedName = false;

  @override
  void initState() {
    super.initState();
    final ExportDraftState draft = ref.read(exportOptionsProvider);
    String seedName = draft.options.fileName;
    if (widget.initialState == 'invalidName') {
      seedName = 'report/2026*final';
      _hasEditedName = true;
    }
    _nameController = TextEditingController(text: seedName);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(exportOptionsProvider.notifier);
      if (widget.initialFormat != null) {
        notifier.setFormat(widget.initialFormat!);
      }
      if (widget.initialState == 'passwordRequired') {
        notifier.setPasswordEnabled(true);
      } else if (widget.initialState == 'invalidName') {
        notifier.setFileName(seedName);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handlePasswordToggle(bool enabled, bool isPremium) async {
    final notifier = ref.read(exportOptionsProvider.notifier);
    if (!enabled) {
      notifier.setPasswordEnabled(false);
      return;
    }
    if (!isPremium) {
      context.push(AppRoutes.premium);
      return;
    }
    notifier.setPasswordEnabled(true);
    final String? pw = widget.onRequestPassword != null
        ? await widget.onRequestPassword!(context)
        : await SetPasswordDialog.show(context);
    if (!mounted) return;
    if (pw != null && pw.isNotEmpty) {
      notifier.setPassword(pw);
    } else {
      notifier.setPasswordEnabled(false);
    }
  }

  void _triggerExport(
    ExportDestination dest,
    bool isPremium,
    ExportOptions opts,
  ) {
    if (opts.format.isPremium && !isPremium) {
      context.push(AppRoutes.premium);
      return;
    }
    if (dest == ExportDestination.drive &&
        ref.read(documentExporterProvider) != null) {
      showStubNotice(context, StubKind.nativeFeature, 'Upload to Drive');
      return;
    }
    final ExportDraftState draft = ref.read(exportOptionsProvider);
    final double requiredMb = estimateSizeMb(draft.document.pageCount, opts);
    final double? freeMb = ref.read(effectiveFreeMbProvider);
    final NavigatorState nav = Navigator.of(context);
    if (!hasEnoughSpace(requiredMb, freeMb)) {
      nav.pop();
      LowStorageDialog.show(
        nav.context,
        shortfall: shortfallMb(requiredMb, freeMb),
      );
      return;
    }
    nav.pop();
    if (widget.onStartExport != null) {
      widget.onStartExport!(nav.context, dest);
    } else {
      ref
          .read(exportControllerProvider.notifier)
          .startExport(destination: dest);
      ExportProgressDialog.show(nav.context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ExportDraftState draft = ref.watch(exportOptionsProvider);
    final bool isPremium = ref.watch(isPremiumProvider);
    final notifier = ref.read(exportOptionsProvider.notifier);
    final ExportOptions options = draft.options;
    final NameValidationResult nameResult = FileNameValidator.validate(
      _nameController.text,
    );
    final bool showNameError =
        !nameResult.isValid &&
        (_hasEditedName || _nameController.text.isNotEmpty);
    final String estimatedLabel = formatEstimatedSize(
      estimateSizeMb(draft.document.pageCount, options),
    );
    final bool canSubmit = nameResult.isValid && !draft.needsPassword;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.84,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${draft.document.title} • ${draft.document.pagesLabel}',
              style: AppTypography.bodySm.copyWith(color: context.mutedText),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExportChipGroup<ExportFormat>(
                      title: 'Format',
                      options: ExportFormat.values,
                      selected: options.format,
                      labelBuilder: (f) => f.label,
                      crownPredicate: (f) => f.isPremium,
                      onSelected: notifier.setFormat,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ExportFormatOptions(
                      draft: draft,
                      isPremium: isPremium,
                      onPageSizeChanged: notifier.setPageSize,
                      onQualityChanged: notifier.setQuality,
                      onOrientationChanged: notifier.setOrientation,
                      onMarginChanged: notifier.setMargin,
                      onPasswordToggle: (v) =>
                          _handlePasswordToggle(v, isPremium),
                      onSearchableToggle: notifier.setSearchablePdf,
                      onResolutionChanged: notifier.setImageResolution,
                      onImageQualityChanged: notifier.setImageQuality,
                      onMergeLongImageToggle:
                          notifier.setMergePagesIntoLongImage,
                      onSeparatorsToggle: notifier.setIncludePageSeparators,
                      onUpgradeTap: () => context.push(AppRoutes.premium),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ExportFileNameSection(
                      controller: _nameController,
                      format: options.format,
                      validation: nameResult,
                      showError: showNameError,
                      estimatedLabel: estimatedLabel,
                      onChanged: (String value) {
                        setState(() => _hasEditedName = true);
                        notifier.setFileName(value);
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ExportActionButtons(
              canSubmit: canSubmit,
              onSaveDevice: () =>
                  _triggerExport(ExportDestination.device, isPremium, options),
              onShare: () =>
                  _triggerExport(ExportDestination.share, isPremium, options),
              onUploadDrive: () =>
                  _triggerExport(ExportDestination.drive, isPremium, options),
            ),
          ],
        ),
      ),
    );
  }
}
