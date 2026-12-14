import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Controls whether developer gallery `STATE` query parameters and `/dev/*`
/// routes take effect. Defaults to `kDebugMode || kProfileMode` (false in release).
class DebugStatesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => kDebugMode || kProfileMode;
}

final NotifierProvider<DebugStatesEnabledNotifier, bool>
    debugStatesEnabledProvider =
    NotifierProvider<DebugStatesEnabledNotifier, bool>(
  DebugStatesEnabledNotifier.new,
);

/// Reads a debug-only `STATE` query parameter from [uri], returning null
/// whenever [allowDebugStates] is false.
String? readDebugStateParam(
  Uri uri,
  String key, {
  required bool allowDebugStates,
}) {
  if (!allowDebugStates) return null;
  return uri.queryParameters[key];
}

/// Reads a boolean debug-only `STATE` query parameter from [uri], returning
/// false whenever [allowDebugStates] is false.
bool readDebugBoolParam(
  Uri uri,
  String key, {
  required bool allowDebugStates,
}) {
  if (!allowDebugStates) return false;
  return uri.queryParameters[key] == 'true';
}

/// Strips control characters and clamps free-text `DATA` query strings (`q`).
String? sanitizeQueryText(String? raw, {int maxLength = 80}) {
  if (raw == null) return null;
  final String cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
  if (cleaned.isEmpty) return '';
  return cleaned.length <= maxLength
      ? cleaned
      : cleaned.substring(0, maxLength);
}

/// Clamps numeric `DATA` query parameters (`page`, `pageCount`) to `[min, max]`.
int sanitizeIntParam(
  String? raw, {
  int min = 0,
  int max = 500,
  int fallback = 0,
}) {
  final int? parsed = int.tryParse(raw ?? '');
  if (parsed == null) return fallback;
  return parsed.clamp(min, max);
}

/// Sanitizes identifier `DATA` query parameters (`id`, `docId`, `source`, `folder`).
String? sanitizeIdParam(String? raw, {int maxLength = 64}) {
  if (raw == null) return null;
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final String cleaned = trimmed.replaceAll(RegExp(r'[^\w\-.:]'), '');
  if (cleaned.isEmpty) return null;
  return cleaned.length <= maxLength ? cleaned : cleaned.substring(0, maxLength);
}
