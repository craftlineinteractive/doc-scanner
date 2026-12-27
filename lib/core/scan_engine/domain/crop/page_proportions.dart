import 'dart:math' as math;

import '../edges/geometry.dart';

/// Page sizes with a fixed shape. Ratios are long side over short side.
enum StandardPage {
  /// All A and B sizes share this shape.
  a4(297 / 210),
  letter(11 / 8.5),
  legal(14 / 8.5),

  /// Bank card, ID card, driving licence.
  card(85.6 / 53.98);

  const StandardPage(this.ratio);
  final double ratio;
}

/// The real shape of a page, worked out from its four corners in a photo.
class PageProportions {
  const PageProportions(this.ratio, {required this.measured, this.standard});

  /// Width over height to give the flat page.
  final double ratio;

  /// Width over height before it was set to a standard size.
  final double measured;

  /// The standard size it was set to, if any.
  final StandardPage? standard;

  bool get isWide => ratio > 1;
}

/// A measured shape this close to a standard one is taken to be that one: 3
/// percent for a page seen from above, 4.5 percent for one seen at an angle,
/// where real photos are measured with errors of up to 4 percent. A4 and
/// Letter are 9 percent apart.
const double kStandardMargin = 0.03;
const double kStandardMarginAtAngle = 0.045;

/// Usual distance from lens to sensor, in long sides of the photo, for the
/// main camera of a phone.
const double _usualFocus = 0.78;

/// How far a known lens may be off, as a logarithm.
const double _knownDoubt = 0.05;

/// Real width over height of the page with [corners] in pixels (top left, top
/// right, bottom right, bottom left) in a photo of [width] by [height].
///
/// A flat rectangle seen at an angle gives away both its shape and the lens,
/// as long as the photo is not cropped (Zhang and He, "Whiteboard scanning and
/// image enhancement", 2006). When the page is seen nearly head-on the lens
/// cannot be told, so the usual phone lens counts as a weak first guess.
/// [focal] is the real distance from lens to sensor in long sides of the photo,
/// when the camera or the file tells it.
PageProportions pageProportions(
  List<PagePoint> corners,
  double width,
  double height, {
  bool snap = true,
  double? focal,
}) {
  final double measured = _ratio(corners, width, height, focal);
  if (!snap) return PageProportions(measured, measured: measured);
  final double long = measured >= 1 ? measured : 1 / measured;
  StandardPage? best;
  // How much longer one side looks than the one across from it.
  double lean(int a, int b, int c, int d) => math
      .log(
        math.max(1e-9, distanceBetween(corners[a], corners[b])) /
            math.max(1e-9, distanceBetween(corners[c], corners[d])),
      )
      .abs();
  final double angle = math.max(lean(0, 1, 3, 2), lean(0, 3, 1, 2));
  double near = angle < 0.1 ? kStandardMargin : kStandardMarginAtAngle;
  for (final StandardPage p in StandardPage.values) {
    final double off = (math.log(long / p.ratio)).abs();
    if (off < near) {
      near = off;
      best = p;
    }
  }
  if (best == null) return PageProportions(measured, measured: measured);
  return PageProportions(
    measured >= 1 ? best.ratio : 1 / best.ratio,
    measured: measured,
    standard: best,
  );
}

double _ratio(
  List<PagePoint> q,
  double width,
  double height,
  double? focal,
) {
  final double unit = math.max(width, height);
  // Around the middle of the photo, in long sides.
  List<double> at(PagePoint p) => <double>[
    (p.x - width / 2) / unit, (p.y - height / 2) / unit, 1, //
  ];
  final List<double> m1 = at(q[0]), m2 = at(q[1]), m4 = at(q[2]), m3 = at(q[3]);
  final double below2 = _dot(_cross(m2, m4), m3);
  final double below3 = _dot(_cross(m3, m4), m2);
  final double flat =
      (distanceBetween(q[0], q[1]) + distanceBetween(q[3], q[2])) /
      math.max(1e-9, distanceBetween(q[0], q[3]) + distanceBetween(q[1], q[2]));
  if (below2.abs() < 1e-9 || below3.abs() < 1e-9) return flat;
  final double k2 = _dot(_cross(m1, m4), m3) / below2;
  final double k3 = _dot(_cross(m1, m4), m2) / below3;
  // The two sides of the page in space, still without the lens.
  final List<double> a = <double>[
    for (int i = 0; i < 3; i++) k2 * m2[i] - m1[i],
  ];
  final List<double> b = <double>[
    for (int i = 0; i < 3; i++) k3 * m3[i] - m1[i],
  ];
  double size(List<double> v, double f) =>
      math.sqrt((v[0] * v[0] + v[1] * v[1]) / (f * f) + v[2] * v[2]);

  // The right lens makes the two sides stand at a right angle.
  final bool known = focal != null && focal > 0.2 && focal < 10;
  final double first = known ? focal : _usualFocus;
  // A known lens is a few percent off when the photo was focused close up.
  final double doubt = known ? _knownDoubt : 0.35;
  double best = first, least = double.infinity;
  for (int i = -60; i <= 60; i++) {
    final double f = first * math.exp(i * doubt * 0.07);
    final double angle =
        ((a[0] * b[0] + a[1] * b[1]) / (f * f) + a[2] * b[2]) /
        math.max(1e-12, size(a, f) * size(b, f));
    final double off = angle / 0.006, unusual = i * 0.07;
    final double cost = off * off + unusual * unusual;
    if (cost < least) {
      least = cost;
      best = f;
    }
  }
  final double ratio = size(a, best) / math.max(1e-9, size(b, best));
  return ratio.isFinite && ratio > 0.05 && ratio < 20 ? ratio : flat;
}

List<double> _cross(List<double> a, List<double> b) => <double>[
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];

double _dot(List<double> a, List<double> b) =>
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
