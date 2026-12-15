import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/saved_signature.dart';
import '../domain/signature_repository.dart';

/// Repository supplying initial saved signatures (empty in production).
final Provider<SignatureRepository> signatureRepositoryProvider =
    Provider<SignatureRepository>(
      (Ref ref) => const EmptySignatureRepository(),
    );

/// State for saved signatures plus single-step Undo snapshot on delete.
class SavedSignaturesState {
  const SavedSignaturesState({
    required this.items,
    this.transientItems = const <String, SavedSignature>{},
    this.lastDeleted,
    this.lastDeletedIndex,
  });

  final List<SavedSignature> items;

  /// One-off signatures created with "Save for later" OFF so overlays still render them.
  final Map<String, SavedSignature> transientItems;
  final SavedSignature? lastDeleted;
  final int? lastDeletedIndex;

  bool get isAtLimit => items.length >= kMaxSavedSignatures;

  /// Resolves a signature by [id] from either saved or transient one-off signatures.
  SavedSignature? findById(String id) {
    for (final SavedSignature s in items) {
      if (s.id == id) return s;
    }
    return transientItems[id];
  }

  SavedSignaturesState copyWith({
    List<SavedSignature>? items,
    Map<String, SavedSignature>? transientItems,
    SavedSignature? lastDeleted,
    int? lastDeletedIndex,
    bool clearUndo = false,
  }) {
    return SavedSignaturesState(
      items: items ?? this.items,
      transientItems: transientItems ?? this.transientItems,
      lastDeleted: clearUndo ? null : (lastDeleted ?? this.lastDeleted),
      lastDeletedIndex: clearUndo
          ? null
          : (lastDeletedIndex ?? this.lastDeletedIndex),
    );
  }
}

/// Manages up to 5 saved signatures and transient one-off signatures in memory.
class SavedSignaturesNotifier extends Notifier<SavedSignaturesState> {
  int _idSeed = 200;

  @override
  SavedSignaturesState build() {
    final List<SavedSignature> initial = ref
        .watch(signatureRepositoryProvider)
        .loadInitial();
    return SavedSignaturesState(
      items: List<SavedSignature>.unmodifiable(initial),
    );
  }

  String nextId() {
    _idSeed++;
    return 'sig_$_idSeed';
  }

  /// Adds a saved signature (no-op if limit already reached).
  bool add(SavedSignature signature) {
    if (state.isAtLimit) return false;
    state = state.copyWith(
      items: List<SavedSignature>.unmodifiable(<SavedSignature>[
        ...state.items,
        signature,
      ]),
      clearUndo: true,
    );
    return true;
  }

  /// Registers a one-off signature without adding it to the saved library.
  void registerTransient(SavedSignature signature) {
    state = state.copyWith(
      transientItems: <String, SavedSignature>{
        ...state.transientItems,
        signature.id: signature,
      },
    );
  }

  /// Renames an existing saved signature by [id].
  void rename(String id, String newName) {
    final String trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      items: List<SavedSignature>.unmodifiable(<SavedSignature>[
        for (final SavedSignature s in state.items)
          if (s.id == id) s.copyWith(name: trimmed) else s,
      ]),
    );
  }

  /// Deletes the saved signature with [id], keeping a single-step undo snapshot.
  void delete(String id) {
    final int idx = state.items.indexWhere((SavedSignature s) => s.id == id);
    if (idx < 0) return;
    final SavedSignature removed = state.items[idx];
    final List<SavedSignature> next = List<SavedSignature>.from(state.items)
      ..removeAt(idx);
    state = state.copyWith(
      items: List<SavedSignature>.unmodifiable(next),
      lastDeleted: removed,
      lastDeletedIndex: idx,
    );
  }

  /// Restores the last deleted signature at its original position.
  void undoDelete() {
    final SavedSignature? removed = state.lastDeleted;
    final int? idx = state.lastDeletedIndex;
    if (removed == null || idx == null) return;
    final List<SavedSignature> next = List<SavedSignature>.from(state.items);
    final int insertAt = idx.clamp(0, next.length);
    next.insert(insertAt, removed);
    state = state.copyWith(
      items: List<SavedSignature>.unmodifiable(next),
      clearUndo: true,
    );
  }
}

final NotifierProvider<SavedSignaturesNotifier, SavedSignaturesState>
savedSignaturesProvider =
    NotifierProvider<SavedSignaturesNotifier, SavedSignaturesState>(
      SavedSignaturesNotifier.new,
    );
