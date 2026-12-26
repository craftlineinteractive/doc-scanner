import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Knows whether a dialog, sheet or menu is open above the current screen.
///
/// Running jobs and half-filled forms live in such popups, so a link waits for
/// them to close.
class LinkStackObserver extends NavigatorObserver with ChangeNotifier {
  /// Route name of the link's own message page, which never blocks a link.
  static const String messageRouteName = 'external_link_message';

  final Set<Route<dynamic>> _popups = <Route<dynamic>>{};

  bool get hasPopup => _popups.isNotEmpty;

  bool _isPopup(Route<dynamic> route) =>
      route.settings is! Page<Object?> &&
      route.settings.name != messageRouteName;

  void _update({Route<dynamic>? added, Route<dynamic>? removed}) {
    if (added != null && _isPopup(added)) _popups.add(added);
    _popups.remove(removed);
    notifyListeners();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(added: route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(removed: route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(removed: route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(added: newRoute, removed: oldRoute);
}

final Provider<LinkStackObserver> linkStackObserverProvider =
    Provider<LinkStackObserver>((Ref ref) {
      final LinkStackObserver observer = LinkStackObserver();
      ref.onDispose(observer.dispose);
      return observer;
    });
