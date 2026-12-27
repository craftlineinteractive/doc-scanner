import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../domain/crop_quad.dart';
import '../domain/crop_shape.dart';
import '../domain/page_photo.dart';
import '../domain/scan_filter.dart';
import '../domain/scan_draft.dart';
import '../domain/scan_page.dart';
import '../domain/scan_session_state.dart';
import 'scan_draft_provider.dart';
import 'scan_saver_provider.dart';

export '../domain/scan_session_state.dart';

/// State notifier managing active multi-page document review state.
class ScanSessionNotifier extends Notifier<ScanSessionState> {
  ScanDraftStore? _drafts;
  Future<ScanSessionState?>? _pending;

  @override
  ScanSessionState build() {
    final ScanDraftStore? drafts = _drafts = ref.watch(scanDraftStoreProvider);
    _pending = null;
    if (drafts != null) {
      listenSelf((ScanSessionState? before, ScanSessionState now) {
        // Sample pages are never stored.
        bool real(ScanSessionState? s) =>
            s?.pages.any((ScanPage p) => p.photo != null) ?? false;
        if (real(now) || real(before)) drafts.remember(now);
      });
    }
    return const ScanSessionState();
  }

  /// The unfinished scan of an earlier run, until it is continued or thrown
  /// away. Read once.
  Future<ScanSessionState?> pendingDraft() =>
      _pending ??= _loadDraft();

  Future<ScanSessionState?> _loadDraft() async {
    final ScanDraftStore? drafts = _drafts;
    final ScanSessionState? found = await drafts?.load();
    final String? id = found?.savingAs;
    if (found == null || id == null) return found;
    // The app stopped while saving. Either the document is complete, or its
    // photos are all still here.
    bool isSaved = false;
    try {
      isSaved = await ref.read(scanSaverProvider)?.settle(id, addTo: found.addTo) ??
          false;
    } on Object {
      // Not known: a scan offered twice is better than a lost one.
    }
    if (isSaved) {
      await drafts!.discard();
      return null;
    }
    return found.copyWith(savingAs: () => null);
  }

  /// The user was asked about the unfinished scan in this run.
  bool wasOffered = false;

  /// Completes when that question is answered and acted on.
  Future<void>? offer;

  /// Brings the unfinished scan back, in front of pages made since. Safe to
  /// call before every photo.
  Future<void> restoreDraft() async {
    final ScanSessionState? found = await pendingDraft();
    _pending = Future<ScanSessionState?>.value();
    if (found == null || !ref.mounted) return;
    final Set<String> here = <String>{
      for (final ScanPage p in state.pages) p.id,
    };
    state = found.copyWith(
      pages: <ScanPage>[
        ...found.pages.where((ScanPage p) => !here.contains(p.id)),
        ...state.pages,
      ],
      showCropAfterCapture: state.showCropAfterCapture,
    );
  }

  /// Throws the scan away together with its photos.
  Future<void> discard() async {
    _pending = Future<ScanSessionState?>.value();
    state = ScanSessionState(showCropAfterCapture: state.showCropAfterCapture);
    await _drafts?.discard();
  }

  /// The document will go to [folderId], or the pages to the document [addTo].
  /// Only for a scan that has not begun.
  void startIn(String? folderId, {String? addTo}) {
    if (state.pages.isEmpty &&
        (state.folderId != folderId || state.addTo != addTo)) {
      state = state.copyWith(folderId: () => folderId, addTo: () => addTo);
    }
  }

  /// Notes on disk which document the pages are being written to.
  Future<void> markSaving(String? documentId) async {
    state = state.copyWith(savingAs: () => documentId);
    await _drafts?.settled();
  }

