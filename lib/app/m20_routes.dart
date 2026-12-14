import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/widgets/dialogs/confirm_dialog.dart';
import '../core/widgets/dialogs/low_storage_dialog.dart';
import '../core/widgets/dialogs/radio_dialog.dart';
import '../dev/debug_state_params.dart';
import '../features/home/application/home_providers.dart';
import '../features/home/application/library_store.dart';
import '../features/import_export/domain/import_rules.dart';
import '../features/import_export/presentation/dialogs/import_summary_dialog.dart';
import '../features/import_export/presentation/screens/document_import_export_screen.dart';
import '../features/import_export/presentation/sheets/import_picker_sheet.dart';
import '../features/local_backup/application/local_backup_providers.dart';
import '../features/local_backup/data/mock_local_backups.dart';
import '../features/local_backup/domain/local_backup_rules.dart';
import '../features/local_backup/presentation/screens/local_backup_screen.dart';
import '../features/pdf_tools/application/tool_source_providers.dart';
import '../features/pdf_tools/domain/images_to_pdf_spec.dart';
import '../features/pdf_tools/domain/pdf_source.dart';
import '../features/pdf_tools/domain/pdf_tools_repository.dart';
import '../features/pdf_tools/domain/tool_job.dart';
import '../features/pdf_tools/presentation/screens/tool_result_screen.dart';
import '../features/pdf_tools/presentation/sheets/image_picker_sheet.dart';
import '../features/system_states/application/system_state_providers.dart';
import '../features/system_states/domain/storage_check.dart';
import 'routes.dart';

/// Routes added for Milestone M20 (Local Backup & Document Import/Export).
List<RouteBase> buildM20Routes({bool debugStatesEnabled = true}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.localBackup,
      builder: (BuildContext context, GoRouterState state) =>
          _buildLocalBackupRoute(state, debugStatesEnabled: debugStatesEnabled),
    ),
    GoRoute(
      path: AppRoutes.importExport,
      builder: (BuildContext context, GoRouterState state) =>
          _buildImportExportRoute(state, debugStatesEnabled: debugStatesEnabled),
    ),
  ];
}

Widget _buildLocalBackupRoute(
  GoRouterState state, {
  required bool debugStatesEnabled,
}) {
  final String? st = readDebugStateParam(
    state.uri,
    'state',
    allowDebugStates: debugStatesEnabled,
  );
  if (st == 'empty') {
    return ProviderScope(
      key: ValueKey<String>(state.uri.toString()),
      overrides: [
        localBackupRepositoryProvider.overrideWithValue(
          const EmptyLocalBackupRepository(),
        ),
        localBackupsProvider.overrideWith(LocalBackupsNotifier.new),
      ],
      child: const LocalBackupScreen(),
    );
  }
  if (st == 'autoDaily') {
    return ProviderScope(
      key: ValueKey<String>(state.uri.toString()),
      overrides: [
        localBackupSettingsProvider.overrideWith(
          () => _SeededLocalBackupSettingsNotifier(
            const LocalBackupSettings(autoFrequency: LocalAutoBackupFrequency.daily),
          ),
        ),
      ],
      child: const LocalBackupScreen(),
    );
  }
  if (st == 'frequencyDialog' || st == 'keepDialog' || st == 'restoreConfirm' ||
      st == 'lowStorage' || st == 'deleteConfirm') {
    final List<LocalBackup> initial = const MockLocalBackupRepository().loadInitial();
    final LocalBackup sample = initial.first;
    return ProviderScope(
      key: ValueKey<String>(state.uri.toString()),
      overrides: [
        if (st == 'lowStorage')
          storageFreeMbProvider.overrideWith(() => _FixedFreeMbNotifier(20.0)),
      ],
      child: _PostFrameActionHost(
        child: const LocalBackupScreen(),
        onReady: (BuildContext ctx) {
          if (st == 'frequencyDialog') {
            return RadioDialog.show<LocalAutoBackupFrequency>(
              context: ctx,
              title: 'Auto backup',
              initialValue: LocalAutoBackupFrequency.off,
              options: LocalAutoBackupFrequency.values,
              optionLabels: <LocalAutoBackupFrequency, String>{
                for (final LocalAutoBackupFrequency f in LocalAutoBackupFrequency.values)
                  f: f.label,
              },
            );
          }
          if (st == 'keepDialog') {
            return RadioDialog.show<int>(
              context: ctx,
              title: 'Keep last',
              initialValue: 5,
              options: kLocalBackupKeepOptions,
              optionLabels: <int, String>{
                for (final int n in kLocalBackupKeepOptions) n: '$n backups',
              },
            );
          }
          if (st == 'restoreConfirm') {
            return ConfirmDialog.show(
              context: ctx,
              title: 'Restore this backup?',
              message:
                  'Missing documents are added. Your current documents are not deleted.',
              cancelLabel: 'Cancel',
              confirmLabel: 'Restore',
            );
          }
          if (st == 'lowStorage') {
            return LowStorageDialog.show(
              ctx,
              shortfall: shortfallMb(sample.sizeMb, 20.0),
            );
          }
          return ConfirmDialog.show(
            context: ctx,
            title: 'Delete backup?',
            message: '${sample.fileName} will be deleted from this device.',
            cancelLabel: 'Cancel',
            confirmLabel: 'Delete',
            isDestructive: true,
          );
        },
      ),
    );
  }
  if (st == 'result') {
    return ToolResultScreen(
      screenTitle: 'Local Backup',
      result: ToolResult(
        title: 'Backup created',
        fileNames: const <String>['DocScanner_2026-11-04_10-42.dsbak'],
        sizeLabel: '18.4 MB',
        pageCount: 12,
        locationLabel: 'Doc Scanner / Backups',
      ),
    );
  }
  return const LocalBackupScreen();
}

