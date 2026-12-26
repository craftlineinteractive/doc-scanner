import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/scan_document.dart';
import '../../../core/utils/clock_provider.dart';
import '../../../core/utils/serial_write_queue.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../../tags/application/tags_store.dart';
import '../../trash/application/trash_providers.dart';
import '../data/in_memory_home_repository.dart';
import '../data/in_memory_library_repository.dart';
import '../domain/home_repository.dart';
import '../domain/library_repository.dart';

/// Available presentation modes for document collection on the Home screen.
enum HomeViewMode { list, grid }

/// Notifier managing the current [HomeRepository] seed source (starts empty).
class HomeRepositoryNotifier extends Notifier<HomeRepository> {
  @override
  HomeRepository build() => const InMemoryHomeRepository();

  void setRepository(HomeRepository repository) {
    state = repository;
  }
}

/// Notifier returning an empty repository for explicit empty-state previews.
class EmptyHomeRepositoryNotifier extends HomeRepositoryNotifier {
  @override
  HomeRepository build() => const InMemoryHomeRepository();
}

/// Provider exposing the seed [HomeRepository] for in-memory/demo mode.
final NotifierProvider<HomeRepositoryNotifier, HomeRepository>
homeRepositoryProvider =
    NotifierProvider<HomeRepositoryNotifier, HomeRepository>(
      HomeRepositoryNotifier.new,
    );

/// Flag overridden to `true` when demo fixtures are active so `lib/features/`
/// never imports `lib/dev/`.
final Provider<bool> libraryUseDemoModeProvider = Provider<bool>(
  (Ref ref) => false,
);

/// Clock used for library timestamps and relative date labels: pinned to
/// [ScanDocument.mockToday] when demo fixtures are active, and delegates to
/// [clockProvider] in production / empty app.
final Provider<AppClock> libraryClockProvider = Provider<AppClock>((Ref ref) {
  if (ref.watch(libraryUseDemoModeProvider)) {
    return () => ScanDocument.mockToday;
  }
  return ref.watch(clockProvider);
});

/// Production-only database-backed [LibraryRepository], registered exclusively in
/// `productionOverrides`. Always `null` in un-overridden tests unless injected.
final Provider<LibraryRepository?> productionLibraryRepositoryProvider =
    Provider<LibraryRepository?>((Ref ref) => null);

/// Shared FIFO write queue serializing library, tags, trash & purge writes.
final Provider<SerialWriteQueue> libraryWriteQueueProvider =
    Provider<SerialWriteQueue>((Ref ref) => SerialWriteQueue());

/// Dev-only toggleable per-file delay for heavy duplicate/merge ops (`G3`).
class LibraryOpsPerFileDelayNotifier extends Notifier<Duration> {
  @override
  Duration build() => Duration.zero;

  void setDelay(Duration delay) => state = delay;
}

final NotifierProvider<LibraryOpsPerFileDelayNotifier, Duration>
libraryOpsPerFileDelayProvider =
    NotifierProvider<LibraryOpsPerFileDelayNotifier, Duration>(
      LibraryOpsPerFileDelayNotifier.new,
    );

/// Active [LibraryRepository] selected cleanly without duplicate overrides:
/// uses [InMemoryLibraryRepository] when demo fixtures are active or when no
/// production DB repository is registered, otherwise uses production DB repo.
final Provider<LibraryRepository> libraryRepositoryProvider =
    Provider<LibraryRepository>((Ref ref) {
      final bool isDemo = ref.watch(libraryUseDemoModeProvider);
      final LibraryRepository? prodRepo = ref.watch(
        productionLibraryRepositoryProvider,
      );
      if (!isDemo && prodRepo != null) {
        return prodRepo;
      }
      final HomeRepository seedRepo = ref.watch(homeRepositoryProvider);
      final Map<String, Set<String>> seedTags = ref
          .watch(tagsRepositoryProvider)
          .loadInitialDocTags();
      final InMemoryLibraryRepository inMem = InMemoryLibraryRepository(
        homeRepository: seedRepo,
        initialDocTags: seedTags,
        clock: ref.watch(libraryClockProvider),
        onAddTrashItems: (items) =>
            ref.read(trashProvider.notifier).addItems(items),
        onRemoveTrashItems: (Set<String> ids) =>
            ref.read(trashProvider.notifier).removeByIds(ids),
      );
      ref.onDispose(() {
        inMem.dispose();
      });
      return inMem;
    });

/// Factory returning an empty in-memory [LibraryRepository] for `/home/empty`.
LibraryRepository buildEmptyLibraryRepository(Ref ref) {
  final InMemoryLibraryRepository repo = InMemoryLibraryRepository(
    homeRepository: const InMemoryHomeRepository(),
    clock: ref.watch(libraryClockProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
}

/// Queue of pending async library failures consumed once by the app-level
/// snackbar host (FIFO order, zero duplicates across stacked routes).
class LibraryFailureQueueNotifier extends Notifier<List<AppFailure>> {
  @override
  List<AppFailure> build() => const <AppFailure>[];

  void enqueue(AppFailure failure) {
    state = <AppFailure>[...state, failure];
  }

  /// Removes and returns the oldest queued failure, or `null` when empty.
  AppFailure? consumeNext() {
    if (state.isEmpty) return null;
    final AppFailure next = state.first;
    state = state.sublist(1);
    return next;
  }
}

final NotifierProvider<LibraryFailureQueueNotifier, List<AppFailure>>
libraryFailureQueueProvider =
    NotifierProvider<LibraryFailureQueueNotifier, List<AppFailure>>(
      LibraryFailureQueueNotifier.new,
    );

/// Scheduler callback used to coalesce bursts of watch stream updates.
/// Returns a cancel handle invoked on [ref.onDispose].
typedef WatchCoalesceScheduler = void Function() Function(void Function() flush);

/// Injectable coalescing scheduler (`Duration.zero` timer by default; tests may
/// override with microtask/sync coalescing so no timers remain pending).
final Provider<WatchCoalesceScheduler> libraryCoalesceSchedulerProvider =
    Provider<WatchCoalesceScheduler>((Ref ref) {
      return (void Function() flush) {
        final Timer timer = Timer(Duration.zero, flush);
        return timer.cancel;
      };
    });

/// Notifier managing list vs grid layout toggle.
class HomeViewModeNotifier extends Notifier<HomeViewMode> {
  @override
  HomeViewMode build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeHomeViewMode();
  }

  void toggle() {
    setMode(
      state == HomeViewMode.list ? HomeViewMode.grid : HomeViewMode.list,
    );
  }

  void setMode(HomeViewMode mode) {
    state = mode;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.homeViewMode,
          SettingsCodec.writeEnum(mode, SettingsUiCodec.homeViewModeToKey),
        );
  }
}

/// Notifier defaulting to grid mode.
class GridHomeViewModeNotifier extends HomeViewModeNotifier {
  @override
  HomeViewMode build() => HomeViewMode.grid;
}

/// Provider exposing the current [HomeViewMode].
final NotifierProvider<HomeViewModeNotifier, HomeViewMode>
homeViewModeProvider = NotifierProvider<HomeViewModeNotifier, HomeViewMode>(
  HomeViewModeNotifier.new,
);
