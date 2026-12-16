import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/config/app_version_info.dart';
import '../core/widgets/feedback/app_error_view.dart';

/// Runtime environment selected at application startup.
enum AppEnvironment { dev, prod }

/// Output of the application startup bootstrap sequence.
class AppBootstrapResult {
  const AppBootstrapResult({
    required this.env,
    required this.versionInfo,
    required this.startupMillis,
    this.warnings = const <String>[],
  });

  final AppEnvironment env;
  final AppVersionInfo versionInfo;
  final int startupMillis;
  final List<String> warnings;
}

typedef BootstrapVersionLoader = Future<AppVersionInfo> Function();
typedef BootstrapStep = Future<void> Function();

/// Initializes platform bindings, error hooks, logging, package metadata,
/// and font configuration before [runApp].
///
/// Every potentially blocking step is wrapped in [stepTimeout] and converts
/// failures into non-fatal warnings with safe defaults.
Future<AppBootstrapResult> bootstrap(
  AppEnvironment env, {
  BootstrapStep? errorHooksSetup,
  BootstrapStep? loggerSetup,
  BootstrapVersionLoader? versionLoader,
  BootstrapStep? fontSetup,
  Duration stepTimeout = const Duration(seconds: 2),
  void Function(String warning)? onWarning,
}) async {
  final Stopwatch stopwatch = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();

  final List<String> warnings = <String>[];
  void recordWarning(String step, Object error) {
    final String msg = '$step failed (${error.runtimeType}); using fallback.';
    warnings.add(msg);
    onWarning?.call(msg);
    debugPrint('[bootstrap] WARNING: $msg');
  }

  Future<void> runStep(String name, BootstrapStep? step) async {
    if (step == null) return;
    try {
      await step().timeout(stepTimeout);
    } catch (error) {
      recordWarning(name, error);
    }
  }

  // Error hooks are installed immediately after binding initialization.
  if (env == AppEnvironment.prod || kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails _) =>
        const ReleaseErrorFallback();
  }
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

  await runStep('fonts', fontSetup);
  stopwatch.stop();

  return AppBootstrapResult(
    env: env,
    versionInfo: versionInfo,
    startupMillis: stopwatch.elapsedMilliseconds,
    warnings: List<String>.unmodifiable(warnings),
  );
}

/// Runs [bootstrap] before mounting [onReady] and shows [BootstrapFallbackApp]
/// if an unexpected fatal error escapes [bootstrap].
Future<void> launchWithBootstrap({
  required AppEnvironment env,
  required Widget Function(AppBootstrapResult result) onReady,
  Future<AppBootstrapResult> Function(AppEnvironment env)? runner,
}) async {
  final Future<AppBootstrapResult> Function(AppEnvironment env) exec =
      runner ?? bootstrap;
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
