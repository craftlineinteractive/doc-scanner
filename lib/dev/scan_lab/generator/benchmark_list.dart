import 'scene_spec.dart';
import 'seeded_random.dart';

/// Version of the fixed lists. Raise it whenever a scene or the way it is drawn
/// changes; results are only comparable within one version.
const int kBenchmarkVersion = 2;

const int _normalCount = 80;
const int _hardCount = 20;
const int _noPageCount = 60;

/// Scenes that may be looked at while choosing settings.
final List<SceneSpec> kTuningScenes = _list('t', 0x51A2);

/// Scenes for reports only. Never choose a setting by looking at these.
final List<SceneSpec> kHeldOutScenes = _list('h', 0xC0DE77);

/// Scenes for fitting weights; never part of a report.
List<SceneSpec> trainingScenes({int scale = 1}) =>
    _list('x', 0x7EA1D, scale: scale);

List<SceneSpec> _list(String prefix, int seed, {int scale = 1}) {
  final SeededRandom r = SeededRandom(seed);
  final List<SceneSpec> scenes = <SceneSpec>[];
  for (final SceneGroup g in SceneGroup.values) {
    final int count =
        scale *
        switch (g) {
          SceneGroup.normal => _normalCount,
          SceneGroup.noPage => _noPageCount,
          _ => _hardCount,
        };
    for (int i = 0; i < count; i++) {
      scenes.add(_scene('$prefix-${g.name}-${i + 1}', g, i, r));
    }
  }
  return List<SceneSpec>.unmodifiable(scenes);
}

const List<PageKind> _sheets = <PageKind>[
  PageKind.letter, PageKind.invoice, PageKind.form, PageKind.photoPage,
  PageKind.nearlyBlank, PageKind.framed, //
];

SceneSpec _scene(String id, SceneGroup g, int i, SeededRandom r) {
  bool chance(double p) => r.nextDouble() < p;
  double either(double min, double max) =>
      (chance(0.5) ? 1 : -1) * r.range(min, max);

  PageKind page = PageKind.values[i % PageKind.values.length];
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
