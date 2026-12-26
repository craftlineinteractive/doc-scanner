import 'dart:async';

import 'package:flutter/material.dart' hide LockState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/logging/app_logger.dart';
import '../../core/widgets/feedback/app_snackbar.dart';
import '../../core/widgets/feedback/document_not_found_view.dart';
import '../../features/app_lock/application/app_lock_providers.dart';
import '../../features/system_states/presentation/screens/not_found_screen.dart';
import '../app_router.dart';
import '../routes.dart';
import 'external_link.dart';
import 'external_link_parser.dart';
import 'external_link_policy.dart';
import 'link_replay_guard.dart';
import 'link_stack_observer.dart';
import 'linked_item_lookup.dart';

/// Why a link has to wait.
enum LinkHold { starting, firstRun, work, popup, locked }

/// Texts shown for links.
abstract final class LinkMessages {
  static const String waiting = 'Finish here first. Your link opens after that.';
  static const String invalid = "This page isn't available";
  static const String locked = 'This document is locked.';
  static const String documentInTrash = 'This document is in Trash.';
  static const String folderInTrash = 'This folder is in Trash.';
}

/// Receives links from other apps, checks them, waits for a safe moment and
/// opens the latest one exactly once, always with Home beneath it.
///
/// Off in debug and profile builds, where the router handles links itself so
/// that developer routes and preview parameters keep working.
class ExternalLinkController with WidgetsBindingObserver {
  ExternalLinkController(this._ref);

  final Ref _ref;
  GlobalKey<ScaffoldMessengerState>? _messengerKey;
  ExternalLink? _held;
  bool _opening = false;
  bool _checkScheduled = false;
  bool _started = false;
  bool _disposed = false;

  late final GoRouter _router;
  late final LinkStackObserver _stack;
  NavigatorState? get _navigator =>
      _router.routerDelegate.navigatorKey.currentState;

  /// Must run before the router is built, so that links arrive here first.
  void start(GlobalKey<ScaffoldMessengerState> messengerKey) {
    if (_started || !_ref.read(strictLinksProvider)) return;
    _started = true;
    _messengerKey = messengerKey;
    _router = _ref.read(routerProvider);
    _stack = _ref.read(linkStackObserverProvider);
    final WidgetsBinding binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _stack.addListener(_scheduleCheck);
    _router.routerDelegate.addListener(_scheduleCheck);
    _ref.listen<LockState>(lockStateProvider, (_, _) => _scheduleCheck());

    final String initial = binding.platformDispatcher.defaultRouteName;
    if (initial != '/') unawaited(_acceptInitial(initial));
  }

  void dispose() {
    _disposed = true;
    if (!_started) return;
    WidgetsBinding.instance.removeObserver(this);
    _stack.removeListener(_scheduleCheck);
    _router.routerDelegate.removeListener(_scheduleCheck);
  }

  Future<void> _acceptInitial(String raw) async {
    final bool used = await _ref.read(linkReplayGuardProvider).wasUsed();
    if (_disposed || used || _held != null) return;
    _held = parseExternalLink(raw);
    _scheduleCheck();
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final ExternalLink link = parseExternalLink(routeInformation.uri.toString());
    final LinkHold? hold = _hold();
    if (hold == LinkHold.work || hold == LinkHold.popup) {
      if (link is LinkInvalid || link is LinkToHome && !link.allowed) {
        _log(link, 'refused');
        _say(LinkMessages.invalid);
        return true;
      }
      _held = link;
      _log(link, 'held');
      if (hold == LinkHold.work && _topAsksBeforeLeaving) {
        unawaited(_navigator?.maybePop());
      } else {
        _say(LinkMessages.waiting);
      }
      return true;
    }
    _held = link;
    _scheduleCheck();
    return true;
  }

  List<String> get _openPaths => <String>[
    for (final RouteMatchBase match
        in _router.routerDelegate.currentConfiguration.matches)
      if (match.route case GoRoute(:final String path)) path,
  ];

  bool get _topAsksBeforeLeaving {
    final List<String> paths = _openPaths;
    return paths.isNotEmpty && kLinkLeaveConfirmRoutes.contains(paths.last);
  }

