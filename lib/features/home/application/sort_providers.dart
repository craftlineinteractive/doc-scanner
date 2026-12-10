import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/sort_option.dart';

/// Notifier holding the active sort option for a collection.
class SortOptionNotifier extends Notifier<SortOption> {
  @override
  SortOption build() => SortOption.dateNewest;

  void setSort(SortOption option) {
    state = option;
  }
}

/// Active sort option for the Home root document list.
final NotifierProvider<SortOptionNotifier, SortOption> homeSortProvider =
    NotifierProvider<SortOptionNotifier, SortOption>(SortOptionNotifier.new);

/// Active sort option for the Folder Detail document list.
final NotifierProvider<SortOptionNotifier, SortOption> folderSortProvider =
    NotifierProvider<SortOptionNotifier, SortOption>(SortOptionNotifier.new);
