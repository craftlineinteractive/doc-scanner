import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable multi-selection state shared by Home and Folder Detail screens.
class SelectionState {
  const SelectionState({
    this.isSelecting = false,
    this.selectedIds = const <String>{},
  });

  final bool isSelecting;
  final Set<String> selectedIds;

  int get count => selectedIds.length;

  SelectionState copyWith({bool? isSelecting, Set<String>? selectedIds}) {
    return SelectionState(
      isSelecting: isSelecting ?? this.isSelecting,
      selectedIds: selectedIds ?? this.selectedIds,
    );
  }
}

/// Manages document multi-selection on Home and Folder Detail screens.
class SelectionNotifier extends Notifier<SelectionState> {
  @override
  SelectionState build() => const SelectionState();

  /// Enters selection mode optionally pre-selecting [initialId].
  void start([String? initialId]) {
    state = SelectionState(
      isSelecting: true,
      selectedIds: initialId != null ? <String>{initialId} : const <String>{},
    );
  }

  /// Toggles [id] in the active selection set. Remains in selection mode even
  /// if the user temporarily deselects all items.
  void toggle(String id) {
    final Set<String> next = Set<String>.from(state.selectedIds);
    if (!next.add(id)) {
      next.remove(id);
    }
    state = state.copyWith(isSelecting: true, selectedIds: next);
  }

  /// Selects every id in [allIds] (or clears selection if already all selected).
  void selectAll(Iterable<String> allIds) {
    final Set<String> target = Set<String>.from(allIds);
    final bool alreadyAll =
        target.isNotEmpty && state.selectedIds.containsAll(target);
    state = SelectionState(
      isSelecting: true,
      selectedIds: alreadyAll ? const <String>{} : target,
    );
  }

  /// Replaces the selected set explicitly (used by gallery preview states).
  void setSelected(Iterable<String> ids) {
    state = SelectionState(
      isSelecting: true,
      selectedIds: Set<String>.from(ids),
    );
  }

  /// Clears selection and exits selection mode.
  void clear() {
    if (!state.isSelecting && state.selectedIds.isEmpty) return;
    state = const SelectionState();
  }
}

/// Active document selection state provider.
final NotifierProvider<SelectionNotifier, SelectionState> selectionProvider =
    NotifierProvider<SelectionNotifier, SelectionState>(SelectionNotifier.new);
