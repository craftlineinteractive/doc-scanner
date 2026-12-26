import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/config/app_version_info.dart';
import '../core/logging/app_logger.dart';
import '../core/widgets/brand/app_logo.dart';
import '../core/widgets/feedback/app_error_view.dart';
import 'bootstrap_settings.dart';

bool _interLicenseRegistered = false;

const List<String> _kBundledInterAssets = <String>[
  'assets/google_fonts/Inter-Regular.ttf',
  'assets/google_fonts/Inter-Medium.ttf',
  'assets/google_fonts/Inter-SemiBold.ttf',
  'assets/google_fonts/Inter-Bold.ttf',
  'assets/google_fonts/OFL.txt',
];

/// Runtime environment selected at application startup.
enum AppEnvironment { dev, prod }

/// Output of the application startup bootstrap sequence.
class AppBootstrapResult {
  const AppBootstrapResult({
    required this.env,
    required this.versionInfo,
    required this.startupMillis,
    this.warnings = const <String>[],
    this.bootSettings = const BootSettings(),
  });

  final AppEnvironment env;
  final AppVersionInfo versionInfo;
  final int startupMillis;
  final List<String> warnings;
  final BootSettings bootSettings;

  /// Same launch facts with freshly read [bootSettings] (debug demo switch).
  AppBootstrapResult withBootSettings(BootSettings bootSettings) =>
      AppBootstrapResult(
        env: env,
        versionInfo: versionInfo,
        startupMillis: startupMillis,
        warnings: warnings,
        bootSettings: bootSettings,
      );
}

typedef BootstrapVersionLoader = Future<AppVersionInfo> Function();
typedef BootstrapStep = Future<void> Function();

/// Initializes platform bindings, global error hooks, logging, package metadata,
/// and font setup before [runApp].
///
/// Error hooks are installed right after binding init and chain any previous
/// handlers. Every step that can hang is bounded by [stepTimeout].
Future<AppBootstrapResult> bootstrap(
  AppEnvironment env, {
  bool installErrorHooks = true,
  BootstrapStep? errorHooksSetup,
  BootstrapStep? loggerSetup,
  BootstrapVersionLoader? versionLoader,
  BootstrapStep? fontSetup,
  BootstrapStep? logoSetup,
  BootstrapSettingsLoader? settingsLoader,
  Duration stepTimeout = const Duration(seconds: 2),
  Duration settingsTimeout = kBootSettingsTimeout,
  void Function(String warning)? onWarning,
}) async {
  final Stopwatch stopwatch = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();

  final bool releaseMode = env == AppEnvironment.prod || kReleaseMode;
  AppLogger.instance.configure(isReleaseMode: releaseMode);

  // Install global error hooks immediately after binding initialization,
  // before any other bootstrap step runs.
  if (releaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails _) =>
        const ReleaseErrorFallback();
  }
  if (installErrorHooks) {
    _installDefaultErrorHooks(releaseMode: releaseMode);
  }

  final List<String> warnings = <String>[];
  void recordWarning(String step, Object error) {
    final String msg = '$step failed (${error.runtimeType}); using fallback.';
    warnings.add(msg);
    onWarning?.call(msg);
    AppLogger.instance.w(msg, <String, Object?>{'step': step});
  }

  Future<void> runStep(String name, BootstrapStep? step) async {
    if (step == null) return;
    try {
      await step().timeout(stepTimeout);
    } catch (error) {
      recordWarning(name, error);
    }
  }

  // Runs beside the other steps; the splash needs it in its first frame.
  final Future<void> logoReady = runStep('logo', logoSetup ?? warmUpAppLogo);

  await runStep('errorHooks', errorHooksSetup);
  await runStep('logger', loggerSetup);

  AppVersionInfo versionInfo = AppVersionInfo.fallback();
  final BootstrapVersionLoader resolvedVersionLoader =
      versionLoader ?? loadPlatformAppVersion;
  try {
    versionInfo = await resolvedVersionLoader().timeout(stepTimeout);
  } catch (error) {
    recordWarning('packageInfo', error);
    versionInfo = AppVersionInfo.fallback();
  }

  await runStep(
    'fonts',
    fontSetup ?? () => _configureBundledFonts(releaseMode: releaseMode),
  );

  final BootSettings bootSettings = settingsLoader == null
      ? const BootSettings()
      : await readBootSettings(
          settingsLoader,
          timeout: settingsTimeout,
          onError: (Object error) => recordWarning('bootSettings', error),
        );
  await logoReady;
  stopwatch.stop();

  return AppBootstrapResult(
    env: env,
    versionInfo: versionInfo,
    startupMillis: stopwatch.elapsedMilliseconds,
    warnings: List<String>.unmodifiable(warnings),
    bootSettings: bootSettings,
  );
}

Future<void> _configureBundledFonts({required bool releaseMode}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  if (!_interLicenseRegistered) {
    _interLicenseRegistered = true;
    LicenseRegistry.addLicense(() async* {
      final String license = await rootBundle.loadString(
        'assets/google_fonts/OFL.txt',
      );
      yield LicenseEntryWithLineBreaks(<String>['google_fonts'], license);
    });
  }
  // Verify bundled assets strictly in debug; never preload fonts in release.
  if (!releaseMode) {
    for (final String assetPath in _kBundledInterAssets) {
      try {
        await rootBundle.load(assetPath);
      } catch (error) {
        AppLogger.instance.e(
          'Missing bundled font asset: $assetPath',
          <String, Object?>{'errorType': error.runtimeType.toString()},
        );
      }
    }
  }
}

void _installDefaultErrorHooks({required bool releaseMode}) {
  final FlutterExceptionHandler? prevFlutterOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.instance.e(
      'Flutter error: ${details.exceptionAsString()}',
      <String, Object?>{'library': details.library ?? 'unknown'},
    );
    if (!releaseMode) {
      FlutterError.presentError(details);
    }
    if (prevFlutterOnError != null &&
        prevFlutterOnError != FlutterError.presentError) {
      prevFlutterOnError(details);
    }
  };

  final bool Function(Object, StackTrace)? prevPlatformOnError =
      PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    AppLogger.instance.e(
      'Unhandled platform error: $error',
      <String, Object?>{'type': error.runtimeType.toString()},
    );
    final bool? handled = prevPlatformOnError?.call(error, stack);
    return handled ?? true;
  };
}

/// Runs [bootstrap] before mounting [onReady] and shows [BootstrapFallbackApp]
/// if an unexpected fatal error escapes [bootstrap].
Future<void> launchWithBootstrap({
  required AppEnvironment env,
  required Widget Function(AppBootstrapResult result) onReady,
  Future<AppBootstrapResult> Function(AppEnvironment env)? runner,
  BootstrapSettingsLoader? settingsLoader,
}) async {
  final Future<AppBootstrapResult> Function(AppEnvironment env) exec =
      runner ??
      (AppEnvironment e) =>
          bootstrap(e, settingsLoader: settingsLoader);
  try {
    final AppBootstrapResult result = await exec(env);
    runApp(onReady(result));
  } catch (_) {
    runApp(
      BootstrapFallbackApp(
        onRetry: () {
          unawaited(
            launchWithBootstrap(env: env, onReady: onReady, runner: exec),
          );
        },
      ),
    );
  }
}

/// Plain widget fallback rendered if startup throws an unrecoverable error.
/// Uses no Riverpod providers or theme dependencies.
class BootstrapFallbackApp extends StatelessWidget {
  const BootstrapFallbackApp({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Unable to start Doc Scanner',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Please try starting the app again.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
