import 'scene_spec.dart';
import 'seeded_random.dart';

/// Version of the fixed lists. Raise it whenever a scene or the way it is drawn
/// changes; results are only comparable within one version.
///
/// Version 2 is kept as it was, to compare: its photos are cleaner than real
/// ones. Version 3 is matched to real photos.
const int kBenchmarkVersion = 3;

/// Scenes that may be looked at while choosing settings.
final List<SceneSpec> kTuningScenes = _list('t', 0x93A2);

/// Scenes for reports only. Never choose a setting by looking at these.
final List<SceneSpec> kHeldOutScenes = _list('h', 0xC0DE93);

/// The lists of version 2.
final List<SceneSpec> kTuningScenesV2 = _listV2('t', 0x51A2);
final List<SceneSpec> kHeldOutScenesV2 = _listV2('h', 0xC0DE77);

/// Scenes for fitting weights; never part of a report.
List<SceneSpec> trainingScenes({int scale = 1}) =>
    _list('x', 0x7EA93, scale: scale);
List<SceneSpec> trainingScenesV2({int scale = 1}) =>
    _listV2('y', 0x7EA1D, scale: scale);

int _count(SceneGroup g, {required int noPage}) => switch (g) {
  SceneGroup.normal => 80,
  SceneGroup.noPage => noPage,
  _ => 20,
};

List<SceneSpec> _list(String prefix, int seed, {int scale = 1}) {
  final SeededRandom r = SeededRandom(seed);
  return List<SceneSpec>.unmodifiable(<SceneSpec>[
    for (final SceneGroup g in SceneGroup.values)
      // One wrong answer in 60 says little about a limit of 2 percent.
      for (int i = 0; i < scale * _count(g, noPage: 150); i++)
        _lookLikePhone(_scene('$prefix-${g.name}-${i + 1}', g, i, r), i, r),
  ]);
}

List<SceneSpec> _listV2(String prefix, int seed, {int scale = 1}) {
  final SeededRandom r = SeededRandom(seed);
  return List<SceneSpec>.unmodifiable(<SceneSpec>[
    for (final SceneGroup g in SceneGroup.values.take(17))
      for (int i = 0; i < scale * _count(g, noPage: 60); i++)
        _scene('$prefix-${g.name}-${i + 1}', g, i, r),
  ]);
}

/// Desk colours as they come out of a phone camera, before the exposure.
const List<List<int>> _desks = <List<int>>[
  <int>[214, 172, 134], <int>[186, 138, 96], <int>[150, 104, 70], // wood
  <int>[96, 66, 48], <int>[58, 44, 38], // dark wood
  <int>[222, 214, 204], <int>[206, 200, 196], <int>[190, 184, 180], // pale
  <int>[150, 150, 152], <int>[112, 114, 120], <int>[70, 72, 78], // grey
  <int>[38, 38, 42], <int>[92, 112, 132], <int>[126, 58, 52], // dark, blue, red
  <int>[74, 100, 80], //
];

