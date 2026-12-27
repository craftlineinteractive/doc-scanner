/// Pages the generator can draw, with their real proportions.
enum PageKind {
  letter(1240, 1754),
  invoice(1240, 1754),
  receipt(620, 1760),
  idCard(1300, 820),
  form(1240, 1754),
  photoPage(1240, 1754),
  nearlyBlank(1240, 1754);

  const PageKind(this.width, this.height);
  final int width;
  final int height;
}

enum SceneBackground { darkDesk, whiteDesk, wood, cloth, clutter }

enum CornerProblem { none, cutOff, covered }

/// Everything that decides how one test photo looks. The same spec always gives
/// the same pixels.
class SceneSpec {
  const SceneSpec({
    required this.id,
    required this.seed,
    required this.page,
    required this.background,
    this.width = 1200,
    this.height = 1600,
    this.roll = 0,
    this.tiltX = 0,
    this.tiltY = 0,
    this.fill = 0.8,
    this.unevenLight = 0,
    this.shadow = 0,
    this.castRed = 1,
    this.castBlue = 1,
    this.blur = 0,
    this.noise = 0,
    this.contrast = 1,
    this.curl = 0,
    this.corner = CornerProblem.none,
    this.jpegQuality = 88,
  });

  final String id;
  final int seed;
  final PageKind page;
  final SceneBackground background;
  final int width;
  final int height;

  /// Degrees turned in the picture, and leaned away in two directions.
  final double roll;
  final double tiltX;
  final double tiltY;

  /// Share of the picture the page takes, along its tighter side.
  final double fill;

  /// Light lost at the darkest edge, 0 to 1.
  final double unevenLight;

  /// Light lost inside the cast shadow, 0 to 1.
  final double shadow;

  /// Channel gains; warm light has more red and less blue.
  final double castRed;
  final double castBlue;

  /// Radius in pixels.
  final int blur;

  /// Strength in grey levels.
  final double noise;

  /// 1 is full; lower is washed out.
  final double contrast;

  /// Bend of the page's top and bottom edge, as a share of its height.
  final double curl;
  final CornerProblem corner;
  final int jpegQuality;

  /// One line with every value, for reports and for locking the list.
  String describe() {
    String f(double v) => v.toStringAsFixed(3);
    return '$id|$seed|${page.name}|${background.name}|${width}x$height|'
        '${f(roll)}|${f(tiltX)}|${f(tiltY)}|${f(fill)}|${f(unevenLight)}|'
        '${f(shadow)}|${f(castRed)}|${f(castBlue)}|$blur|${f(noise)}|'
        '${f(contrast)}|${f(curl)}|${corner.name}|$jpegQuality';
  }
}
