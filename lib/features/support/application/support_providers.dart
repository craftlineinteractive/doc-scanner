import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_version_info.dart';
import '../domain/feedback_rules.dart';

/// Interface for launching an email composer; replaced by `url_launcher` in Phase 2.
abstract class FeedbackSender {
  Future<void> send(Uri mailtoUri);
}

class MockFeedbackSender implements FeedbackSender {
  const MockFeedbackSender();

  @override
  Future<void> send(Uri mailtoUri) async {
    // UI-only: URI is never logged, persisted, or sent over the network.
  }
}

/// Interface for reading device diagnostics; replaced by `device_info_plus` in Phase 2.
abstract class DeviceInfoSource {
  DiagnosticsInfo read();
}

class MockDeviceInfoSource implements DeviceInfoSource {
  const MockDeviceInfoSource(this._version);

  final AppVersionInfo _version;

  @override
  DiagnosticsInfo read() {
    return DiagnosticsInfo(
      appVersion: _version.versionName,
      build: _version.buildNumber,
      androidVersion: '16',
      deviceModel: 'Pixel 6 Pro',
      languageCode: 'en',
    );
  }
}

final feedbackSenderProvider = Provider<FeedbackSender>((Ref ref) {
  return const MockFeedbackSender();
});

final deviceInfoSourceProvider = Provider<DeviceInfoSource>((Ref ref) {
  return MockDeviceInfoSource(ref.watch(appVersionProvider));
});

final deviceInfoProvider = Provider<DiagnosticsInfo>((Ref ref) {
  return ref.watch(deviceInfoSourceProvider).read();
});

class FeedbackDraftState {
  const FeedbackDraftState({
    this.type = FeedbackType.problem,
    this.message = '',
    this.email = '',
    this.includeDiagnostics = true,
  });

  final FeedbackType type;
  final String message;
  final String email;
  final bool includeDiagnostics;

  FeedbackDraftState copyWith({
    FeedbackType? type,
    String? message,
    String? email,
    bool? includeDiagnostics,
  }) {
    return FeedbackDraftState(
      type: type ?? this.type,
      message: message ?? this.message,
      email: email ?? this.email,
      includeDiagnostics: includeDiagnostics ?? this.includeDiagnostics,
    );
  }
}

class FeedbackDraftNotifier extends Notifier<FeedbackDraftState> {
  @override
  FeedbackDraftState build() => const FeedbackDraftState();

  void setType(FeedbackType type) => state = state.copyWith(type: type);
  void setMessage(String message) => state = state.copyWith(message: message);
  void setEmail(String email) => state = state.copyWith(email: email);
  void setIncludeDiagnostics(bool include) =>
      state = state.copyWith(includeDiagnostics: include);

  void reset() => state = const FeedbackDraftState();
}

final feedbackDraftProvider =
    NotifierProvider<FeedbackDraftNotifier, FeedbackDraftState>(
      FeedbackDraftNotifier.new,
    );
