import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/vault_providers.dart';
import '../../../core/storage/app_directories.dart';
import '../../../core/storage/page_file_probe.dart';
import '../../home/application/home_providers.dart';
import '../../home/domain/library_repository.dart';
import '../../home/domain/library_types.dart';

/// Reads the page files of one document off the main thread. Gives `null` when
/// the library keeps no files, as in demo mode.
final Provider<Future<PageFilesReport?> Function(String documentId)>
documentFilesReaderProvider =
    Provider<Future<PageFilesReport?> Function(String documentId)>(
      (Ref ref) => (String documentId) async {
        final LibraryRepository repo = ref.read(libraryRepositoryProvider);
        if (repo is SyncLibraryRepository) return null;
        final List<LibraryPageRecord> pages = await repo.listPages(documentId);
        final AppDirectories dirs = await ref.read(
          appDirectoriesProvider.future,
        );
        return probePageFiles(<PageFilePaths>[
          for (final LibraryPageRecord page in pages)
            (
              original: dirs.resolveVaultFile(page.originalRelPath).path,
              processed: page.processedRelPath == null
                  ? null
                  : dirs.resolveVaultFile(page.processedRelPath!).path,
            ),
        ]);
      },
    );
