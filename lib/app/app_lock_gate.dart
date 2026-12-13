import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide LockState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/app_lock/application/app_lock_providers.dart';
import '../features/app_lock/domain/app_lock_settings.dart';
import '../features/app_lock/presentation/screens/lock_screen.dart';
import '../features/app_lock/presentation/widgets/privacy_cover.dart';
import '../features/onboarding/application/first_run_provider.dart';

/// Wraps router output to enforce auto-lock on resume, cold-start lock, and PrivacyCover.
/// Note: On Android, a Flutter overlay is not reliable for the OS recent-apps snapshot;
/// the logic phase must set WindowManager.LayoutParams.FLAG_SECURE natively.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _isInactiveOrPaused = false;
  bool _coldStartApplied = false;
  bool _lastWasDev = false;

  @override
  void initState() {
    super.initState();
    _lastWasDev = widget.router.routerDelegate.currentConfiguration.uri.path
        .startsWith('/dev');
    WidgetsBinding.instance.addObserver(this);
    widget.router.routerDelegate.addListener(_onRouteChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeColdStartLock());
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onRouteChanged() {
    final bool nowDev = widget
        .router
        .routerDelegate
        .currentConfiguration
        .uri
        .path
        .startsWith('/dev');
    if (nowDev == _lastWasDev) return;
    _lastWasDev = nowDev;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _maybeColdStartLock() {
    if (!mounted || _coldStartApplied || kDebugMode) return;
    final bool onboardingDone = ref.read(firstRunProvider).onboardingDone;
    if (!onboardingDone) return;
    _coldStartApplied = true;
    ref.read(lockStateProvider.notifier).onResumed(firstLaunch: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final LockStateNotifier lockCtrl = ref.read(lockStateProvider.notifier);
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        if (!_isInactiveOrPaused) {
          setState(() => _isInactiveOrPaused = true);
        }
        break;
      case AppLifecycleState.paused:
        if (!_isInactiveOrPaused) {
          setState(() => _isInactiveOrPaused = true);
        }
        lockCtrl.onBackgrounded();
        break;
      case AppLifecycleState.resumed:
        if (_isInactiveOrPaused) {
          setState(() => _isInactiveOrPaused = false);
        }
        lockCtrl.onResumed();
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String location =
        widget.router.routerDelegate.currentConfiguration.uri.path;
    final bool isDevRoute = location.startsWith('/dev');

    final AppLockSettings settings = ref.watch(appLockSettingsProvider);
    final bool isLocked = ref.watch(
      lockStateProvider.select((LockState s) => s.locked),
    );
    final bool hasPin = ref.watch(pinVaultProvider).hasPin;

    final bool showLockOverlay = !isDevRoute && settings.enabled && isLocked;
    final bool showPrivacyCover =
        !isDevRoute && _isInactiveOrPaused && settings.hideRecentPreview && hasPin;

    return Stack(
      children: <Widget>[
        widget.child,
        if (showLockOverlay) const Positioned.fill(child: LockScreen()),
        if (showPrivacyCover) const Positioned.fill(child: PrivacyCover()),
      ],
    );
  }
}