/// Turns a clean scene into one that looks like a phone photo.
SceneSpec _lookLikePhone(SceneSpec s, int i, SeededRandom r) {
  bool chance(double p) => r.nextDouble() < p;
  final double white = r.range(0.93, 1);
  // Paper is seldom neutral next to a warm desk.
  final double tint = r.range(-0.035, 0.035);
  final List<double> paper = <double>[white - tint, white, white + tint];
  List<int> desk = r.pick(_desks);
  double grain = r.range(0.3, 3), streaks = chance(0.5) ? r.range(2, 16) : r.range(0, 3);
  double exposure = r.range(0.42, 0.95);
  TableEdge table = chance(0.25)
      ? TableEdge.values[1 + r.nextInt(3)]
      : TableEdge.none;
  PageKind? page = s.page == PageKind.idCard || s.page == PageKind.receipt
      ? null
      : (chance(0.12) ? PageKind.magazine : null);
  double? fill, contrast;
  int covers = 0, neighbours = 0;
  double shade = chance(0.35) ? r.range(0.05, 0.25) : r.range(0, 0.05);
  double close(double low, double high) => 252 * white * r.range(low, high);

  switch (s.group) {
    case SceneGroup.normal:
      // Clearly darker than the paper, as most desks are.
      desk = _desks[<int>[0, 1, 2, 3, 4, 9, 10, 11, 12, 13][i % 10]];
      fill = r.range(0.4, 0.92);
    case SceneGroup.whiteOnWhite:
      final double v = close(0.82, 0.96);
      desk = <int>[(v * r.range(0.97, 1.02)).round(), v.round(), (v * r.range(0.93, 1.02)).round()];
      streaks = r.range(0, 3);
    case SceneGroup.faintEdge:
      // Almost the same light; a trace of colour or a thin shade is all.
      final double v = close(0.93, 1.02);
      final double warm = r.range(0.03, 0.09);
      desk = <int>[(v * (1 + warm * 0.3)).round().clamp(0, 255), v.round().clamp(0, 255), (v * (1 - warm)).round()];
      grain = r.range(0.2, 1.2);
      streaks = r.range(0, 2);
      fill = r.range(0.4, 0.85);
      shade = r.range(0.03, 0.15);
      if (!chance(0.5)) table = TableEdge.none;
    case SceneGroup.tableEdge:
      desk = i % 3 == 0 ? r.pick(_desks) : _desks[5 + r.nextInt(3)];
      table = TableEdge.values[1 + i % 3];
      fill = r.range(0.3, 0.6);
    case SceneGroup.darkOnDark:
      desk = _desks[<int>[3, 4, 10, 11][i % 4]];
      exposure = r.range(0.7, 1);
    case SceneGroup.magazine:
      page = PageKind.magazine;
      fill = r.range(0.35, 0.9);
    case SceneGroup.coveredEdge:
      covers = 1 + r.nextInt(2);
      fill = r.range(0.5, 0.85);
    case SceneGroup.paperBeside:
      neighbours = 1 + r.nextInt(3);
      fill = r.range(0.45, 0.75);
    case SceneGroup.pattern:
      streaks = r.range(14, 34);
      grain = r.range(2, 8);
    case SceneGroup.noPage:
      // A bare table with its edge in view is the one most like a page.
      if (i.isEven) table = TableEdge.values[1 + i ~/ 2 % 3];
      if (i % 4 < 2) desk = _desks[5 + r.nextInt(3)];
    case SceneGroup.tiny:
      fill = r.range(0.22, 0.36);
    default:
      break;
  }
  final double dim = r.range(0.12, 0.6);
  final List<int> floor = <int>[
    for (int k = 0; k < 3; k++) (r.range(70, 130) * dim + desk[k] * 0.12).round(),
  ];
  // The shade falls to one or two sides, as with a lamp on one side.
  final int dark = r.nextInt(4);
  final List<double> edgeShade = <double>[
    for (int k = 0; k < 4; k++) shade * (k == dark ? 1 : r.range(0, 0.5)),
  ];
  return s.withLook(
    PhotoLook(
      desk: desk,
      paper: paper,
      exposure: exposure,
      grain: grain,
      streaks: streaks,
      edgeShade: edgeShade,
      bow: <double>[for (int k = 0; k < 4; k++) r.range(-0.004, 0.006)],
      table: table,
      tableTurn: r.range(-0.6, 0.6) + r.nextInt(4) * 1.5708,
      tableAt: r.range(0.34, 0.47),
      floor: floor,
      lens: r.range(-0.035, 0.02),
      sharpen: chance(0.6) ? r.range(0.2, 1) : 0,
      farBlur: chance(0.3) ? 2 + r.nextInt(3) : 0,
      colourBlocks: chance(0.8) ? r.range(0.4, 1) : 0,
      glare: chance(0.3) ? r.range(0.1, 0.5) : 0,
      covers: covers,
      neighbours: neighbours,
    ),
    page: page,
    fill: fill,
    contrast: contrast,
    blur: s.group == SceneGroup.blurNoise ? s.blur : 1 + r.nextInt(2),
    noise: s.group == SceneGroup.blurNoise ? s.noise * 0.7 : r.range(0, 2.4),
    shadow: s.group == SceneGroup.faintEdge ? 0 : s.shadow,
  );
}

const List<PageKind> _sheets = <PageKind>[
  PageKind.letter, PageKind.invoice, PageKind.form, PageKind.photoPage,
  PageKind.nearlyBlank, PageKind.framed, //
];

