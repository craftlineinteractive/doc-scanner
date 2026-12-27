import 'scan_session_state.dart';

/// Where the photos of an unfinished scan are kept until it is saved or thrown
/// away. A photo counts as taken only once [keep] has returned.
abstract interface class ScanDraftStore {
  /// Makes sure there is room for one more photo and returns the path to
  /// write it to. Throws an `AppException` when the phone is full.
  Future<String> newPhotoPath(String id);

  /// Turns the finished file at [newPhotoPath] into a page's photo and
  /// returns its final path. After this it survives the app being killed.
  Future<String> keep(String id, {String extension});

  /// Removes what a failed photo left behind.
  Future<void> dropUnfinished(String id);

  /// Remembers order, names and settings of the pages. Only the newest of
  /// several waiting calls is written.
  void remember(ScanSessionState session);

  /// Completes when everything given to [remember] is on disk.
  Future<void> settled();

  /// The unfinished scan of an earlier run, or `null`.
  Future<ScanSessionState?> load();

  /// Deletes the whole draft with its photos.
  Future<void> discard();
}
