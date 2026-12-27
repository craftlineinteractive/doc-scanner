import '../../../core/scan_engine/domain/edges/geometry.dart';

/// A page corner in pixels of the photo; 0 is the middle of the first pixel.
typedef Corner = PagePoint;
/// Pages the generator can draw, with their real proportions.
enum PageKind {
  letter(1240, 1754),
  invoice(1240, 1754),
  receipt(620, 1760),
  idCard(1300, 820),
  form(1240, 1754),
  photoPage(1240, 1754),
  nearlyBlank(1240, 1754),

  /// A strong frame or a dark block well inside the paper.
  framed(1240, 1754);

  const PageKind(this.width, this.height);
  final int width;
  final int height;
}

enum SceneBackground { darkDesk, whiteDesk, wood, cloth, clutter }

enum CornerProblem { none, cutOff, covered }

/// What makes a scene hard. Results are reported for each group.
enum SceneGroup {
  normal('Normal'),
  whiteOnWhite('White on white'),
  shadow('Shadow'),
  darkOnDark('Dark on dark'),
  pattern('Wood and cloth'),
  clutter('Clutter'),
  innerFrame('Inner frame'),
  twoPages('Two pages'),
  cornerHidden('Corner hidden'),
  curled('Curled or folded'),
  strongAngle('Strong angle'),
  fillsPhoto('Fills the photo'),
  tiny('Tiny page'),
  receipt('Receipt'),
  idCard('ID card'),
  blurNoise('Blur and noise'),
  noPage('No page');

  const SceneGroup(this.label);
  final String label;

  bool get isHard => this != normal && this != noPage;
}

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
    this.group = SceneGroup.normal,
    this.paperTone = 1,
    this.fold = 0,
    this.props = 0,
    this.secondPage = false,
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

  final SceneGroup group;

  /// Lightness of the paper; low values are dark covers and brown paper.
  final double paperTone;

  /// Size of a folded corner, as a share of the page width.
  final double fold;

  /// Large things on the desk: laptop, book, tray.
  final int props;

  /// A second sheet lies beside the first.
  final bool secondPage;

  bool get hasPage => group != SceneGroup.noPage;

  /// One line with every value, for reports and for locking the list.
  String describe() {
    String f(double v) => v.toStringAsFixed(3);
    return '$id|$seed|${page.name}|${background.name}|${width}x$height|'
        '${f(roll)}|${f(tiltX)}|${f(tiltY)}|${f(fill)}|${f(unevenLight)}|'
        '${f(shadow)}|${f(castRed)}|${f(castBlue)}|$blur|${f(noise)}|'
        '${f(contrast)}|${f(curl)}|${corner.name}|$jpegQuality|'
        '${group.name}|${f(paperTone)}|${f(fold)}|$props|$secondPage';
  }
}
