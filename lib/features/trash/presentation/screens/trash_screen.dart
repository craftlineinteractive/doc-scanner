import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/dialogs/app_dialog.dart';
import '../../../../core/widgets/dialogs/confirm_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/navigation/back_title_bar.dart';
import '../../../home/domain/library_types.dart';
import '../../application/trash_providers.dart';
import '../../application/trash_purge_scheduler.dart';
import '../../domain/trash_item.dart';
import '../../domain/trash_repository.dart';
import '../sheets/trash_item_options_sheet.dart';
import '../widgets/trash_card.dart';
import '../widgets/trash_empty_state.dart';
import '../widgets/trash_info_banner.dart';
import '../widgets/trash_selection_bottom_bar.dart';

/// Screen presenting deleted documents and folders with batch restore and cleanup.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key, this.initialState = 'list'});

  final String initialState;

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  final GlobalKey _menuKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitialState());
  }

  void _applyInitialState() {
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    if (notifier.isPersistent && widget.initialState == 'list') {
      final TrashPurgeScheduler? scheduler = ref.read(trashPurgeSchedulerProvider);
      if (scheduler != null) {
        unawaited(scheduler.runOnTrashOpened());
      }
    }

    switch (widget.initialState) {
      case 'empty':
        notifier.emptyTrash();
        break;
      case 'selecting':
        notifier.toggleSelect('doc_1');
        notifier.toggleSelect('doc_2');
        break;
      case 'menu':
        _openTopMenu();
        break;
      case 'options':
        final List<TrashItem> items = ref.read(trashProvider).items;
        if (items.isNotEmpty) {
          _showItemOptions(
            items.firstWhere((i) => !i.isFolder, orElse: () => items.first),
          );
        }
        break;
      case 'deleteDialog':
        _showDeleteForeverDialog(<String>{'doc_1'});
        break;
      case 'toast':
        _showRestoredToast(hasMissingFolder: false);
        break;
      case 'toastMissingFolder':
        _showRestoredToast(hasMissingFolder: true);
        break;
      default:
        break;
    }
  }

  void _openTopMenu() {
    final dynamic state = _menuKey.currentState;
    if (state != null && state is PopupMenuButtonState) {
      state.showButtonMenu();
    }
  }

  void _showItemOptions(TrashItem item) {
    TrashItemOptionsSheet.show(
      context,
      item: item,
      onRestore: () => _restoreSingleItem(item),
      onDeleteForever: () => _showDeleteForeverDialog(<String>{item.id}),
    );
  }

  Future<void> _restoreSingleItem(TrashItem item) async {
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    if (!notifier.isPersistent) {
      final TrashItem? restored = notifier.restore(item.id);
      if (restored != null) {
        _showRestoredToast(hasMissingFolder: restored.originalFolderMissing);
      }
      return;
    }
    final LibraryRestoreResult res = await notifier.restoreItemAsync(item);
    if (!mounted) return;
    _handlePersistentRestoreOutcome(res);
  }

  Future<void> _restoreSelected() async {
    final TrashState state = ref.read(trashProvider);
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    final Set<String> ids = Set<String>.from(state.selectedIds);
    if (!notifier.isPersistent) {
      bool missingFolder = false;
      for (final String id in ids) {
        final TrashItem? restored = notifier.restore(id);
        if (restored != null && restored.originalFolderMissing) {
          missingFolder = true;
        }
      }
      _showRestoredToast(hasMissingFolder: missingFolder);
      return;
    }
    final LibraryRestoreResult res = await notifier.restoreSelectedAsync(ids);
    if (!mounted) return;
    _handlePersistentRestoreOutcome(res);
  }

  Future<void> _restoreAll() async {
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    if (!notifier.isPersistent) {
      final List<TrashItem> restored = notifier.restoreAll();
      final bool missingFolder = restored.any(
        (item) => item.originalFolderMissing,
      );
      _showRestoredToast(hasMissingFolder: missingFolder);
      return;
    }
    final LibraryRestoreResult res = await notifier.restoreAllAsync();
    if (!mounted) return;
    _handlePersistentRestoreOutcome(res);
  }

  void _handlePersistentRestoreOutcome(LibraryRestoreResult res) {
    if (res.hasConflict) {
      showAppSnackbar(
        context: context,
        message: res.conflictMessage!,
      );
      return;
    }
    if (res.restoredIds.isNotEmpty) {
      _showRestoredToast(
        hasMissingFolder: res.restoredToRootIds.isNotEmpty,
      );
    }
  }

  void _showRestoredToast({required bool hasMissingFolder}) {
    showAppSnackbar(
      context: context,
      message: hasMissingFolder
          ? 'Original folder no longer exists. Restored to Home.'
          : 'Restored to Home',
      onUndo: () => ref.read(trashProvider.notifier).undoRestore(),
    );
  }

  String _buildPersistentDeleteMessage(Set<String> targetIds) {
    final List<TrashItem> items = ref.read(trashProvider).items;
    final List<TrashItem> targets = items
        .where((TrashItem i) => targetIds.contains(i.id))
        .toList();
    if (targets.length == 1) {
      final TrashItem single = targets.single;
      if (single.isFolder) {
        final int count = single.itemCount ?? 0;
        if (count == 0) {
          return "This empty folder will be permanently deleted. This can't be undone.";
        }
        if (count == 1) {
          return "This folder and its 1 document will be permanently deleted. This can't be undone.";
        }
        return "This folder and its $count documents will be permanently deleted. This can't be undone.";
      }
      return "This document will be permanently deleted. This can't be undone.";
    }
    final int totalCount = targets.fold<int>(
      0,
      (int sum, TrashItem item) =>
          sum + (item.isFolder ? 1 + (item.itemCount ?? 0) : 1),
    );
    if (totalCount == 1) {
      return "This item will be permanently deleted. This can't be undone.";
    }
    return "These $totalCount items will be permanently deleted. This can't be undone.";
  }

  Future<T> _runWithDeleteProgress<T>(
    String title,
    Future<T> Function() action,
  ) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AppDialog(
          title: title,
          content: const Row(
            children: <Widget>[
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(child: Text('Removing items from device')),
            ],
          ),
          actions: const <Widget>[],
        ),
      ),
    );
    try {
      return await action();
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Future<void> _showDeleteForeverDialog(Set<String> targetIds) async {
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    final bool multi = targetIds.length > 1;
    final String message = notifier.isPersistent
        ? _buildPersistentDeleteMessage(targetIds)
        : (multi
              ? "These items will be permanently deleted. This can't be undone."
              : "This document will be permanently deleted. This can't be undone.");

    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Delete forever?',
      message: message,
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    if (!notifier.isPersistent) {
      notifier.deleteForever(targetIds);
      return;
    }

    final TrashDeleteResult res = await _runWithDeleteProgress(
      'Deleting permanently...',
      () => notifier.deleteForeverAsync(targetIds),
    );
    if (!mounted || res.refused) return;
    showAppSnackbar(context: context, message: 'Deleted forever');
  }

  Future<void> _showEmptyTrashDialog() async {
    final TrashNotifier notifier = ref.read(trashProvider.notifier);
    final bool? confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Empty trash?',
      message: "All items will be permanently deleted. This can't be undone.",
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    if (!notifier.isPersistent) {
      notifier.emptyTrash();
      return;
    }

    final TrashDeleteResult res = await _runWithDeleteProgress(
      'Emptying trash...',
      notifier.emptyTrashAsync,
    );
    if (!mounted || res.refused) return;
    showAppSnackbar(context: context, message: 'Trash emptied');
  }

  @override
  Widget build(BuildContext context) {
    final TrashState state = ref.watch(trashProvider);
    final TrashNotifier notifier = ref.read(trashProvider.notifier);

    return PopScope(
      canPop: !state.isSelecting,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop && state.isSelecting) {
          notifier.clearSelection();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: state.isSelecting
            ? _buildSelectionAppBar(state, notifier)
            : _buildStandardAppBar(state, notifier),
        body: (state.isLoading && widget.initialState != 'empty')
            ? const Center(child: CircularProgressIndicator())
            : state.isEmpty
            ? const TrashEmptyState()
            : _buildTrashList(state, notifier),
        bottomNavigationBar: state.isSelecting
            ? TrashSelectionBottomBar(
                selectedCount: state.selectedIds.length,
                onRestore: _restoreSelected,
                onDeleteForever: () =>
                    _showDeleteForeverDialog(state.selectedIds),
              )
            : null,
      ),
    );
  }

  PreferredSizeWidget _buildStandardAppBar(
    TrashState state,
    TrashNotifier notifier,
  ) {
    return BackTitleBar(
      title: 'Trash',
      actions: <Widget>[
        if (state.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Icon(
              Symbols.more_vert_rounded,
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
              size: 20,
            ),
          )
        else
          PopupMenuButton<String>(
            key: _menuKey,
            icon: Icon(
              Symbols.more_vert_rounded,
              color: Theme.of(context).colorScheme.onSurface,
              size: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 4,
            onSelected: (String action) {
              if (action == 'select') {
                if (state.items.isNotEmpty) {
                  notifier.startSelect(state.items.first.id);
                }
              } else if (action == 'restore_all') {
                _restoreAll();
              } else if (action == 'empty_trash') {
                _showEmptyTrashDialog();
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'select',
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.checklist_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 12),
                    Text('Select', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              const PopupMenuItem<String>(
                value: 'restore_all',
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.restore_from_trash_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 12),
                    Text('Restore all', style: TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              const PopupMenuItem<String>(
                value: 'empty_trash',
                child: Row(
                  children: <Widget>[
                    Icon(
                      Symbols.delete_forever_rounded,
                      size: 18,
                      color: AppColors.destructive,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Empty trash',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.destructive,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  PreferredSizeWidget _buildSelectionAppBar(
    TrashState state,
    TrashNotifier notifier,
  ) {
    final Color surface =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return AppBar(
      backgroundColor: surface,
      elevation: 0.5,
      leading: IconButton(
        icon: Icon(Symbols.close_rounded, color: onSurface),
        onPressed: notifier.clearSelection,
      ),
      title: Text(
        '${state.selectedIds.length} selected',
        style: TextStyle(
          color: onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: <Widget>[
        IconButton(
          icon: Icon(
            Symbols.select_all_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          tooltip: 'Select all',
          onPressed: notifier.selectAll,
        ),
      ],
    );
  }

  Widget _buildTrashList(TrashState state, TrashNotifier notifier) {
    final List<TrashItem> folders = state.items
        .where((i) => i.isFolder)
        .toList();
    final List<TrashItem> docs = state.items.where((i) => !i.isFolder).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        const TrashInfoBanner(),
        const SizedBox(height: 14),

        if (folders.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              'FOLDERS (${folders.length})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
            ),
          ),
          ...folders.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TrashCard(
                item: item,
                isSelecting: state.isSelecting,
                isSelected: state.selectedIds.contains(item.id),
                onTap: () {
                  if (state.isSelecting) {
                    notifier.toggleSelect(item.id);
                  } else {
                    _showItemOptions(item);
                  }
                },
                onLongPress: () => notifier.startSelect(item.id),
                onOptionsTap: () => _showItemOptions(item),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (docs.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              'DOCUMENTS (${docs.length})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 0.8,
              ),
            ),
          ),
          ...docs.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TrashCard(
                item: item,
                isSelecting: state.isSelecting,
                isSelected: state.selectedIds.contains(item.id),
                onTap: () {
                  if (state.isSelecting) {
                    notifier.toggleSelect(item.id);
                  } else {
                    _showItemOptions(item);
                  }
                },
                onLongPress: () => notifier.startSelect(item.id),
                onOptionsTap: () => _showItemOptions(item),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
