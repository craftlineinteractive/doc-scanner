import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/settings_sub_providers.dart';
import '../../settings/domain/pdf_defaults.dart';
import '../domain/export_format.dart';
import '../domain/export_job.dart';
import '../domain/export_options.dart';
import '../domain/file_name_validator.dart';

/// Default export document context (overridden in demo/gallery mode).
final Provider<ExportDocumentContext> exportDefaultContextProvider =
    Provider<ExportDocumentContext>(
      (Ref ref) => const ExportDocumentContext(),
    );

/// Default export file name (overridden in demo/gallery mode).
final Provider<String> exportDefaultFileNameProvider = Provider<String>(
  (Ref ref) => 'Document',
);

/// Default export preview result when opening success screen standalone.
final Provider<ExportResult> exportPreviewResultProvider = Provider<ExportResult>(
  (Ref ref) => const ExportResult(
    fileName: 'Document.pdf',
    sizeLabel: '1.0 MB',
    pageCount: 1,
    format: ExportFormat.pdf,
    destination: ExportDestination.device,
  ),
);

/// Mock subscription flag (free plan by default; overridden in gallery & tests).
class IsPremiumNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setPremium(bool value) => state = value;
}

/// Convenience override notifier enabling mock premium access.
class PremiumUnlockedNotifier extends IsPremiumNotifier {
  @override
  bool build() => true;
}

/// Provider exposing whether mock premium features (Word export, PDF password) are unlocked.
final NotifierProvider<IsPremiumNotifier, bool> isPremiumProvider =
    NotifierProvider<IsPremiumNotifier, bool>(IsPremiumNotifier.new);

/// Document metadata passed to the export sheet.
class ExportDocumentContext {
  const ExportDocumentContext({
    this.title = 'Document',
    this.pageCount = 1,
    this.ids = const <String>[],
  });

  /// Documents whose pages are exported, in this order.
  final List<String> ids;

  final String title;
  final int pageCount;

  String get pagesLabel => pageCount == 1 ? '1 page' : '$pageCount pages';
}

/// Combined draft state holding target document context and active options.
class ExportDraftState {
  const ExportDraftState({
    this.document = const ExportDocumentContext(),
    this.options = const ExportOptions(),
  });

  final ExportDocumentContext document;
  final ExportOptions options;

  bool get isFileNameValid =>
      FileNameValidator.validate(options.fileName).isValid;

  bool get needsPassword =>
      options.format == ExportFormat.pdf &&
      options.passwordEnabled &&
      (options.password == null || options.password!.isEmpty);

  bool get canSubmit => isFileNameValid && !needsPassword;

  ExportDraftState copyWith({
    ExportDocumentContext? document,
    ExportOptions? options,
  }) {
    return ExportDraftState(
      document: document ?? this.document,
      options: options ?? this.options,
    );
  }
}

/// Manages user-edited export configuration before starting an export job.
class ExportOptionsNotifier extends Notifier<ExportDraftState> {
  @override
  ExportDraftState build() {
    final PdfDefaults defaults = ref.read(pdfDefaultsProvider);
    final ExportDocumentContext doc = ref.watch(exportDefaultContextProvider);
    final String defaultFileName = ref.watch(exportDefaultFileNameProvider);
    return ExportDraftState(
      document: doc,
      options: _optionsFromDefaults(
        defaults,
        fileName: defaultFileName,
      ),
    );
  }

  ExportOptions _optionsFromDefaults(
    PdfDefaults defaults, {
    ExportFormat? format,
    ExportQuality? quality,
    bool? passwordEnabled,
    String fileName = '',
  }) {
    return ExportOptions(
      format: format ?? ExportFormat.pdf,
      pageSize: _mapPageSize(defaults.pageSize),
      quality: quality ?? _mapQuality(defaults.quality),
      orientation: _mapOrientation(defaults.orientation),
      margin: _mapMargin(defaults.margin),
      searchablePdf: defaults.searchableByDefault,
      passwordEnabled: passwordEnabled ?? false,
      fileName: fileName,
    );
  }

  static ExportPageSize _mapPageSize(PdfDefaultPageSize s) {
    switch (s) {
      case PdfDefaultPageSize.a4:
        return ExportPageSize.a4;
      case PdfDefaultPageSize.letter:
        return ExportPageSize.letter;
      case PdfDefaultPageSize.legal:
        return ExportPageSize.legal;
      case PdfDefaultPageSize.original:
        return ExportPageSize.original;
    }
  }

