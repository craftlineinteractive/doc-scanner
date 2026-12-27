import 'dart:math' as math;
import 'dart:typed_data';

/// Turns pixels of a camera colour profile (Display P3, Adobe RGB...) into sRGB.
///
/// Handles profiles made of three primaries and a curve per channel, which is
/// what phones and cameras write. [parse] returns `null` for other profiles and
/// for sRGB itself; those pixels are used as they are.
class IccToSrgb {
  const IccToSrgb({required this.toLinear, required this.matrix});

  static IccToSrgb? parse(Uint8List icc) {
    try {
      final ByteData d = ByteData.sublistView(icc);
      if (icc.length < 132 ||
          _tag(icc, 36) != 'acsp' ||
          _tag(icc, 16) != 'RGB ') {
        return null;
      }
      final Map<String, (int, int)> tags = <String, (int, int)>{};
      final int count = d.getUint32(128);
      if (count > 200) return null;
      for (int i = 0; i < count; i++) {
        final int at = 132 + i * 12;
        tags[_tag(icc, at)] = (d.getUint32(at + 4), d.getUint32(at + 8));
      }
      final List<double> toXyz = List<double>.filled(9, 0);
      final List<Float64List> curves = <Float64List>[];
      for (int c = 0; c < 3; c++) {
        final (int, int)? xyz = tags['${'rgb'[c]}XYZ'];
        final (int, int)? trc = tags['${'rgb'[c]}TRC'];
        if (xyz == null || trc == null) return null;
        for (int row = 0; row < 3; row++) {
          toXyz[row * 3 + c] = d.getInt32(xyz.$1 + 8 + row * 4) / 65536;
        }
        final Float64List? curve = _curve(icc, d, trc.$1);
        if (curve == null) return null;
        curves.add(curve);
      }
      final Float64List matrix = Float64List(9);
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          double sum = 0;
          for (int k = 0; k < 3; k++) {
            sum += _xyzD50ToSrgb[row * 3 + k] * toXyz[k * 3 + col];
          }
          matrix[row * 3 + col] = sum;
        }
      }
      final IccToSrgb result = IccToSrgb(toLinear: curves, matrix: matrix);
      return result._changesColour ? result : null;
    } on RangeError {
      return null;
    }
  }

  /// Linear light (0 to 1) for each stored value 0 to 255: red, green, blue.
  final List<Float64List> toLinear;

  /// Row by row, linear profile RGB to linear sRGB.
  final Float64List matrix;

  /// sRGB value of one stored colour.
  (int, int, int) convert(int r, int g, int b) {
    final double lr = toLinear[0][r], lg = toLinear[1][g], lb = toLinear[2][b];
    int out(int row) => encodeSrgb(
      matrix[row] * lr + matrix[row + 1] * lg + matrix[row + 2] * lb,
    );
    return (out(0), out(3), out(6));
  }

  bool get _changesColour {
    for (final (int, int, int) c in const <(int, int, int)>[
      (230, 40, 40), (40, 200, 60), (50, 60, 220), (128, 128, 128), //
    ]) {
      final (int, int, int) s = convert(c.$1, c.$2, c.$3);
      if ((s.$1 - c.$1).abs() > 1 ||
          (s.$2 - c.$2).abs() > 1 ||
          (s.$3 - c.$3).abs() > 1) {
        return true;
      }
    }
    return false;
  }

  static int encodeSrgb(double linear) {
    final double v = linear.clamp(0.0, 1.0);
    final double e = v <= 0.0031308
        ? v * 12.92
        : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
    return (e * 255).round();
  }

  static const List<double> _xyzD50ToSrgb = <double>[
    3.1338561, -1.6168667, -0.4906146, //
    -0.9787684, 1.9161415, 0.0334540, //
    0.0719453, -0.2289914, 1.4052427, //
  ];

  static String _tag(Uint8List b, int at) => String.fromCharCodes(b, at, at + 4);

  static Float64List? _curve(Uint8List icc, ByteData d, int at) {
    final String type = _tag(icc, at);
    double Function(double) f;
    if (type == 'curv') {
      final int n = d.getUint32(at + 8);
      if (n == 0) {
        f = (double x) => x;
      } else if (n == 1) {
        final double gamma = d.getUint16(at + 12) / 256;
        f = (double x) => math.pow(x, gamma).toDouble();
      } else {
        d.getUint16(at + 12 + (n - 1) * 2);
        f = (double x) {
          final double pos = x * (n - 1);
          final int i = math.min(pos.floor(), n - 2);
          final int a = d.getUint16(at + 12 + i * 2);
          final int b = d.getUint16(at + 14 + i * 2);
          return (a + (b - a) * (pos - i)) / 65535;
        };
      }
    } else if (type == 'para') {
      final int kind = d.getUint16(at + 8);
      if (kind > 4) return null;
      final List<double> p = <double>[
        for (int i = 0; i < const <int>[1, 3, 4, 5, 7][kind]; i++)
          d.getInt32(at + 12 + i * 4) / 65536,
      ];
      final double g = p[0];
      final double a = kind > 0 ? p[1] : 1, b = kind > 0 ? p[2] : 0;
      final double c = switch (kind) { 2 => p[3], 3 || 4 => p[3], _ => 0 };
      final double cut = kind >= 3 ? p[4] : (kind > 0 ? -b / a : 0);
      f = (double x) {
        final double curve = math.pow(math.max(0, a * x + b), g).toDouble();
        return switch (kind) {
          0 => math.pow(x, g).toDouble(),
          1 => x >= cut ? curve : 0,
          2 => x >= cut ? curve + c : c,
          3 => x >= cut ? curve : c * x,
          _ => x >= cut ? curve + p[5] : c * x + p[6],
        };
      };
    } else {
      return null;
    }
    return Float64List.fromList(<double>[
      for (int i = 0; i < 256; i++) f(i / 255).clamp(0.0, 1.0),
    ]);
  }
}
