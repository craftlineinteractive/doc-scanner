import 'dart:io';
import 'dart:typed_data';

/// Small hand-made image files for the header tests. The picture data is not
/// real; only the structure is.
Uint8List tiff({required int orientation, bool big = false, bool long = false}) {
  final ByteData d = ByteData(26);
  final Endian e = big ? Endian.big : Endian.little;
  d.setUint16(0, big ? 0x4D4D : 0x4949);
  d.setUint16(2, 42, e);
  d.setUint32(4, 8, e);
  d.setUint16(8, 1, e);
  d.setUint16(10, 0x0112, e);
  d.setUint16(12, long ? 4 : 3, e);
  d.setUint32(14, 1, e);
  long ? d.setUint32(18, orientation, e) : d.setUint16(18, orientation, e);
  return d.buffer.asUint8List();
}

/// A TIFF block as cameras write it: orientation, then a list for the photo
/// with the focal length as on a 35 mm camera.
Uint8List tiffWithFocal(int millimetres, {int orientation = 1}) {
  final ByteData d = ByteData(56);
  const Endian e = Endian.little;
  void entry(int at, int tag, int type, int value) {
    d.setUint16(at, tag, e);
    d.setUint16(at + 2, type, e);
    d.setUint32(at + 4, 1, e);
    d.setUint32(at + 8, value, e);
  }

  d.setUint16(0, 0x4949);
  d.setUint16(2, 42, e);
  d.setUint32(4, 8, e);
  d.setUint16(8, 2, e);
  entry(10, 0x0112, 3, orientation);
  entry(22, 0x8769, 4, 38);
  d.setUint16(38, 1, e);
  entry(40, 0xA405, 3, millimetres);
  return d.buffer.asUint8List();
}

List<int> _segment(int marker, List<int> body) => <int>[
  0xFF, marker, (body.length + 2) >> 8, (body.length + 2) & 255, ...body, //
];

Uint8List jpeg({
  int width = 4000,
  int height = 3000,
  int components = 3,
  bool progressive = false,
  Uint8List? exif,
  List<Uint8List> icc = const <Uint8List>[],
  bool end = true,
  List<int> after = const <int>[],
}) {
  return Uint8List.fromList(<int>[
    0xFF, 0xD8,
    if (exif != null) ..._segment(0xE1, <int>[...'Exif'.codeUnits, 0, 0, ...exif]),
    for (int i = icc.length - 1; i >= 0; i--)
      ..._segment(0xE2, <int>[
        ...'ICC_PROFILE'.codeUnits, 0, i + 1, icc.length, ...icc[i], //
      ]),
    ..._segment(progressive ? 0xC2 : 0xC0, <int>[
      8, height >> 8, height & 255, width >> 8, width & 255, components,
      for (int i = 0; i < components; i++) ...<int>[i + 1, i == 0 ? 0x22 : 0x11, 0],
    ]),
    ..._segment(0xDA, <int>[components, 1, 0, 0]),
    1, 2, 0xFF, 0, 3,
    if (end) ...<int>[0xFF, 0xD9],
    ...after,
  ]);
}

Uint8List png({
  int width = 300,
  int height = 200,
  int colourType = 2,
  int depth = 8,
  Uint8List? exif,
  Uint8List? icc,
  bool end = true,
}) {
  List<int> chunk(String type, List<int> body) {
    final ByteData n = ByteData(4)..setUint32(0, body.length);
    return <int>[
      ...n.buffer.asUint8List(), ...type.codeUnits, ...body, 0, 0, 0, 0, //
    ];
  }

  final ByteData size = ByteData(8)
    ..setUint32(0, width)
    ..setUint32(4, height);
  return Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    ...chunk('IHDR', <int>[...size.buffer.asUint8List(), depth, colourType, 0, 0, 0]),
    if (icc != null) ...chunk('iCCP', <int>[...'p'.codeUnits, 0, 0, ...zlib.encode(icc)]),
    if (exif != null) ...chunk('eXIf', exif),
    ...chunk('IDAT', <int>[1, 2, 3]),
    if (end) ...chunk('IEND', <int>[]),
  ]);
}

/// Three primaries (D50) and a gamma curve, like a real camera profile.
Uint8List iccProfile(List<double> primaries, {double gamma = 2.2}) {
  final ByteData d = ByteData(132 + 72 + 60 + 16);
  void text(int at, String s) {
    for (int i = 0; i < 4; i++) {
      d.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  // A complete header: colour software ignores a profile without one.
  d.setUint32(0, d.lengthInBytes);
  d.setUint32(8, 0x02400000);
  text(12, 'mntr');
  text(16, 'RGB ');
  text(20, 'XYZ ');
  text(36, 'acsp');
  d.setUint32(68, 0xF6D6);
  d.setUint32(72, 0x10000);
  d.setUint32(76, 0xD32D);
  d.setUint32(128, 6);
  const int data = 132 + 72;
  for (int c = 0; c < 3; c++) {
    text(132 + c * 12, '${'rgb'[c]}XYZ');
    d.setUint32(136 + c * 12, data + c * 20);
    d.setUint32(140 + c * 12, 20);
    text(168 + c * 12, '${'rgb'[c]}TRC');
    d.setUint32(172 + c * 12, data + 60);
    d.setUint32(176 + c * 12, 14);
    text(data + c * 20, 'XYZ ');
    for (int k = 0; k < 3; k++) {
      d.setInt32(data + c * 20 + 8 + k * 4, (primaries[c * 3 + k] * 65536).round());
    }
  }
  text(data + 60, 'curv');
  d.setUint32(data + 68, 1);
  d.setUint16(data + 72, (gamma * 256).round());
  return d.buffer.asUint8List();
}

/// Display P3 primaries, as in the profile phones embed.
const List<double> kP3Primaries = <double>[
  0.51512, 0.24120, -0.00105, 0.29198, 0.69225, 0.04189, 0.15710, 0.06657, //
  0.78407,
];

const List<double> kSrgbPrimaries = <double>[
  0.43607, 0.22249, 0.01392, 0.38515, 0.71687, 0.09708, 0.14307, 0.06061, //
  0.71410,
];
