import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_language.dart';
import '../domain/email_rules.dart';
import '../domain/pdf_defaults.dart';
import 'settings_provider.dart';

/// Mock repository seeding default saved email recipients.
class MockSavedEmailsRepository implements SavedEmailsRepository {
  const MockSavedEmailsRepository();

  @override
  List<SavedEmail> loadInitial() => const <SavedEmail>[
    SavedEmail(
      id: 'email_1',
      address: 'accounts@example.com',
      isDefault: true,
    ),
    SavedEmail(id: 'email_2', address: 'me@example.com', isDefault: false),
  ];
}

final Provider<SavedEmailsRepository> savedEmailsRepositoryProvider =
    Provider<SavedEmailsRepository>((Ref ref) {
      return const MockSavedEmailsRepository();
    });

/// Manages saved "Send to Email" recipient addresses in memory.
class SavedEmailsNotifier extends Notifier<List<SavedEmail>> {
  int _nextSeq = 10;

  @override
  List<SavedEmail> build() =>
      ref.watch(savedEmailsRepositoryProvider).loadInitial();

  String? add(String raw) {
    final SavedEmailsMutationResult res = addSavedEmail(
      state,
      raw,
      'email_${_nextSeq++}',
    );
    if (!res.isValid) return res.error;
    state = res.items!;
    return null;
  }

  void delete(String id) {
    state = deleteSavedEmail(state, id);
  }

  void makeDefault(String id) {
    state = makeDefaultSavedEmail(state, id);
  }

  void restore(List<SavedEmail> snapshot) {
    state = snapshot;
  }

  void reset() {
    state = ref.read(savedEmailsRepositoryProvider).loadInitial();
  }
}

final NotifierProvider<SavedEmailsNotifier, List<SavedEmail>>
savedEmailsProvider = NotifierProvider<SavedEmailsNotifier, List<SavedEmail>>(
  SavedEmailsNotifier.new,
);

/// Manages default PDF export and page size settings in memory.
class PdfDefaultsNotifier extends Notifier<PdfDefaults> {
  @override
  PdfDefaults build() => const PdfDefaults();

  void setPageSize(PdfDefaultPageSize pageSize) {
    state = state.copyWith(pageSize: pageSize);
  }

  void setOrientation(PdfDefaultOrientation orientation) {
    state = state.copyWith(orientation: orientation);
  }

  void setMargin(PdfDefaultMargin margin) {
    state = state.copyWith(margin: margin);
  }

  void setQuality(PdfDefaultQuality quality) {
    state = state.copyWith(quality: quality);
  }

  void setSearchableByDefault(bool value) {
    state = state.copyWith(searchableByDefault: value);
  }

  void reset() {
    state = const PdfDefaults();
  }
}

final NotifierProvider<PdfDefaultsNotifier, PdfDefaults> pdfDefaultsProvider =
    NotifierProvider<PdfDefaultsNotifier, PdfDefaults>(
      PdfDefaultsNotifier.new,
    );

/// Manages selected app language, synced with [settingsProvider.appLanguage].
class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() {
    final String label = ref.watch(
      settingsProvider.select((s) => s.appLanguage),
    );
    return kAppLanguages.firstWhere(
      (AppLanguage lang) =>
          lang.englishName == label || lang.code == label,
      orElse: () => kAppLanguages.first,
    );
  }

  void select(AppLanguage language) {
    state = language;
    ref.read(settingsProvider.notifier).setAppLanguage(language.englishName);
  }

  void reset() {
    state = kAppLanguages.first;
    ref
        .read(settingsProvider.notifier)
        .setAppLanguage(kAppLanguages.first.englishName);
  }
}

final NotifierProvider<AppLanguageNotifier, AppLanguage> appLanguageProvider =
    NotifierProvider<AppLanguageNotifier, AppLanguage>(
      AppLanguageNotifier.new,
    );