  void setFilter(int index, ScanFilter filter) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    updated[index] = updated[index].copyWith(filter: filter);
    state = state.copyWith(pages: updated);
  }

  void applyFilterToAll(ScanFilter filter) {
    final updated = state.pages
        .map((page) => page.copyWith(filter: filter))
        .toList();
    state = state.copyWith(pages: updated);
  }

  void rotate(int index, {bool clockwise = true}) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    final currentTurns = updated[index].rotationQuarterTurns;
    final nextTurns = clockwise
        ? (currentTurns + 1) % 4
        : (currentTurns + 3) % 4;
    updated[index] = updated[index].copyWith(
      rotationQuarterTurns: nextTurns,
      photo: updated[index].photo?.withoutFlat(),
    );
    state = state.copyWith(pages: updated);
  }

  void setCrop(int index, CropQuad quad) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    updated[index] = updated[index].copyWith(crop: quad);
    state = state.copyWith(pages: updated);
  }

  void setShape(int index, CropShape shape) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    final ratio = shape.aspectRatio;
    final newCrop = (ratio != null)
        ? CropQuad.fromAspectRatio(ratio)
        : CropQuad.mockAdjust();
    updated[index] = updated[index].copyWith(
      shape: shape,
      crop: newCrop,
      photo: updated[index].photo?.withoutFlat(),
    );
    state = state.copyWith(pages: updated);
  }

  void autoDetect(int index) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    updated[index] = updated[index].copyWith(crop: CropQuad.inset(0.05));
    state = state.copyWith(pages: updated);
  }

  void flip(int index) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    updated[index] = updated[index].copyWith(
      isFlipped: !updated[index].isFlipped,
      photo: updated[index].photo?.withoutFlat(),
    );
    state = state.copyWith(pages: updated);
  }

  void deletePage(int index) {
    if (index < 0 || index >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages)..removeAt(index);
    int nextIndex = state.currentIndex;
    if (nextIndex >= updated.length) {
      nextIndex = updated.length - 1;
    }
    state = state.copyWith(
      pages: updated,
      currentIndex: nextIndex < 0 ? 0 : nextIndex,
    );
  }

  void movePage(int from, int to) {
    if (from < 0 || from >= state.pages.length) return;
    if (to < 0 || to >= state.pages.length) return;
    final updated = List<ScanPage>.from(state.pages);
    final item = updated.removeAt(from);
    updated.insert(to, item);
    state = state.copyWith(pages: updated);
  }

  /// Camera-review UI placeholder: intentionally kept strictly in memory
  /// (creates 0 SQLite rows and 0 vault files until real camera persistence).
  void capturePlaceholderPage() {
    final int nextNumber = state.pages.length + 1;
    final ScanPage newPage = ScanPage(
      id: 'captured_$nextNumber',
      variant: MockDocumentVariant.invoice,
      filter: ScanFilter.vividLight,
      crop: CropQuad.mockAdjust(),
    );
    final List<ScanPage> next = List<ScanPage>.from(state.pages)..add(newPage);
    state = state.copyWith(pages: next, currentIndex: next.length - 1);
  }

  void addMockPage() => capturePlaceholderPage();

  /// Adds a page with a real photo and shows it, or gives the page that is
  /// being retaken its new photo.
  void addPhoto({
    required String id,
    required String path,
    double? focal,
    ScanFilter filter = ScanFilter.original,
    List<PagePoint>? corners,
  }) {
    final int old = state.retakeId == null
        ? -1
        : state.pages.indexWhere((ScanPage p) => p.id == state.retakeId);
    final ScanPage page = ScanPage(
      id: id,
      variant: MockDocumentVariant.invoice,
      filter: old < 0 ? filter : state.pages[old].filter,
      crop: const CropQuad.standard(),
      photo: PagePhoto(path: path, focal: focal, corners: corners),
    );
    final List<ScanPage> next = List<ScanPage>.of(state.pages);
    if (old < 0) {
      next.add(page);
    } else {
      next[old] = page;
    }
    state = state.copyWith(
      pages: next,
      currentIndex: old < 0 ? next.length - 1 : old,
      clearRetake: true,
    );
  }

  /// The next photo replaces the one of page [id].
  void startRetake(String id) => state = state.copyWith(retakeId: id);

  void cancelRetake() {
    if (state.retakeId != null) state = state.copyWith(clearRetake: true);
  }

  /// Puts a deleted page back.
  void insertPage(int index, ScanPage page) {
    if (state.pages.any((ScanPage p) => p.id == page.id)) return;
    final int at = index.clamp(0, state.pages.length);
    state = state.copyWith(
      pages: List<ScanPage>.of(state.pages)..insert(at, page),
      currentIndex: at,
    );
  }

  /// Puts [pages] where the first of the pages [ids] is and removes those.
  void replacePages(Set<String> ids, List<ScanPage> pages) {
    final int at = state.pages.indexWhere((ScanPage p) => ids.contains(p.id));
    if (at < 0) return;
    state = state.copyWith(
      pages: <ScanPage>[
        ...state.pages.take(at),
        ...pages,
        ...state.pages.skip(at).where((ScanPage p) => !ids.contains(p.id)),
      ],
      currentIndex: at + pages.length - 1,
    );
  }

  /// Settings found in the background. Dropped when the user changed the
  /// corners [before] meanwhile.
  void completePhoto(
    String id, {
    required List<PagePoint>? before,
    required List<PagePoint> corners,
    required double degrees,
    required int extraTurns,
  }) {
    state = state.copyWith(
      pages: <ScanPage>[
        for (final ScanPage p in state.pages)
          p.id == id &&
                  p.photo != null &&
                  p.photo!.degrees == null &&
                  identical(p.photo!.corners, before)
              ? p.copyWith(
                  photo: p.photo!.withFound(corners, degrees),
                  rotationQuarterTurns:
                      (p.rotationQuarterTurns + extraTurns) % 4,
                )
              : p,
      ],
    );
  }

  /// Removes page [id] and returns its photo settings.
  PagePhoto? takePhoto(String id) {
    final int at = state.pages.indexWhere((ScanPage p) => p.id == id);
    if (at < 0) return null;
    final PagePhoto? photo = state.pages[at].photo;
    deletePage(at);
    return photo;
  }

  /// Changes the photo settings of page [id], if it is still there.
  void updatePhoto(String id, PagePhoto Function(PagePhoto photo) change) {
    state = state.copyWith(
      pages: <ScanPage>[
        for (final ScanPage p in state.pages)
          p.id == id && p.photo != null
              ? p.copyWith(photo: change(p.photo!))
              : p,
      ],
    );
  }

  void rename(String name) {
    state = state.copyWith(docName: name.trim(), isNamed: true);
  }

  void goTo(int index) {
    if (index < 0 || index >= state.pages.length) return;
    state = state.copyWith(currentIndex: index);
  }

  void setShowCropAfterCapture(bool value) {
    state = state.copyWith(showCropAfterCapture: value);
  }

  void reset() {
    state = const ScanSessionState();
  }
}

/// Provider exposing [ScanSessionState].
final NotifierProvider<ScanSessionNotifier, ScanSessionState>
scanSessionProvider = NotifierProvider<ScanSessionNotifier, ScanSessionState>(
  ScanSessionNotifier.new,
);
