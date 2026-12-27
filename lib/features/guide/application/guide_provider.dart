import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock_provider.dart';
import '../../export/application/export_options_provider.dart';
import '../../settings/application/settings_coordinator.dart';
import '../../settings/domain/settings_codec.dart';
import '../../settings/domain/settings_keys.dart';
import '../domain/guide_rules.dart';

/// Chance for the popup; fixed in tests.
final Provider<math.Random> guideRandomProvider = Provider<math.Random>(
  (Ref ref) => math.Random(),
);

@immutable
class GuideState {
  const GuideState({
    this.openings = 0,
    this.done = const <HomeCard>{},
    this.popupAt,
    this.isProStartShown = false,
    this.card,
  });

  /// How often the app was opened after the first steps.
  final int openings;

  /// Cards that were closed or whose feature was used.
  final Set<HomeCard> done;
  final DateTime? popupAt;

  /// "Start like a Pro" was on screen once.
  final bool isProStartShown;

  /// Card on Home in this opening.
  final HomeCard? card;

  GuideState copyWith({
    int? openings,
    Set<HomeCard>? done,
    DateTime? popupAt,
    bool? isProStartShown,
    HomeCard? Function()? card,
  }) => GuideState(
    openings: openings ?? this.openings,
    done: done ?? this.done,
    popupAt: popupAt ?? this.popupAt,
    isProStartShown: isProStartShown ?? this.isProStartShown,
    card: card == null ? this.card : card(),
  );
}

/// Remembers what the user has seen of the app: the cards on Home, the first
/// Pro screen and the popup. Reset Settings does not start it again.
class GuideNotifier extends Notifier<GuideState> {
  bool _isCounted = false;
  bool _isPopupDecided = false;
  HomeCard? _card;

  @override
  GuideState build() {
    ref.watch(settingsHydrationTickProvider);
    final Map<String, String> raw = ref.watch(settingsCoordinatorProvider).raw;
    final Set<String> done = SettingsCodec.readStringList(
      raw,
      SettingKeys.guideCardsDone,
      defaultValue: const <String>[],
    ).toSet();
    final int popup = SettingsCodec.readInt(
      raw,
      SettingKeys.guidePopupAtMs,
      defaultValue: 0,
    );
    return GuideState(
      openings: SettingsCodec.readInt(
        raw,
        SettingKeys.guideOpenings,
        defaultValue: 0,
      ),
      done: <HomeCard>{
        for (final HomeCard c in HomeCard.values)
          if (done.contains(c.name)) c,
      },
      popupAt: popup <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(popup),
      isProStartShown: SettingsCodec.readBool(
        raw,
        SettingKeys.firstRunProStartShown,
        defaultValue: false,
      ),
      card: _card,
    );
  }

  void _write(String key, String value) => ref
      .read(settingsCoordinatorProvider)
      .scheduleWrite(key, value, debounce: Duration.zero);

  /// Home came up. Counts once per start of the app and picks its card.
  void noteOpening() {
    if (_isCounted) return;
    _isCounted = true;
    final int opening = state.openings + 1;
    _card = GuideRules.cardFor(opening, state.done);
    state = state.copyWith(openings: opening, card: () => _card);
    // Nothing is decided by higher numbers.
    if (opening <= GuideRules.cardOpenings + GuideRules.popupFromOpening) {
      _write(SettingKeys.guideOpenings, SettingsCodec.writeInt(opening));
    }
  }

  /// The card was closed, or its feature is known now. Never shown again.
  void markDone(HomeCard card) {
    if (state.done.contains(card)) return;
    final Set<HomeCard> done = <HomeCard>{...state.done, card};
    if (_card == card) _card = null;
    state = state.copyWith(done: done, card: () => _card);
    _write(
      SettingKeys.guideCardsDone,
      SettingsCodec.writeStringList(<String>[
        for (final HomeCard c in done) c.name,
      ]),
    );
  }

  void markProStartShown() {
    if (state.isProStartShown) return;
    state = state.copyWith(isProStartShown: true);
    _write(SettingKeys.firstRunProStartShown, SettingsCodec.writeBool(true));
  }

  /// The popup is still possible in this opening.
  bool get popupMayCome =>
      !_isPopupDecided &&
      GuideRules.popupMayCome(
        opening: state.openings,
        last: state.popupAt,
        now: ref.read(clockProvider)(),
        isPro: ref.read(isPremiumProvider),
      );

  /// Decides once per opening; the caller shows the popup on `true`.
  bool takePopup() {
    if (!popupMayCome) return false;
    _isPopupDecided = true;
    if (!GuideRules.popupComes(ref.read(guideRandomProvider))) return false;
    notePopup(ref.read(clockProvider)());
    return true;
  }

  void notePopup(DateTime now) {
    state = state.copyWith(popupAt: now);
    _write(
      SettingKeys.guidePopupAtMs,
      SettingsCodec.writeInt(now.millisecondsSinceEpoch),
    );
  }
}

final NotifierProvider<GuideNotifier, GuideState> guideProvider =
    NotifierProvider<GuideNotifier, GuideState>(GuideNotifier.new);
