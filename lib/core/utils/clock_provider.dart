import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clock signature returning the current wall-clock [DateTime].
typedef AppClock = DateTime Function();

/// App-wide overridable clock provider.
///
/// Production defaults to [DateTime.now]. Demo mode and widget/unit tests pin it
/// deterministically (e.g. `DateTime(2026, 11, 4)`).
final Provider<AppClock> clockProvider = Provider<AppClock>(
  (Ref ref) => DateTime.now,
);
