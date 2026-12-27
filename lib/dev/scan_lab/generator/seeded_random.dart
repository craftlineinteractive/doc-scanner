/// Small fixed generator (mulberry32), so test pages never change with a new
/// Dart version. `dart:math` does not promise that for its `Random`.
class SeededRandom {
  SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  static int _mul32(int a, int b) {
    final int low = (a & 0xFFFF) * b;
    final int high = ((a >> 16) * b) & 0xFFFF;
    return (low + (high << 16)) & 0xFFFFFFFF;
  }

  int next32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = _state;
    t = _mul32(t ^ (t >> 15), t | 1);
    t ^= (t + _mul32(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >> 14)) & 0xFFFFFFFF;
  }

  /// 0 up to but not including 1.
  double nextDouble() => next32() / 4294967296;
  double range(double min, double max) => min + (max - min) * nextDouble();
  int nextInt(int max) => next32() % max;
  T pick<T>(List<T> items) => items[nextInt(items.length)];
}
