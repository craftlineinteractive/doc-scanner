import 'dart:math' as math;

/// One thing the app can do, shown on Home until the user knows it. The names
/// are stored; only add new ones.
enum HomeCard { idCard, book, signature, importFiles, folders, tags }

/// All numbers behind the card on Home and the popup about Pro.
abstract final class GuideRules {
  /// The card on Home stops for good after this many openings of the app.
  static const int cardOpenings = 30;

  /// The first opening in which the popup may come.
  static const int popupFromOpening = 4;

  /// Shortest time between two popups.
  static const Duration popupEvery = Duration(days: 3);

  /// Then it comes in one of this many openings.
  static const int popupOneIn = 3;

  /// How long Home stands still before the popup comes.
  static const Duration popupAfter = Duration(seconds: 2);

  /// Card of this opening (counted from 1), another one each time. [done] are
  /// the ones that were closed or whose feature was used.
  static HomeCard? cardFor(int opening, Set<HomeCard> done) {
    if (opening < 1 || opening > cardOpenings) return null;
    final List<HomeCard> left = <HomeCard>[
      for (final HomeCard c in HomeCard.values)
        if (!done.contains(c)) c,
    ];
    return left.isEmpty ? null : left[(opening - 1) % left.length];
  }

  /// Everything but chance. The time between is measured both ways, so that a
  /// clock that was wrong once does not stop the popup for ever.
  static bool popupMayCome({
    required int opening,
    required DateTime? last,
    required DateTime now,
    required bool isPro,
  }) =>
      !isPro &&
      opening >= popupFromOpening &&
      (last == null || now.difference(last).abs() >= popupEvery);

  static bool popupComes(math.Random random) => random.nextInt(popupOneIn) == 0;
}
