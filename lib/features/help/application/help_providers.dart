import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/faq_content.dart';
import '../domain/faq.dart';

abstract class FaqRepository {
  List<FaqItem> loadAll();
}

class MockFaqRepository implements FaqRepository {
  const MockFaqRepository();

  @override
  List<FaqItem> loadAll() => kFaqItems;
}

final faqRepositoryProvider = Provider<FaqRepository>((Ref ref) {
  return const MockFaqRepository();
});

class HelpSearchState {
  const HelpSearchState({this.query = '', this.category});

  final String query;
  final FaqCategory? category;

  HelpSearchState copyWith({
    String? query,
    FaqCategory? category,
    bool clearCategory = false,
  }) {
    return HelpSearchState(
      query: query ?? this.query,
      category: clearCategory ? null : (category ?? this.category),
    );
  }
}

class HelpSearchNotifier extends Notifier<HelpSearchState> {
  @override
  HelpSearchState build() => const HelpSearchState();

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void setCategory(FaqCategory? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(category: category);
    }
  }

  void reset() {
    state = const HelpSearchState();
  }
}

final helpSearchProvider =
    NotifierProvider<HelpSearchNotifier, HelpSearchState>(
      HelpSearchNotifier.new,
    );

final filteredFaqProvider = Provider<List<FaqItem>>((Ref ref) {
  final List<FaqItem> all = ref.watch(faqRepositoryProvider).loadAll();
  final HelpSearchState search = ref.watch(helpSearchProvider);
  return searchFaq(all, search.query, category: search.category);
});
