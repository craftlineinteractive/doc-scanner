import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../../system_states/application/network_providers.dart';
import '../../system_states/domain/wifi_only_rule.dart';
import '../data/mock_ocr_language_repository.dart';
import '../domain/language_rules.dart';
import '../domain/ocr_language.dart';
import '../domain/ocr_language_repository.dart';

/// Result returned when attempting to start a language download.
enum DownloadAttemptResult {
  started,
  needsMobileDataConfirm,
  offline,
  notApplicable,
}

/// Dependency provider for [OcrLanguageRepository].
final Provider<OcrLanguageRepository> ocrLanguageRepositoryProvider =
    Provider<OcrLanguageRepository>((_) => const MockOcrLanguageRepository());

/// Optional step-duration override (tests override to near-zero).
final Provider<Duration?> ocrDownloadStepDurationProvider = Provider<Duration?>(
  (_) => null,
);

/// Notifier holding the active default OCR language code (`'en'` by default).
class OcrDefaultLanguageNotifier extends Notifier<String> {
  @override
  String build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeOcrDefaultLanguage();
  }

  void setCode(String code) {
    state = code;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.ocrDefaultLanguage,
          code,
        );
  }
}

/// Shared default OCR language code provider across Camera, OCR Result & Settings.
final NotifierProvider<OcrDefaultLanguageNotifier, String>
ocrDefaultLanguageProvider =
    NotifierProvider<OcrDefaultLanguageNotifier, String>(
      OcrDefaultLanguageNotifier.new,
    );

/// Notifier for the "Download over Wi-Fi only" preference (default true).
class LanguageDownloadSettingsNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(settingsHydrationTickProvider);
    return ref.watch(settingsCoordinatorProvider).decodeLanguageWifiOnly();
  }

  void setWifiOnly(bool value) {
    state = value;
    ref.read(settingsCoordinatorProvider).scheduleWrite(
          SettingKeys.ocrWifiOnlyDownloads,
          SettingsCodec.writeBool(value),
        );
  }

  void toggleWifiOnly() => setWifiOnly(!state);
}

final NotifierProvider<LanguageDownloadSettingsNotifier, bool>
languageDownloadSettingsProvider =
    NotifierProvider<LanguageDownloadSettingsNotifier, bool>(
      LanguageDownloadSettingsNotifier.new,
    );

/// Manages the simulated OCR language catalog, concurrent downloads,
/// cancellations, retries, updates, and deletions.
class OcrLanguagesController extends Notifier<List<OcrLanguage>> {
  final Map<String, Timer> _timers = <String, Timer>{};
  String? _forcedFailCode;

  @override
  List<OcrLanguage> build() {
    ref.onDispose(_cancelAllTimers);
    return ref.read(ocrLanguageRepositoryProvider).initialCatalog();
  }

