import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_language.dart';
import '../domain/email_rules.dart';
import '../domain/pdf_defaults.dart';
import '../domain/settings_codec.dart';
import '../domain/settings_keys.dart';
import 'settings_coordinator.dart';
import 'settings_provider.dart';

/// Provider exposing saved email recipients (empty in production).
final Provider<SavedEmailsRepository> savedEmailsRepositoryProvider =
    Provider<SavedEmailsRepository>((Ref ref) {
      return const InMemorySavedEmailsRepository();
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

/// Manages default PDF export and page size settings.
class PdfDefaultsNotifier extends Notifier<PdfDefaults> {
  @override
  PdfDefaults build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodePdfDefaults();
  }

  void setPageSize(PdfDefaultPageSize pageSize) {
    state = state.copyWith(pageSize: pageSize);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.pdfPageSize,
          SettingsCodec.writeEnum(pageSize, SettingsCodec.pdfPageSizeToKey),
        );
  }

  void setOrientation(PdfDefaultOrientation orientation) {
    state = state.copyWith(orientation: orientation);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.pdfOrientation,
          SettingsCodec.writeEnum(
            orientation,
            SettingsCodec.pdfOrientationToKey,
          ),
        );
  }

  void setMargin(PdfDefaultMargin margin) {
    state = state.copyWith(margin: margin);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.pdfMargin,
          SettingsCodec.writeEnum(margin, SettingsCodec.pdfMarginToKey),
        );
  }

  void setQuality(PdfDefaultQuality quality) {
    state = state.copyWith(quality: quality);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.pdfQuality,
          SettingsCodec.writeEnum(quality, SettingsCodec.pdfQualityToKey),
        );
  }

  void setSearchableByDefault(bool value) {
    state = state.copyWith(searchableByDefault: value);
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.pdfSearchableByDefault,
          SettingsCodec.writeBool(value),
        );
  }

  void reset() {
    state = const PdfDefaults();
    ref.read(settingsCoordinatorProvider).scheduleBatch(<String, String>{
      SettingKeys.pdfPageSize: SettingsCodec.writeEnum(
        PdfDefaultPageSize.a4,
        SettingsCodec.pdfPageSizeToKey,
      ),
      SettingKeys.pdfOrientation: SettingsCodec.writeEnum(
        PdfDefaultOrientation.auto,
        SettingsCodec.pdfOrientationToKey,
      ),
      SettingKeys.pdfMargin: SettingsCodec.writeEnum(
        PdfDefaultMargin.small,
        SettingsCodec.pdfMarginToKey,
      ),
      SettingKeys.pdfQuality: SettingsCodec.writeEnum(
        PdfDefaultQuality.high,
        SettingsCodec.pdfQualityToKey,
      ),
      SettingKeys.pdfSearchableByDefault: SettingsCodec.writeBool(false),
    });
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