  LinkHold? _hold() {
    final RouteMatchList stack = _router.routerDelegate.currentConfiguration;
    if (_navigator == null || (stack.matches.isEmpty && !stack.isError)) {
      return LinkHold.starting;
    }
    final List<String> paths = _openPaths;
    if (paths.any(kLinkFirstRunRoutes.contains)) return LinkHold.firstRun;
    if (_ref.read(appLockSettingsProvider).enabled &&
        _ref.read(lockStateProvider).locked) {
      return LinkHold.locked;
    }
    if (_stack.hasPopup) return LinkHold.popup;
    if (paths.any(kLinkWorkRoutes.contains)) return LinkHold.work;
    return null;
  }

  /// Looks again after the current frame, when navigation has settled.
  void _scheduleCheck() {
    if (_held == null || _checkScheduled || _disposed) return;
    _checkScheduled = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _checkScheduled = false;
        if (!_disposed) unawaited(_openHeld());
      })
      ..ensureVisualUpdate();
  }

  Future<void> _openHeld() async {
    final ExternalLink? link = _held;
    if (link == null || _opening || _hold() != null) return;
    _opening = true;
    try {
      final LinkedItem? item = link is LinkToDocument || link is LinkToFolder
          ? await lookUpLinkedItem(_ref, link)
          : null;
      // A newer link, or work started meanwhile, wins over this one.
      if (_disposed || !identical(_held, link) || _hold() != null) return;
      _held = null;
      await _ref.read(linkReplayGuardProvider).markUsed();
      if (_disposed) return;
      await _open(link, item);
    } finally {
      _opening = false;
      _scheduleCheck();
    }
  }

  Future<void> _open(ExternalLink link, LinkedItem? item) async {
    final String? location = switch ((link, item)) {
      (LinkToScreen(:final String route), _) => route,
      (_, LinkedItemFound(:final String location)) => location,
      _ => null,
    };
    if (location != null) {
      _log(link, 'opened');
      if (_isOnTop(location)) return;
      await _goHome();
      unawaited(_router.push<void>(location));
      return;
    }

    _log(link, item == null ? 'home' : 'notOpened');
    await _goHome();
    switch (item) {
      case LinkedItemLocked():
        _say(LinkMessages.locked);
      case LinkedItemTrashed(:final bool isFolder):
        _say(
          isFolder ? LinkMessages.folderInTrash : LinkMessages.documentInTrash,
        );
      case LinkedItemMissing(isFolder: false):
        _showPage(DocumentNotFoundView(onGoHome: _closePage));
      case LinkedItemMissing() || LinkedItemUnknown():
        _showPage(NotFoundScreen(onGoHome: _closePage));
      case LinkedItemFound() || null:
        if (link is LinkInvalid) {
          _showPage(NotFoundScreen(onGoHome: _closePage));
        }
    }
  }

  bool get _showsMessagePage {
    bool shown = false;
    _navigator?.popUntil((Route<dynamic> route) {
      shown = route.settings.name == LinkStackObserver.messageRouteName;
      return true;
    });
    return shown;
  }

  bool _isOnTop(String location) =>
      !_showsMessagePage &&
      _openPaths.isNotEmpty &&
      _router.state.uri.toString() == location;

  Future<void> _goHome() async {
    if (_showsMessagePage) _closePage();
    final List<String> paths = _openPaths;
    if (paths.length != 1 || paths.single != AppRoutes.home) {
      _router.go(AppRoutes.home);
    }
    await WidgetsBinding.instance.endOfFrame;
  }

  void _showPage(Widget page) {
    unawaited(
      _navigator?.push<void>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(
            name: LinkStackObserver.messageRouteName,
          ),
          builder: (_) => page,
        ),
      ),
    );
  }

  void _closePage() => _navigator?.pop();

  void _say(String message) {
    final ScaffoldMessengerState? messenger = _messengerKey?.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    showAppSnackbarOnMessenger(messenger: messenger, message: message);
  }

  /// Logs the kind and the outcome only, never the link or an id.
  void _log(ExternalLink link, String result) => AppLogger.instance.i(
    'External link',
    <String, Object?>{'kind': link.kind, 'result': result},
  );
}

final Provider<ExternalLinkController> externalLinkControllerProvider =
    Provider<ExternalLinkController>((Ref ref) {
      final ExternalLinkController controller = ExternalLinkController(ref);
      ref.onDispose(controller.dispose);
      return controller;
    });
