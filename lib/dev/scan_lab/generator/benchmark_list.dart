import 'scene_spec.dart';
import 'seeded_random.dart';

/// Version of the fixed list. Raise it whenever a scene changes; results are
/// only comparable within one version.
const int kBenchmarkVersion = 1;

/// Scenes that may be looked at while choosing settings.
final List<SceneSpec> kTuningScenes = List<SceneSpec>.unmodifiable(
  _build('t', 0x51A2, 70),
);

/// Scenes for reports only. Never choose a setting by looking at these.
final List<SceneSpec> kHeldOutScenes = List<SceneSpec>.unmodifiable(
  _build('h', 0xC0DE77, 70),
);

/// Covers every page on every background twice per 70 scenes; the rest of each
/// scene is drawn from fixed ranges.
List<SceneSpec> _build(String prefix, int seed, int count) {
  final SeededRandom r = SeededRandom(seed);
  return <SceneSpec>[
    for (int i = 0; i < count; i++) _scene('$prefix${i + 1}', i, r),
  ];
}

SceneSpec _scene(String id, int i, SeededRandom r) {
  bool chance(double p) => r.nextDouble() < p;
  final bool warm = chance(0.5);
  final bool cast = chance(0.4);
  final double strength = r.range(0.05, 0.22);
  return SceneSpec(
    id: id,
    seed: r.next32(),
    page: PageKind.values[i % PageKind.values.length],
    background: SceneBackground
        .values[(i ~/ PageKind.values.length) % SceneBackground.values.length],
    roll: chance(0.15) ? r.range(-40, 40) : r.range(-9, 9),
    tiltX: r.range(-28, 28),
    tiltY: r.range(-22, 22),
    fill: r.range(0.55, 0.94),
    unevenLight: chance(0.6) ? r.range(0.1, 0.5) : 0,
    shadow: chance(0.4) ? r.range(0.2, 0.6) : 0,
    castRed: !cast ? 1 : (warm ? 1 : 1 - strength),
    castBlue: !cast ? 1 : (warm ? 1 - strength : 1),
    blur: chance(0.3) ? 1 + r.nextInt(3) : 0,
    noise: chance(0.6) ? r.range(1, 9) : 0,
    contrast: chance(0.2) ? r.range(0.45, 0.8) : 1,
    curl: chance(0.25) ? r.range(-0.03, 0.03) : 0,
    corner: chance(0.08)
        ? CornerProblem.cutOff
        : (chance(0.08) ? CornerProblem.covered : CornerProblem.none),
    jpegQuality: 60 + r.nextInt(36),
  );
}