SceneSpec _scene(String id, SceneGroup g, int i, SeededRandom r) {
  bool chance(double p) => r.nextDouble() < p;
  double either(double min, double max) =>
      (chance(0.5) ? 1 : -1) * r.range(min, max);

  PageKind page = PageKind.values[i % 8];
  SceneBackground background =
      SceneBackground.values[r.nextInt(SceneBackground.values.length)];
  double roll = chance(0.15) ? r.range(-40, 40) : r.range(-9, 9);
  double tiltX = r.range(-28, 28), tiltY = r.range(-22, 22);
  double fill = r.range(0.55, 0.94);
  double uneven = chance(0.5) ? r.range(0.1, 0.45) : 0;
  double shadow = chance(0.15) ? r.range(0.15, 0.4) : 0;
  int blur = chance(0.2) ? 1 : 0;
  double noise = chance(0.6) ? r.range(1, 6) : 0;
  double contrast = chance(0.15) ? r.range(0.5, 0.8) : 1;
  double curl = 0, fold = 0, tone = 1;
  CornerProblem corner = CornerProblem.none;
  int props = 0;
  final bool warm = chance(0.5), cast = chance(0.4);
  final double strength = r.range(0.05, 0.22);

  switch (g) {
    case SceneGroup.normal:
      background = <SceneBackground>[
        SceneBackground.darkDesk, SceneBackground.wood, //
      ][i % 2];
    case SceneGroup.whiteOnWhite:
      background = SceneBackground.whiteDesk;
      page = _sheets[i % _sheets.length];
    case SceneGroup.shadow:
      shadow = r.range(0.35, 0.65);
    case SceneGroup.darkOnDark:
      background = SceneBackground.darkDesk;
      page = _sheets[i % _sheets.length];
      tone = r.range(0.3, 0.5);
    case SceneGroup.pattern:
      background = i.isEven ? SceneBackground.wood : SceneBackground.cloth;
    case SceneGroup.clutter:
      background = SceneBackground.clutter;
      props = 1 + r.nextInt(3);
    case SceneGroup.innerFrame:
      page = PageKind.framed;
      background = SceneBackground.values[i % 4];
    case SceneGroup.twoPages:
      page = _sheets[i % _sheets.length];
      fill = r.range(0.4, 0.47);
      roll = r.range(-8, 8);
      background = SceneBackground.values[i % 4];
    case SceneGroup.cornerHidden:
      corner = i.isEven ? CornerProblem.cutOff : CornerProblem.covered;
    case SceneGroup.curled:
      if (i.isEven) {
        curl = either(0.015, 0.045);
      } else {
        fold = r.range(0.07, 0.18);
      }
      background = SceneBackground.values[i % 4];
    case SceneGroup.strongAngle:
      tiltX = either(32, 48);
      tiltY = r.range(-30, 30);
      background = SceneBackground.values[i % 4];
    case SceneGroup.fillsPhoto:
      fill = r.range(0.97, 1.22);
      roll = r.range(-4, 4);
      tiltX = r.range(-10, 10);
      tiltY = r.range(-10, 10);
    case SceneGroup.tiny:
      fill = r.range(0.2, 0.34);
      background = SceneBackground.values[i % 4];
    case SceneGroup.receipt:
      page = PageKind.receipt;
      background = SceneBackground.values[i % 4];
    case SceneGroup.idCard:
      page = PageKind.idCard;
      fill = r.range(0.4, 0.9);
      background = SceneBackground.values[i % 4];
    case SceneGroup.blurNoise:
      blur = 2 + r.nextInt(3);
      noise = r.range(6, 14);
    case SceneGroup.noPage:
      background = SceneBackground.values[i % SceneBackground.values.length];
      props = i % 3 == 0 ? 1 + r.nextInt(2) : 0;
      shadow = chance(0.4) ? r.range(0.2, 0.6) : 0;
    case SceneGroup.tableEdge:
    case SceneGroup.faintEdge:
    case SceneGroup.magazine:
    case SceneGroup.coveredEdge:
    case SceneGroup.paperBeside:
      page = _sheets[i % _sheets.length];
  }
  final bool wide = g != SceneGroup.receipt && chance(0.2);
  return SceneSpec(
    id: id,
    seed: r.next32(),
    group: g,
    page: page,
    background: background,
    width: wide ? 1600 : 1200,
    height: wide ? 1200 : 1600,
    roll: roll,
    tiltX: tiltX,
    tiltY: tiltY,
    fill: fill,
    unevenLight: uneven,
    shadow: shadow,
    castRed: !cast ? 1 : (warm ? 1 : 1 - strength),
    castBlue: !cast ? 1 : (warm ? 1 - strength : 1),
    blur: blur,
    noise: noise,
    contrast: contrast,
    curl: curl,
    fold: fold,
    corner: corner,
    paperTone: tone,
    props: props,
    secondPage: g == SceneGroup.twoPages,
    jpegQuality: 60 + r.nextInt(36),
  );
}