  static ExportQuality _mapQuality(PdfDefaultQuality q) {
    switch (q) {
      case PdfDefaultQuality.low:
        return ExportQuality.low;
      case PdfDefaultQuality.medium:
        return ExportQuality.medium;
      case PdfDefaultQuality.high:
        return ExportQuality.high;
    }
  }

  static ExportOrientation _mapOrientation(PdfDefaultOrientation o) {
    switch (o) {
      case PdfDefaultOrientation.auto:
        return ExportOrientation.auto;
      case PdfDefaultOrientation.portrait:
        return ExportOrientation.portrait;
      case PdfDefaultOrientation.landscape:
        return ExportOrientation.landscape;
    }
  }

  static ExportMargin _mapMargin(PdfDefaultMargin m) {
    switch (m) {
      case PdfDefaultMargin.none:
        return ExportMargin.none;
      case PdfDefaultMargin.small:
        return ExportMargin.small;
      case PdfDefaultMargin.large:
        return ExportMargin.large;
    }
  }

  /// The saved PDF settings with full picture quality, for printing and the
  /// gallery.
  ExportOptions defaultsFor(ExportFormat format, String title) =>
      _optionsFromDefaults(
        ref.read(pdfDefaultsProvider),
        format: format,
        fileName: FileNameValidator.sanitizeInitial(title),
      ).copyWith(imageQuality: 95);

  void configure({
    List<String> ids = const <String>[],
    String? title,
    int? pageCount,
    ExportFormat? format,
    ExportQuality? quality,
    bool? passwordEnabled,
    String? fileName,
  }) {
    final PdfDefaults defaults = ref.read(pdfDefaultsProvider);
    final ExportDocumentContext fallbackDoc = ref.read(
      exportDefaultContextProvider,
    );
    final ExportDocumentContext nextDoc = ExportDocumentContext(
      ids: ids,
      title: title ?? fallbackDoc.title,
      pageCount: pageCount ?? fallbackDoc.pageCount,
    );
    final String nextFileName =
        fileName ?? FileNameValidator.sanitizeInitial(nextDoc.title);
    state = ExportDraftState(
      document: nextDoc,
      options: _optionsFromDefaults(
        defaults,
        format: format,
        quality: quality,
        passwordEnabled: passwordEnabled,
        fileName: nextFileName,
      ),
    );
  }

  void setFormat(ExportFormat format) {
    state = state.copyWith(options: state.options.copyWith(format: format));
  }

  void setPageSize(ExportPageSize size) {
    state = state.copyWith(options: state.options.copyWith(pageSize: size));
  }

  void setQuality(ExportQuality quality) {
    state = state.copyWith(options: state.options.copyWith(quality: quality));
  }

  void setOrientation(ExportOrientation orientation) {
    state = state.copyWith(
      options: state.options.copyWith(orientation: orientation),
    );
  }

  void setMargin(ExportMargin margin) {
    state = state.copyWith(options: state.options.copyWith(margin: margin));
  }

  void setImageResolution(ExportResolution resolution) {
    state = state.copyWith(
      options: state.options.copyWith(imageResolution: resolution),
    );
  }

  void setImageQuality(int quality) {
    state = state.copyWith(
      options: state.options.copyWith(imageQuality: quality.clamp(10, 100)),
    );
  }

  void setMergePagesIntoLongImage(bool merge) {
    state = state.copyWith(
      options: state.options.copyWith(mergePagesIntoLongImage: merge),
    );
  }

  void setPasswordEnabled(bool enabled) {
    state = state.copyWith(
      options: state.options.copyWith(
        passwordEnabled: enabled,
        clearPassword: !enabled,
      ),
    );
  }

  void setPassword(String password) {
    state = state.copyWith(
      options: state.options.copyWith(
        passwordEnabled: true,
        password: password,
      ),
    );
  }

  void setSearchablePdf(bool enabled) {
    state = state.copyWith(
      options: state.options.copyWith(searchablePdf: enabled),
    );
  }

  void setIncludePageSeparators(bool enabled) {
    state = state.copyWith(
      options: state.options.copyWith(includePageSeparators: enabled),
    );
  }

  void setFileName(String name) {
    state = state.copyWith(options: state.options.copyWith(fileName: name));
  }
}

/// Primary provider for active export draft configuration.
final NotifierProvider<ExportOptionsNotifier, ExportDraftState>
exportOptionsProvider =
    NotifierProvider<ExportOptionsNotifier, ExportDraftState>(
      ExportOptionsNotifier.new,
    );
