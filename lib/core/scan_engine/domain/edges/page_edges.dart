import 'geometry.dart';

/// Why an outline should be checked by the user.
enum EdgeDoubt {
  /// Nothing in the photo looks like a page.
  noPage,

  /// An outline was found, but its sides are faint or partly missing.
  weakEdges,

  /// Two different outlines are about equally likely.
  twoAlike,

  /// Part of the page lies outside the photo.
  cutOff,
}

/// Four corners with the chance that they are right.
class PageOutline {
  const PageOutline(this.corners, this.confidence);

  /// Top left, top right, bottom right, bottom left as seen in the upright
  /// photo, as fractions of its width and height. A corner that the photo cuts
  /// off lies a little outside 0 to 1.
  final List<PagePoint> corners;

  /// 0 to 1.
  final double confidence;
}

/// Where the page is in a photo. There is always an answer: when nothing looks
/// like a page, [corners] is a frame a little inside the photo.
class PageEdges {
  const PageEdges({
    required this.corners,
    required this.confidence,
    required this.isSure,
    required this.doubt,
    required this.others,
  });

  /// The frame shown when there is no page to show.
  static const List<PagePoint> defaultFrame = <PagePoint>[
    (x: 0.06, y: 0.06), (x: 0.94, y: 0.06), //
    (x: 0.94, y: 0.94), (x: 0.06, y: 0.94),
  ];

  /// From this confidence on, the outline may be used without asking. Chosen
  /// on training and tuning scenes, for few wrong outlines first.
  static const double sureFrom = 0.75;

  /// Below this confidence the best outline is not worth showing.
  static const double showFrom = 0.3;

  final List<PagePoint> corners;
  final double confidence;
  final bool isSure;

  /// Set whenever [isSure] is false.
  final EdgeDoubt? doubt;

  /// Up to three clearly different outlines, best first.
  final List<PageOutline> others;
}
