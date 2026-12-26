import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../core/models/scan_document.dart';
import '../../features/home/application/library_store.dart';
import '../../features/trash/application/trash_providers.dart';
import '../../features/trash/domain/trash_item.dart';
import '../routes.dart';
import 'external_link.dart';

/// Longest wait for the library to finish loading.
const Duration kLinkLibraryTimeout = Duration(seconds: 5);

/// Whether a link may open a locked document.
///
/// THE APP-LOCK HOOK: always refuses for now. The app-lock step replaces this
/// with a PIN check that returns true only after the correct PIN.
typedef LockedLinkCheck = Future<bool> Function(ScanDocument document);

final Provider<LockedLinkCheck> lockedLinkCheckProvider =
    Provider<LockedLinkCheck>((Ref ref) => (ScanDocument _) async => false);

/// What was found behind a document or folder link.
sealed class LinkedItem {
  const LinkedItem();
}

class LinkedItemFound extends LinkedItem {
  const LinkedItemFound(this.location);
  final String location;
}

class LinkedItemLocked extends LinkedItem {
  const LinkedItemLocked();
}

class LinkedItemTrashed extends LinkedItem {
  const LinkedItemTrashed({required this.isFolder});
  final bool isFolder;
}

class LinkedItemMissing extends LinkedItem {
  const LinkedItemMissing({required this.isFolder});
  final bool isFolder;
}

/// The library could not be read, so nothing is known about the item.
class LinkedItemUnknown extends LinkedItem {
  const LinkedItemUnknown();
}

/// Looks up the item behind [link] once the library has loaded.
Future<LinkedItem> lookUpLinkedItem(Ref ref, ExternalLink link) async {
  final LibraryState? library = await _whenReady(
    ref,
    libraryStoreProvider,
    (LibraryState s) => !s.isLoading,
  );
  if (library == null) return const LinkedItemUnknown();

  switch (link) {
    case LinkToDocument(:final String id):
      for (final ScanDocument document in library.documents) {
        if (document.id != id) continue;
        if (document.isLocked &&
            !await ref.read(lockedLinkCheckProvider)(document)) {
          return const LinkedItemLocked();
        }
        return LinkedItemFound(_documentLocation(link, document));
      }
      return _whereElse(ref, id, isFolder: false);
    case LinkToFolder(:final String id):
      if (library.folderById(id) != null) {
        return LinkedItemFound(AppRoutes.folderDetailPath(id));
      }
      return _whereElse(ref, id, isFolder: true);
    case LinkToScreen() || LinkToHome() || LinkInvalid():
      return const LinkedItemUnknown();
  }
}

String _documentLocation(LinkToDocument link, ScanDocument document) {
  final int lastPage = document.pageCount > 0 ? document.pageCount - 1 : 0;
  final int page = link.page > lastPage ? lastPage : link.page;
  return '${link.route}?id=${document.id}${page > 0 ? '&page=$page' : ''}';
}

Future<LinkedItem> _whereElse(
  Ref ref,
  String id, {
  required bool isFolder,
}) async {
  final TrashState? trash = await _whenReady(
    ref,
    trashProvider,
    (TrashState s) => !s.isLoading,
  );
  if (trash == null) return const LinkedItemUnknown();
  final bool trashed = trash.items.any(
    (TrashItem item) =>
        item.isFolder == isFolder &&
        (item.id == id ||
            item.sourceDocument?.id == id ||
            item.sourceFolder?.id == id),
  );
  return trashed
      ? LinkedItemTrashed(isFolder: isFolder)
      : LinkedItemMissing(isFolder: isFolder);
}

/// The first value of [provider] that is [ready], or null after the timeout.
Future<T?> _whenReady<T>(
  Ref ref,
  ProviderListenable<T> provider,
  bool Function(T value) ready,
) async {
  final Completer<T?> result = Completer<T?>();
  final ProviderSubscription<T> subscription = ref.listen<T>(provider, (
    T? _,
    T next,
  ) {
    if (ready(next) && !result.isCompleted) result.complete(next);
  }, fireImmediately: true);
  final Timer timer = Timer(kLinkLibraryTimeout, () {
    if (!result.isCompleted) result.complete(null);
  });
  try {
    return await result.future;
  } finally {
    timer.cancel();
    subscription.close();
  }
}
