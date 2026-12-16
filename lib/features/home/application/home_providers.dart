import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/in_memory_home_repository.dart';
import '../domain/home_repository.dart';

/// Available presentation modes for document collection on the Home screen.
enum HomeViewMode { list, grid }

/// Notifier managing the current [HomeRepository] instance (starts empty).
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

/// Provider exposing the current [HomeRepository].
final NotifierProvider<HomeRepositoryNotifier, HomeRepository>
homeRepositoryProvider =
    NotifierProvider<HomeRepositoryNotifier, HomeRepository>(
      HomeRepositoryNotifier.new,
    );

/// Notifier managing list vs grid layout toggle.
class HomeViewModeNotifier extends Notifier<HomeViewMode> {
  @override
  HomeViewMode build() => HomeViewMode.list;

  void toggle() {
    state = state == HomeViewMode.list ? HomeViewMode.grid : HomeViewMode.list;
  }

  void setMode(HomeViewMode mode) {
    state = mode;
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
