import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/scan_document.dart';
import '../../home/application/home_providers.dart';
import '../../home/application/library_store.dart';
import '../../scan_review/domain/scan_filter.dart';
import '../domain/saved_document.dart';
import '../domain/stored_pages.dart';
import '../domain/viewer_page.dart';
import 'viewer_providers.dart';

/// Real [StoredPages], overridden only in `productionOverrides`.
final Provider<StoredPages?> productionStoredPagesProvider =
    Provider<StoredPages?>((Ref ref) => null);

/// Pages of saved documents, or `null` where pages are only drawn.
final Provider<StoredPages?> storedPagesProvider = Provider<StoredPages?>(
  (Ref ref) => ref.watch(libraryUseDemoModeProvider)
      ? null
      : ref.watch(productionStoredPagesProvider),
);

/// Pages of one document; read again whenever the document changes, with the
/// old ones shown until then.
final documentPagesProvider = FutureProvider.autoDispose
    .family<List<StoredPage>, String>((Ref ref, String documentId) async {
      ref.watch(
        libraryStoreProvider.select((LibraryState s) {
          for (final ScanDocument d in s.documents) {
            if (d.id == documentId) return (d.modifiedAt, d.pageCount);
          }
          return null;
        }),
      );
      return await ref.watch(storedPagesProvider)?.of(documentId) ??
          const <StoredPage>[];
    });

/// The document for a viewer screen, rebuilt with every change.
SavedDocument watchSavedDocument(WidgetRef ref, String id) {
  ref.watch(savedDocumentsProvider);
  final SavedDocument doc = ref
      .read(savedDocumentsProvider.notifier)
      .getDocument(id);
  if (ref.watch(storedPagesProvider) == null) return doc;
  final List<StoredPage>? pages = ref.watch(documentPagesProvider(id)).value;
  return doc.copyWith(
    pages: <ViewerPage>[
      for (int i = 0; i < (pages?.length ?? doc.pageCount); i++)
        _viewerPage(pages?[i], doc.pages.first, '${id}_$i'),
    ],
  );
}

ViewerPage _viewerPage(StoredPage? page, ViewerPage model, String id) {
  final ScanFilter filter = ScanFilter.values.firstWhere(
    (ScanFilter f) => f.key == page?.filterKey,
    orElse: () => ScanFilter.original,
  );
  return ViewerPage(
    id: page?.id ?? id,
    variant: model.variant,
    filter: filter,
    filterLabel: filter.label,
    hasOcr: false,
    extractedText: '',
    picture: PagePicture(
      path: page?.path,
      aspect: page == null || page.width <= 0 || page.height <= 0
          ? null
          : page.width / page.height,
    ),
  );
}
