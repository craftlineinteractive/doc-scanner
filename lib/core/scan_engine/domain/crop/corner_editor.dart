import 'dart:math' as math;

import '../edges/geometry.dart';

/// Rules for moving the corners of a page by hand, with undo.
///
/// Corners are fractions of the photo: top left, top right, bottom right,
/// bottom left. After every step they are inside the photo and go round the
/// page once, without crossing or folding over.
class CornerEditor {
  CornerEditor({
    required this.width,
    required this.height,
    required List<PagePoint> automatic,
    List<PagePoint>? start,
  }) : automatic = List<PagePoint>.unmodifiable(
         allowed(automatic, width, height),
       ) {
    _now = start == null ? this.automatic : allowed(start, width, height);
  }

  /// The whole photo.
  static const List<PagePoint> full = <PagePoint>[
    (x: 0, y: 0), (x: 1, y: 0), (x: 1, y: 1), (x: 0, y: 1), //
  ];

  /// Shortest side, as a share of the photo's shorter side.
  static const double shortest = 0.08;

  /// Steps that can be taken back.
  static const int memory = 50;

  /// Size of the upright photo; only its shape matters.
  final double width;
  final double height;

  /// The corners that were found.
  final List<PagePoint> automatic;

  late List<PagePoint> _now;
  List<PagePoint>? _before;
  final List<List<PagePoint>> _past = <List<PagePoint>>[];
  final List<List<PagePoint>> _future = <List<PagePoint>>[];

  List<PagePoint> get corners => _now;
  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _future.isNotEmpty;

  /// Starts a drag. Everything until [endDrag] is one step to undo.
  void beginDrag() => _before ??= _now;

  void endDrag() {
    final List<PagePoint>? before = _before;
    _before = null;
    if (before != null) _remember(before);
  }

  /// Moves corner [index] towards [to], as far as the rules allow.
  void moveCorner(int index, PagePoint to) {
    final PagePoint goal = _inside(to);
    _change(
      (double t) => <PagePoint>[
        for (int i = 0; i < 4; i++)
          i == index ? _between(_now[i], goal, t) : _now[i],
      ],
    );
  }

  /// Moves the side after corner [index] (0 is the top) as a whole, by a
  /// finger movement of [dx], [dy]. Only the part across the side counts.
  void moveSide(int index, double dx, double dy) {
    final PagePoint a = _now[index], b = _now[(index + 1) % 4];
    final double sx = (b.x - a.x) * width, sy = (b.y - a.y) * height;
    final double length = math.sqrt(sx * sx + sy * sy);
    if (length == 0) return;
    final double nx = -sy / length, ny = sx / length;
    final double by = dx * width * nx + dy * height * ny;
    final double mx = nx * by / width, my = ny * by / height;
    _change(
      (double t) => <PagePoint>[
        for (int i = 0; i < 4; i++)
          i == index || i == (index + 1) % 4
              ? (x: _now[i].x + mx * t, y: _now[i].y + my * t)
              : _now[i],
      ],
    );
  }

  void resetToAutomatic() => replace(automatic);
  void resetToFull() => replace(full);

  /// Puts other corners in place, for example after snapping to an edge.
  void replace(List<PagePoint> corners) {
    final List<PagePoint> before = _now;
    final List<PagePoint> next = allowed(corners, width, height);
    _now = next;
    if (_before == null) _remember(before);
  }

  void undo() {
    if (_past.isEmpty) return;
    _future.add(_now);
    _now = _past.removeLast();
  }

  void redo() {
    if (_future.isEmpty) return;
    _past.add(_now);
    _now = _future.removeLast();
  }

  void _remember(List<PagePoint> before) {
    if (_same(before, _now)) return;
    _past.add(before);
    if (_past.length > memory) _past.removeAt(0);
    _future.clear();
  }

  /// Goes as far towards `at(1)` as the shape stays allowed.
  void _change(List<PagePoint> Function(double t) at) {
    final List<PagePoint> before = _now;
    if (isAllowed(at(1), width, height)) {
      _now = at(1);
    } else {
      double low = 0, high = 1;
      for (int i = 0; i < 20; i++) {
        final double t = (low + high) / 2;
        if (isAllowed(at(t), width, height)) {
          low = t;
        } else {
          high = t;
        }
      }
      if (low > 0) _now = at(low);
    }
    if (_before == null) _remember(before);
  }

  /// Whether the corners form a page that can be cut out.
  static bool isAllowed(List<PagePoint> c, double width, double height) {
    if (c.length != 4) return false;
    final List<PagePoint> p = <PagePoint>[
      for (final PagePoint q in c) (x: q.x * width, y: q.y * height),
    ];
    for (final PagePoint q in c) {
      if (!q.x.isFinite || !q.y.isFinite) return false;
      if (q.x < 0 || q.y < 0 || q.x > 1 || q.y > 1) return false;
    }
    if (signedArea(p) <= 0 || !isConvex(p)) return false;
    final double least = math.min(width, height) * shortest;
    for (int i = 0; i < 4; i++) {
      if (distanceBetween(p[i], p[(i + 1) % 4]) < least) return false;
      final double angle = cornerAngle(p, i);
      if (angle < 15 || angle > 165) return false;
    }
    return true;
  }

  /// [corners] pulled into the photo, or the whole photo when they cannot be
  /// a page.
  static List<PagePoint> allowed(
    List<PagePoint> corners,
    double width,
    double height,
  ) {
    if (corners.length != 4) return full;
    final List<PagePoint> c = corners.map(_inside).toList();
    return isAllowed(c, width, height) ? c : full;
  }

  static PagePoint _inside(PagePoint p) => (
    x: p.x.isFinite ? p.x.clamp(0.0, 1.0) : 0,
    y: p.y.isFinite ? p.y.clamp(0.0, 1.0) : 0,
  );

  static PagePoint _between(PagePoint a, PagePoint b, double t) =>
      (x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t);

  static bool _same(List<PagePoint> a, List<PagePoint> b) {
    for (int i = 0; i < 4; i++) {
      if (distanceBetween(a[i], b[i]) > 1e-6) return false;
    }
    return true;
  }
}
