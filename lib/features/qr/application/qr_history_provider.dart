import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/qr_history_entry.dart';
import '../domain/qr_history_repository.dart';
import '../../home/application/home_providers.dart';

/// Active repository supplying initial QR scan history (empty in production).
final Provider<QrHistoryRepository> qrHistoryRepositoryProvider =
    Provider<QrHistoryRepository>((ref) => const EmptyQrHistoryRepository());

/// Sample QR payloads used by Camera QR "Auto Detect" in demo mode (empty in production).
final Provider<List<String>> qrScannerPayloadsProvider = Provider<List<String>>(
  (Ref ref) => const <String>[],
);

/// State of the in-memory QR scan & generation history list.
class QrHistoryState {
  const QrHistoryState({
    required this.entries,
    this.lastUndoSnapshot,
    this.lastUndoMessage,
  });

  final List<QrHistoryEntry> entries;
  final List<QrHistoryEntry>? lastUndoSnapshot;
  final String? lastUndoMessage;

  bool get canUndo => lastUndoSnapshot != null;
  bool get isEmpty => entries.isEmpty;

  QrHistoryState copyWith({
    List<QrHistoryEntry>? entries,
    List<QrHistoryEntry>? lastUndoSnapshot,
    String? lastUndoMessage,
    bool clearUndo = false,
  }) {
    return QrHistoryState(
      entries: entries ?? this.entries,
      lastUndoSnapshot: clearUndo
          ? null
          : (lastUndoSnapshot ?? this.lastUndoSnapshot),
      lastUndoMessage: clearUndo
          ? null
          : (lastUndoMessage ?? this.lastUndoMessage),
    );
  }
}

/// Manages QR scan history capped at 100 entries with consecutive deduplication
/// and single-step Undo for delete and clear-all actions.
class QrHistoryNotifier extends Notifier<QrHistoryState> {
  static const int maxEntries = 100;
  int _counter = 100;

  @override
  QrHistoryState build() {
    final List<QrHistoryEntry> initial = ref
        .watch(qrHistoryRepositoryProvider)
        .loadInitial();
    return QrHistoryState(entries: initial);
  }

  /// Prepends [rawPayload] to history unless it matches the latest entry.
  void add(String rawPayload, {bool isGenerated = false}) {
    final String trimmed = rawPayload.trim();
    if (trimmed.isEmpty) return;

    if (state.entries.isNotEmpty &&
        state.entries.first.rawPayload == rawPayload) {
      return;
    }

    _counter++;
    final QrHistoryEntry entry = QrHistoryEntry(
      id: 'qr_$_counter',
      rawPayload: rawPayload,
      scannedAt: ref.read(libraryClockProvider)(),
      isGenerated: isGenerated,
    );

    final List<QrHistoryEntry> next = <QrHistoryEntry>[entry, ...state.entries];
    state = state.copyWith(
      entries: next.length > maxEntries ? next.sublist(0, maxEntries) : next,
      clearUndo: true,
    );
  }

  /// Removes a single history entry and keeps a snapshot for single-step undo.
  void delete(String id) {
    final int index = state.entries.indexWhere((QrHistoryEntry e) => e.id == id);
    if (index == -1) return;

    final List<QrHistoryEntry> snapshot = List<QrHistoryEntry>.from(
      state.entries,
    );
    final List<QrHistoryEntry> next = List<QrHistoryEntry>.from(state.entries)
      ..removeAt(index);

    state = QrHistoryState(
      entries: next,
      lastUndoSnapshot: snapshot,
      lastUndoMessage: 'Deleted',
    );
  }

  /// Removes all entries and keeps a snapshot for single-step undo.
  void clearAll() {
    if (state.entries.isEmpty) return;
    final List<QrHistoryEntry> snapshot = List<QrHistoryEntry>.from(
      state.entries,
    );
    state = QrHistoryState(
      entries: const <QrHistoryEntry>[],
      lastUndoSnapshot: snapshot,
      lastUndoMessage: 'Scan history cleared',
    );
  }

  /// Restores the entries removed by the most recent delete or clear-all.
  void undo() {
    final List<QrHistoryEntry>? snapshot = state.lastUndoSnapshot;
    if (snapshot == null) return;
    state = QrHistoryState(entries: snapshot);
  }
}

final NotifierProvider<QrHistoryNotifier, QrHistoryState> qrHistoryProvider =
    NotifierProvider<QrHistoryNotifier, QrHistoryState>(QrHistoryNotifier.new);