  void _cancelAllTimers() {
    for (final Timer timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _cancelTimerFor(String code) {
    _timers.remove(code)?.cancel();
  }

  /// Configures a single language code to simulate a mid-download failure.
  void setForcedFailCode(String? code) {
    _forcedFailCode = code;
  }

  /// Freezes catalog state for static gallery screenshots without active timers.
  void freezeState(List<OcrLanguage> frozen) {
    _cancelAllTimers();
    state = List<OcrLanguage>.unmodifiable(frozen);
  }

  OcrLanguage? _find(String code) {
    for (final OcrLanguage lang in state) {
      if (lang.code == code) return lang;
    }
    return null;
  }

  void _replace(OcrLanguage updated) {
    state = <OcrLanguage>[
      for (final OcrLanguage lang in state)
        if (lang.code == updated.code) updated else lang,
    ];
  }

  /// Starts a simulated download for [code], supporting multiple concurrent downloads.
  DownloadAttemptResult download(String code, {bool bypassWifiOnly = false}) {
    final OcrLanguage? lang = _find(code);
    if (lang == null || lang.status == LanguageStatus.downloading) {
      return DownloadAttemptResult.notApplicable;
    }

    final NetworkUse use = decideNetworkUse(
      wifiOnly: ref.read(languageDownloadSettingsProvider) && !bypassWifiOnly,
      network: ref.read(networkStateProvider),
    );
    if (use == NetworkUse.offline) return DownloadAttemptResult.offline;
    if (use == NetworkUse.askFirst) {
      return DownloadAttemptResult.needsMobileDataConfirm;
    }

    _cancelTimerFor(code);
    int step = 1;
    const int totalSteps = 10;
    final Duration tick =
        ref.read(ocrDownloadStepDurationProvider) ??
        const Duration(milliseconds: 250);

    _replace(
      lang.copyWith(
        status: LanguageStatus.downloading,
        downloadProgress: step / totalSteps,
      ),
    );

    _timers[code] = Timer.periodic(tick, (Timer timer) {
      final OcrLanguage? current = _find(code);
      if (current == null || current.status != LanguageStatus.downloading) {
        timer.cancel();
        _timers.remove(code);
        return;
      }

      if (_forcedFailCode == code && step >= 6) {
        timer.cancel();
        _timers.remove(code);
        _replace(
          current.copyWith(
            status: LanguageStatus.failed,
            downloadProgress: 0.0,
          ),
        );
        return;
      }

      if (step >= totalSteps) {
        timer.cancel();
        _timers.remove(code);
        ref.read(ocrLanguageRepositoryProvider).downloadLanguage(code);
        _replace(
          current.copyWith(
            status: LanguageStatus.downloaded,
            downloadProgress: 1.0,
          ),
        );
        return;
      }

      step += 1;
      _replace(
        current.copyWith(
          status: LanguageStatus.downloading,
          downloadProgress: step / totalSteps,
        ),
      );
    });

    return DownloadAttemptResult.started;
  }

  /// Cancels an active download and returns the language to [LanguageStatus.notDownloaded].
  void cancel(String code) {
    _cancelTimerFor(code);
    final OcrLanguage? lang = _find(code);
    if (lang == null) return;
    _replace(
      lang.copyWith(
        status: LanguageStatus.notDownloaded,
        downloadProgress: 0.0,
      ),
    );
  }

  /// Retries a failed download, clearing any debug failure flag for [code].
  DownloadAttemptResult retry(String code, {bool bypassWifiOnly = false}) {
    if (_forcedFailCode == code) {
      _forcedFailCode = null;
    }
    return download(code, bypassWifiOnly: bypassWifiOnly);
  }

  /// Starts updating a language marked [LanguageStatus.updateAvailable].
  DownloadAttemptResult update(String code, {bool bypassWifiOnly = false}) {
    final OcrLanguage? lang = _find(code);
    if (lang == null || lang.status != LanguageStatus.updateAvailable) {
      return DownloadAttemptResult.notApplicable;
    }
    return download(code, bypassWifiOnly: bypassWifiOnly);
  }

  /// Deletes a downloaded non-bundled, non-default language.
  bool delete(String code) {
    final OcrLanguage? lang = _find(code);
    if (lang == null) return false;
    final String defaultCode = ref.read(ocrDefaultLanguageProvider);
    if (!LanguageRules.canDelete(lang, defaultCode)) return false;

    _cancelTimerFor(code);
    ref.read(ocrLanguageRepositoryProvider).deleteLanguage(code);
    _replace(
      lang.copyWith(
        status: LanguageStatus.notDownloaded,
        downloadProgress: 0.0,
      ),
    );
    return true;
  }

  /// Sets [code] as the active default OCR language if it is downloaded.
  bool setDefault(String code) {
    final OcrLanguage? lang = _find(code);
    if (lang == null || !LanguageRules.isDownloaded(lang)) return false;
    ref.read(ocrDefaultLanguageProvider.notifier).setCode(code);
    return true;
  }
}

/// Provider exposing the live OCR language pack list.
final NotifierProvider<OcrLanguagesController, List<OcrLanguage>>
ocrLanguagesProvider =
    NotifierProvider<OcrLanguagesController, List<OcrLanguage>>(
      OcrLanguagesController.new,
    );

/// Convenience selector returning the active default [OcrLanguage].
final Provider<OcrLanguage> selectedOcrLanguageProvider = Provider<OcrLanguage>(
  (Ref ref) {
    final String code = ref.watch(ocrDefaultLanguageProvider);
    final List<OcrLanguage> list = ref.watch(ocrLanguagesProvider);
    return list.firstWhere(
      (OcrLanguage l) => l.code == code,
      orElse: () => list.first,
    );
  },
);