Widget _buildImportExportRoute(
  GoRouterState state, {
  required bool debugStatesEnabled,
}) {
  final String? st = readDebugStateParam(
    state.uri,
    'state',
    allowDebugStates: debugStatesEnabled,
  );
  if (st == 'emptyDocs') {
    return ProviderScope(
      key: ValueKey<String>(state.uri.toString()),
      overrides: [
        homeRepositoryProvider.overrideWith(EmptyHomeRepositoryNotifier.new),
        libraryStoreProvider.overrideWith(LibraryStoreNotifier.new),
      ],
      child: const DocumentImportExportScreen(),
    );
  }
  if (st == 'filePicker') {
    return _PostFrameActionHost(
      child: const DocumentImportExportScreen(),
      onReady: (BuildContext ctx) => ImportPickerSheet.pick(ctx),
    );
  }
  if (st == 'summaryDialog') {
    final ImportBatchPlan samplePlan = validateImportBatch(
      const <ImportCandidate>[
        ImportCandidate(id: 'c1', name: 'Contract_2026.pdf', sizeMb: 4.2),
        ImportCandidate(id: 'c2', name: 'Receipt_Oct.jpg', sizeMb: 1.8),
        ImportCandidate(id: 'c3', name: 'Notes.docx', sizeMb: 0.9),
        ImportCandidate(id: 'c4', name: 'Huge_Video_Scan.pdf', sizeMb: 245.0),
        ImportCandidate(id: 'c5', name: 'Blank.pdf', sizeMb: 0.0),
      ],
    );
    return _PostFrameActionHost(
      child: const DocumentImportExportScreen(),
      onReady: (BuildContext ctx) => ImportSummaryDialog.show(ctx, samplePlan),
    );
  }
  if (st == 'galleryEmpty') {
    return ProviderScope(
      key: ValueKey<String>(state.uri.toString()),
      overrides: [
        pdfToolsRepositoryProvider.overrideWithValue(
          const _EmptyPdfToolsRepository(),
        ),
      ],
      child: _PostFrameActionHost(
        child: const DocumentImportExportScreen(),
        onReady: (BuildContext ctx) => ImagePickerSheet.pick(ctx),
      ),
    );
  }
  return const DocumentImportExportScreen();
}

class _PostFrameActionHost extends StatefulWidget {
  const _PostFrameActionHost({required this.child, required this.onReady});

  final Widget child;
  final Future<void> Function(BuildContext context) onReady;

  @override
  State<_PostFrameActionHost> createState() => _PostFrameActionHostState();
}

class _PostFrameActionHostState extends State<_PostFrameActionHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _SeededLocalBackupSettingsNotifier extends LocalBackupSettingsNotifier {
  _SeededLocalBackupSettingsNotifier(this._initial);
  final LocalBackupSettings _initial;

  @override
  LocalBackupSettings build() => _initial;
}

class _FixedFreeMbNotifier extends StorageFreeMbNotifier {
  _FixedFreeMbNotifier(this._value);
  final double _value;

  @override
  double build() => _value;
}

class _EmptyPdfToolsRepository implements PdfToolsRepository {
  const _EmptyPdfToolsRepository();

  @override
  List<PdfSource> getSources() => const <PdfSource>[];

  @override
  List<ImageItem> getMockImages() => const <ImageItem>[];
}
