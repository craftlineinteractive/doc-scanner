import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/page_number_spec.dart';
import '../domain/watermark_spec.dart';

/// Snapshot of a document's watermark & page-number specs for single-step Undo.
class WatermarkUndoSnapshot {
  const WatermarkUndoSnapshot({
    required this.documentId,
    required this.previousWatermark,
    required this.previousPageNumber,
  });

  final String documentId;
  final WatermarkSpec? previousWatermark;
  final PageNumberSpec? previousPageNumber;
}

/// Manages applied [WatermarkSpec]s per document ID in memory.
class WatermarkNotifier extends Notifier<Map<String, WatermarkSpec>> {
  @override
  Map<String, WatermarkSpec> build() => <String, WatermarkSpec>{};

  WatermarkSpec? forDocument(String docId) => state[docId];

  void setForDocument(String docId, WatermarkSpec? spec) {
    final Map<String, WatermarkSpec> next = Map<String, WatermarkSpec>.from(
      state,
    );
    if (spec == null || !spec.enabled) {
      next.remove(docId);
    } else {
      next[docId] = spec;
    }
    state = next;
  }
}

/// Manages applied [PageNumberSpec]s per document ID in memory.
class PageNumbersNotifier extends Notifier<Map<String, PageNumberSpec>> {
  @override
  Map<String, PageNumberSpec> build() => <String, PageNumberSpec>{};

  PageNumberSpec? forDocument(String docId) => state[docId];

  void setForDocument(String docId, PageNumberSpec? spec) {
    final Map<String, PageNumberSpec> next = Map<String, PageNumberSpec>.from(
      state,
    );
    if (spec == null || !spec.enabled) {
      next.remove(docId);
    } else {
      next[docId] = spec;
    }
    state = next;
  }
}

final NotifierProvider<WatermarkNotifier, Map<String, WatermarkSpec>>
watermarkProvider =
    NotifierProvider<WatermarkNotifier, Map<String, WatermarkSpec>>(
      WatermarkNotifier.new,
    );

final NotifierProvider<PageNumbersNotifier, Map<String, PageNumberSpec>>
pageNumbersProvider =
    NotifierProvider<PageNumbersNotifier, Map<String, PageNumberSpec>>(
      PageNumbersNotifier.new,
    );
