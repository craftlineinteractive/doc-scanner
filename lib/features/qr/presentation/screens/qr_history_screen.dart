import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/doc_colors.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/text_action_button.dart';
import '../../../../core/widgets/chips/status_chip.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../application/qr_history_provider.dart';
import '../../domain/qr_history_entry.dart';
import '../../domain/qr_payload.dart';
import '../sheets/qr_result_sheet.dart';
import '../../../settings/application/date_formatter_provider.dart';
import '../../../home/application/home_providers.dart';

/// Displays scanned and generated QR history with swipe-to-delete and Undo.
class QrHistoryScreen extends ConsumerStatefulWidget {
  const QrHistoryScreen({super.key, this.initialState});

  final String? initialState;

  @override
  ConsumerState<QrHistoryScreen> createState() => _QrHistoryScreenState();
}

class _QrHistoryScreenState extends ConsumerState<QrHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
  }

  @override
  void didUpdateWidget(covariant QrHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialState != widget.initialState) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (oldWidget.initialState == 'clearDialog' &&
            Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).clearSnackBars();
        _applyInitialState();
      });
    }
  }

  void _applyInitialState() {
    if (!mounted) return;
    if (widget.initialState == 'clearDialog') {
      _confirmClearAll();
    } else if (widget.initialState == 'toastUndo') {
      final List<QrHistoryEntry> entries = ref.read(qrHistoryProvider).entries;
      if (entries.isNotEmpty) {
        _deleteEntry(entries.first.id);
      }
    }
  }

  Future<void> _confirmClearAll() async {
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Clear scan history?',
      message: 'All saved QR scans will be removed.',
      confirmLabel: 'Clear',
      isDestructive: true,
    );
    if (confirmed == true && mounted) {
      final QrHistoryNotifier notifier = ref.read(qrHistoryProvider.notifier);
      notifier.clearAll();
      showAppSnackbar(
        context: context,
        message: 'Scan history cleared',
        onUndo: notifier.undo,
      );
    }
  }

  void _deleteEntry(String id) {
    final QrHistoryNotifier notifier = ref.read(qrHistoryProvider.notifier);
    notifier.delete(id);
    showAppSnackbar(
      context: context,
      message: 'Deleted',
      onUndo: notifier.undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final QrHistoryState state = ref.watch(qrHistoryProvider);
    final DocColors docColors = context.docColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BackTitleBar(
        large: true,
        title: 'Scan History',
        actions: <Widget>[
          if (!state.isEmpty)
            TextActionButton(label: 'Clear all', onPressed: _confirmClearAll),
        ],
      ),
      body: SafeArea(
        top: false,
        child: state.isEmpty
            ? EmptyState(
                illustration: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: docColors.surfaceSubdued,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.qr_code_scanner_rounded,
                    size: 52,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: 'No scans yet',
                description: 'Scanned and generated QR codes appear here.',
                showScanHints: false,
                footerText: null,
                action: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: PrimaryButton(
                    label: 'Scan a QR code',
                    onPressed: () =>
                        context.push('${AppRoutes.camera}?mode=qrScanner'),
                  ),
                ),
              )
            : ListView.separated(
                padding: AppSpacing.screenListPadding,
                itemCount: state.entries.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (BuildContext context, int index) {
                  final QrHistoryEntry entry = state.entries[index];
                  return Dismissible(
                    key: ValueKey<String>(entry.id),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => _deleteEntry(entry.id),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: docColors.destructiveTint,
                        borderRadius: AppRadii.roundedCard,
                      ),
                      child: Icon(
                        Symbols.delete_rounded,
                        color: docColors.destructiveText,
                      ),
                    ),
                    child: _HistoryCard(
                      entry: entry,
                      onTap: () =>
                          QrResultSheet.show(context, payload: entry.payload),
                      onDelete: () => _deleteEntry(entry.id),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _HistoryCard extends ConsumerWidget {
  const _HistoryCard({
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });

  final QrHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  IconData _iconFor(QrPayload payload) {
    return switch (payload) {
      UrlPayload() => Symbols.language_rounded,
      WifiPayload() => Symbols.wifi_rounded,
      ContactPayload() => Symbols.person_rounded,
      TextPayload() => Symbols.notes_rounded,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String scanned = ref
        .watch(appDateFormatterProvider)
        .event(
          entry.scannedAt,
          now: ref.watch(libraryClockProvider)(),
          fallback: entry.scannedLabel,
        );
    final QrPayload payload = entry.payload;
    final DocColors docColors = context.docColors;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppRadii.roundedCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: docColors.surfaceSubdued,
                  borderRadius: AppRadii.roundedInput,
                ),
                alignment: Alignment.center,
                child: Icon(_iconFor(payload), size: 22, color: primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      payload.displayTitle.isEmpty
                          ? payload.typeLabel
                          : payload.displayTitle,
                      style: AppTypography.labelMd.copyWith(
                        color: onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          '${payload.typeLabel} • $scanned',
                          style: AppTypography.bodySm.copyWith(color: muted),
                        ),
                        if (entry.isGenerated)
                          const StatusChip(
                            label: 'Generated',
                            variant: StatusChipVariant.neutral,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'More options',
                icon: Icon(Symbols.more_vert_rounded, color: muted, size: 20),
                onSelected: (String value) {
                  if (value == 'open') {
                    onTap();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'open',
                    child: Text('Open'),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(color: docColors.destructiveText),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
