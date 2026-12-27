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
  framed(1240, 1754),

  /// Pictures and colour blocks up to the rim. New in list version 3.
  magazine(1240, 1754);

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
  noPage('No page'),

  // New in list version 3.
  tableEdge('Table edge in view'),
  faintEdge('Paper like the desk'),
  magazine('Magazine'),
  coveredEdge('Edge covered'),
  paperBeside('Other paper beside');

  const SceneGroup(this.label);
  final String label;

  bool get isHard => this != normal && this != noPage;
}

/// What makes a drawn photo look like one from a phone. Ranges were matched to
/// real photos: colour step, sharpness and shade at the page edge, noise and
/// size of the page. Lengths are shares of the picture or the page.
class PhotoLook {
  const PhotoLook({
    required this.desk,
    required this.paper,
    required this.exposure,
    this.grain = 0,
    this.streaks = 0,
    this.edgeShade = const <double>[0, 0, 0, 0],
    this.bow = const <double>[0, 0, 0, 0],
    this.table = TableEdge.none,
    this.tableTurn = 0,
    this.tableAt = 0.3,
    this.floor = const <int>[60, 58, 56],
    this.lens = 0,
    this.sharpen = 0,
    this.farBlur = 0,
    this.colourBlocks = 0,
    this.glare = 0,
    this.covers = 0,
    this.neighbours = 0,
  });

  /// Colour of the desk, and gain of the paper for red, green and blue.
  final List<int> desk;
  final List<double> paper;

  /// Light on the sensor; 1 gives white paper the value 255.
  final double exposure;

  /// Fine texture and long soft streaks, in grey levels.
  final double grain;
  final double streaks;

  /// Shade beside each side of the sheet: left, right, top, bottom.
  final List<double> edgeShade;

  /// How far each side bends inwards, in the same order.
  final List<double> bow;

  /// Where the desk ends and what lies behind it.
  final TableEdge table;
  final double tableTurn;
  final double tableAt;
  final List<int> floor;

  /// Bend of straight lines by the lens.
  final double lens;
  final double sharpen;

  /// Extra blur at one end of the picture, in pixels.
  final int farBlur;

  /// How much colour is stored in coarse blocks, as in phone JPEGs.
  final double colourBlocks;
  final double glare;

  /// Things that lie across a side of the sheet.
  final int covers;

  /// Other sheets, partly outside the picture or under the page.
  final int neighbours;

  String describe() {
    String f(num v) => v.toStringAsFixed(3);
    return <Object>[
      desk.join(','), paper.map(f).join(','), f(exposure), f(grain), f(streaks),
      edgeShade.map(f).join(','), bow.map(f).join(','), table.name, f(tableTurn),
      f(tableAt), floor.join(','), f(lens), f(sharpen), farBlur,
      f(colourBlocks), f(glare), covers, neighbours, //
    ].join('|');
  }
}

enum TableEdge { none, straight, corner, round }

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
    this.look,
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

  /// Set from list version 3 on.
  final PhotoLook? look;

  SceneSpec withLook(
    PhotoLook look, {
    PageKind? page,
    double? fill,
    double? noise,
    int? blur,
    double? contrast,
    double? shadow,
  }) => SceneSpec(
    id: id,
    seed: seed,
    page: page ?? this.page,
    background: background,
    width: width,
    height: height,
    roll: roll,
    tiltX: tiltX,
    tiltY: tiltY,
    fill: fill ?? this.fill,
    unevenLight: unevenLight,
    shadow: shadow ?? this.shadow,
    castRed: castRed,
    castBlue: castBlue,
    blur: blur ?? this.blur,
    noise: noise ?? this.noise,
    contrast: contrast ?? this.contrast,
    curl: curl,
    corner: corner,
    jpegQuality: jpegQuality,
    group: group,
    paperTone: paperTone,
    fold: fold,
    props: props,
    secondPage: secondPage,
    look: look,
  );

  bool get hasPage => group != SceneGroup.noPage;

  /// One line with every value, for reports and for locking the list.
  String describe() {
    String f(double v) => v.toStringAsFixed(3);
    return '$id|$seed|${page.name}|${background.name}|${width}x$height|'
        '${f(roll)}|${f(tiltX)}|${f(tiltY)}|${f(fill)}|${f(unevenLight)}|'
        '${f(shadow)}|${f(castRed)}|${f(castBlue)}|$blur|${f(noise)}|'
        '${f(contrast)}|${f(curl)}|${corner.name}|$jpegQuality|'
        '${group.name}|${f(paperTone)}|${f(fold)}|$props|$secondPage'
        '${look == null ? '' : '|${look!.describe()}'}';
  }
}
