import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/storage/app_directories.dart';
import '../../core/storage/free_space_source.dart';
import '../../core/storage/vault.dart';
import '../../core/storage/vault_maintenance.dart';

/// Composition-root bridge reading all DB-referenced page paths (including
/// soft-deleted documents in Trash) for orphan sweeping.
class DbReferencedPathsSource implements ReferencedPathsSource {
  const DbReferencedPathsSource(this._db);

  final AppDatabase _db;

  @override
  Future<Set<String>> allReferencedRelPaths() =>
      _db.pagesDao.allReferencedRelPaths();
}

/// Provides lazy app-private support and cache directories.
/// Must be overridden in `productionOverrides` or tests using `Vault`.
final FutureProvider<AppDirectories> appDirectoriesProvider =
    FutureProvider<AppDirectories>(
      (Ref ref) => throw UnimplementedError(
        'appDirectoriesProvider must be overridden in productionOverrides or tests.',
      ),
    );

/// Provides device free storage bytes (`null` when unavailable).
final Provider<FreeSpaceSource> freeSpaceSourceProvider =
    Provider<FreeSpaceSource>((Ref ref) => const UnknownFreeSpace());

/// Provides DB-referenced page paths for orphan sweeping.
final Provider<ReferencedPathsSource> referencedPathsSourceProvider =
    Provider<ReferencedPathsSource>(
      (Ref ref) => const EmptyReferencedPathsSource(),
    );

/// Provides the encryption-ready [Vault] instance once directories resolve.
final FutureProvider<Vault> vaultProvider = FutureProvider<Vault>((
  Ref ref,
) async {
  final AppDirectories dirs = await ref.watch(appDirectoriesProvider.future);
  final FreeSpaceSource freeSpace = ref.watch(freeSpaceSourceProvider);
  return Vault(directories: dirs, freeSpaceSource: freeSpace);
});

/// Provides background temp cleanup, cache clearing, and orphan maintenance.
final FutureProvider<VaultMaintenance> vaultMaintenanceProvider =
    FutureProvider<VaultMaintenance>((Ref ref) async {
      final AppDirectories dirs = await ref.watch(appDirectoriesProvider.future);
      final Vault vault = await ref.watch(vaultProvider.future);
      final ReferencedPathsSource refs = ref.watch(
        referencedPathsSourceProvider,
      );
      return VaultMaintenance(
        directories: dirs,
        vault: vault,
        referencedPathsSource: refs,
      );
    });

/// Post-first-frame delay before running startup stale temp cleanup.
/// `null` disables startup maintenance (default in demo & widget tests).
final Provider<Duration?> startupTempCleanupDelayProvider = Provider<Duration?>(
  (Ref ref) => null,
);

/// Set to `true` by `demoOverrides()` so [DemoRootScope] suppresses startup
/// maintenance timers cleanly without duplicating [startupTempCleanupDelayProvider].
final Provider<bool> disableStartupMaintenanceProvider = Provider<bool>(
  (Ref ref) => false,
);
