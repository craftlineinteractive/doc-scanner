import 'dart:io';
import 'dart:typed_data';

/// Writes real PNG files of any colour type, independent of the engine.
///
/// [pixel] gives the stored samples of one pixel (0 to 255); 16-bit files
/// repeat each value, so 200 becomes 200 * 257.
Uint8List writePng(
  int width,
  int height, {
  required int colourType,
  required List<int> Function(int x, int y) pixel,
  int depth = 8,
  List<int>? palette,
  List<int>? transparency,
  Uint8List? exif,
}) {
  final BytesBuilder raw = BytesBuilder();
  for (int y = 0; y < height; y++) {
    raw.addByte(0);
    for (int x = 0; x < width; x++) {
      for (final int v in pixel(x, y)) {
        raw.addByte(v);
        if (depth == 16) raw.addByte(v);
      }
    }
  }
  final BytesBuilder out = BytesBuilder()
    ..add(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> body) {
    final List<int> tagged = <int>[...type.codeUnits, ...body];
    final ByteData ends = ByteData(8)
      ..setUint32(0, body.length)
      ..setUint32(4, _crc(tagged));
    out
      ..add(ends.buffer.asUint8List(0, 4))
      ..add(tagged)
      ..add(ends.buffer.asUint8List(4, 4));
  }

  final ByteData size = ByteData(8)
    ..setUint32(0, width)
    ..setUint32(4, height);
  chunk('IHDR', <int>[...size.buffer.asUint8List(), depth, colourType, 0, 0, 0]);
  if (exif != null) chunk('eXIf', exif);
  if (palette != null) chunk('PLTE', palette);
  if (transparency != null) chunk('tRNS', transparency);
  chunk('IDAT', zlib.encode(raw.takeBytes()));
  chunk('IEND', <int>[]);
  return out.takeBytes();
}

int _crc(List<int> data) {
  int c = 0xFFFFFFFF;
  for (final int b in data) {
    c ^= b;
    for (int k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}

/// Puts metadata segments right after the start of a real JPEG.
Uint8List withSegments(
  Uint8List jpeg, {
  Uint8List? exif,
  Uint8List? icc,
}) {
  final BytesBuilder out = BytesBuilder()..add(jpeg.sublist(0, 2));
  void segment(int marker, List<int> body) => out.add(<int>[
    0xFF, marker, (body.length + 2) >> 8, (body.length + 2) & 255, ...body, //
  ]);
  if (exif != null) segment(0xE1, <int>[...'Exif'.codeUnits, 0, 0, ...exif]);
  if (icc != null) {
    segment(0xE2, <int>[...'ICC_PROFILE'.codeUnits, 0, 1, 1, ...icc]);
  }
  out.add(jpeg.sublist(2));
  return out.takeBytes();
}
