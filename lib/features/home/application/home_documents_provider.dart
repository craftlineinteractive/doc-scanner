import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/home_documents.dart';
import '../domain/library_repository.dart';
import 'home_providers.dart';

/// Whether the library already sits in memory, as in demo mode, so Home can
/// pick its documents from there instead of asking the database.
final Provider<bool> libraryIsInMemoryProvider = Provider<bool>((Ref ref) {
  final LibraryRepository repo = ref.watch(libraryRepositoryProvider);
  return repo is SyncLibraryRepository && !repo.runsHeavyOpsAsync;
});

/// Live result of one Home request, read from the database.
final homeDocumentsProvider = StreamProvider.autoDispose
    .family<HomeDocumentsPage, HomeDocumentsQuery>((
      Ref ref,
      HomeDocumentsQuery query,
    ) {
      return ref
          .watch(libraryRepositoryProvider)
          .watchHomeDocuments(query)
          .handleError((Object error, StackTrace stackTrace) {
            ref
                .read(libraryFailureQueueProvider.notifier)
                .enqueue(failureFromError(error, stackTrace));
            // Rethrown so the list knows there is no result to wait for.
            Error.throwWithStackTrace(error, stackTrace);
          });
    }, retry: (_, _) => null);
