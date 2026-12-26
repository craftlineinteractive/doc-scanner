import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Remembers that the link which started this Android activity was used.
///
/// When Android recreates the app after killing it, it hands over the same
/// link again. The mark lives in Android's saved state, which exists only in
/// that case, so tapping the same link again later still works.
class LinkReplayGuard {
  const LinkReplayGuard();

  static const String _key = 'external_link_used';
  static const Duration _timeout = Duration(seconds: 1);

  Future<RestorationBucket?> _bucket() => ServicesBinding
      .instance
      .restorationManager
      .rootBucket
      .timeout(_timeout, onTimeout: () => null);

  Future<bool> wasUsed() async =>
      (await _bucket())?.read<bool>(_key) ?? false;

  Future<void> markUsed() async => (await _bucket())?.write<bool>(_key, true);
}

final Provider<LinkReplayGuard> linkReplayGuardProvider =
    Provider<LinkReplayGuard>((Ref ref) => const LinkReplayGuard());
