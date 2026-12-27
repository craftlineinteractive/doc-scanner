import 'dart:math' as math;
import 'dart:typed_data';

import 'image_header.dart';

/// Reads type, size, orientation and colour profile from the first bytes.
///
/// Returns `null` when the bytes are not a known image type, or when the
/// header is damaged. Nothing is decoded, so this is safe for hostile files.
ImageHeader? readImageHeader(Uint8List bytes) {
  try {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return _Jpeg(bytes).read();
    }
    final ByteData d = ByteData.sublistView(bytes);
    if (d.getUint32(0) == 0x89504E47 && d.getUint32(4) == 0x0D0A1A0A) {
      return _png(bytes, d);
    }
    if (_tag(bytes, 0) == 'RIFF' && _tag(bytes, 8) == 'WEBP') {
      return _webp(bytes, d);
    }
    if (_tag(bytes, 4) == 'ftyp' && _heifBrands.contains(_tag(bytes, 8))) {
      return ImageHeader(
        format: ScanImageFormat.heif,
        width: 0,
        height: 0,
        byteLength: bytes.length,
      );
    }
    return null;
  } on RangeError {
    return null;
  }
}

const Set<String> _heifBrands = <String>{
  'heic', 'heix', 'heim', 'heis', 'hevc', 'mif1', 'msf1', 'avif', //
};

String _tag(Uint8List b, int at) => String.fromCharCodes(b, at, at + 4);

/// Orientation from a TIFF block, or 1 when it is missing or nonsense.
int readExifOrientation(Uint8List tiff) {
  try {
    final int? value = _exifNumber(tiff, 0x0112, inPhotoPart: false);
    return value != null && value >= 1 && value <= 8 ? value : 1;
  } on RangeError {
    return 1;
  }
}

/// Focal length in millimetres as on a 35 mm film camera, or `null`.
int? readExifFocal35(Uint8List tiff) {
  try {
    final int? value = _exifNumber(tiff, 0xA405, inPhotoPart: true);
    return value != null && value >= 8 && value <= 600 ? value : null;
  } on RangeError {
    return null;
  }
}

/// A film frame is 43.27 mm from corner to corner.
double? _focalOf(int? film, int width, int height) {
  if (film == null || width <= 0 || height <= 0) return null;
  final double long = math.max(width, height).toDouble();
  return film * math.sqrt(width * width + height * height * 1.0) / long / 43.27;
}

int? _exifNumber(Uint8List tiff, int tag, {required bool inPhotoPart}) {
  final ByteData d = ByteData.sublistView(tiff);
  final Endian e = switch (d.getUint16(0)) {
    0x4949 => Endian.little,
    0x4D4D => Endian.big,
    _ => throw RangeError('not TIFF'),
  };
  if (d.getUint16(2, e) != 42) return null;
  int? find(int list, int wanted) {
    final int count = d.getUint16(list, e);
    for (int i = 0; i < count; i++) {
      final int at = list + 2 + i * 12;
      if (d.getUint16(at, e) != wanted) continue;
      // Written as SHORT; a few apps use LONG.
      return d.getUint16(at + 2, e) == 4
          ? d.getUint32(at + 8, e)
          : d.getUint16(at + 8, e);
    }
    return null;
  }

  final int first = d.getUint32(4, e);
  if (!inPhotoPart) return find(first, tag);
  final int? part = find(first, 0x8769);
  return part == null ? null : find(part, tag);
}

class _Jpeg {
  _Jpeg(this.b);
  final Uint8List b;

  int _u16(int at) => (b[at] << 8) | b[at + 1];

  ImageHeader? read() {
    int orientation = 1;
    int? film;
    bool sawExif = false;
    final Map<int, Uint8List> icc = <int, Uint8List>{};
    int? frameAt;
    int marker = 0;
    int at = 2;
    while (at + 4 <= b.length) {
      if (b[at] != 0xFF) return null;
      final int m = b[at + 1];
      if (m == 0xFF) {
        at++;
        continue;
      }
      if (m == 0xD9) return null;
      final int length = _u16(at + 2);
      if (length < 2 || at + 2 + length > b.length) break;
      final int body = at + 4;
      final int end = at + 2 + length;
      if (m == 0xE1 && !sawExif && length >= 16 && _is(body, 'Exif')) {
        // The first EXIF block wins, as in other apps.
        sawExif = true;
        final Uint8List tiff = Uint8List.sublistView(b, body + 6, end);
        orientation = readExifOrientation(tiff);
        film = readExifFocal35(tiff);
      } else if (m == 0xE2 && length > 16 && _is(body, 'ICC_PROFILE')) {
        icc[b[body + 12]] = Uint8List.sublistView(b, body + 14, end);
      } else if (m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC) {
        frameAt = body;
        marker = m;
      } else if (m == 0xDA) {
        at = end;
        break;
      }
      at = end;
    }
    if (frameAt == null) return null;
    final int height = _u16(frameAt + 1);
    final int width = _u16(frameAt + 3);
    final int components = b[frameAt + 5];
    final bool progressive = (marker & 0x03) == 2;
    return ImageHeader(
      format: ScanImageFormat.jpeg,
      width: width,
      height: height,
      byteLength: b.length,
      orientation: orientation,
      focal: _focalOf(film, width, height),
      channels: components,
      bitDepth: b[frameAt],
      isProgressive: progressive,
      coefficientBytes: progressive
          ? _coefficientBytes(frameAt, width, height, components)
          : 0,
      isComplete: _hasEnd(at),
      iccProfile: _join(icc),
    );
  }

  bool _is(int at, String text) {
    for (int i = 0; i < text.length; i++) {
      if (b[at + i] != text.codeUnitAt(i)) return false;
    }
    return true;
  }

  /// Two bytes per stored sample, for all components.
  int _coefficientBytes(int frameAt, int width, int height, int components) {
    int maxH = 1, maxV = 1, sum = 0;
    for (int i = 0; i < components; i++) {
      final int hv = b[frameAt + 7 + i * 3];
      final int h = hv >> 4, v = hv & 15;
      if (h > maxH) maxH = h;
      if (v > maxV) maxV = v;
      sum += h * v;
    }
    return width * height * sum * 2 ~/ (maxH * maxV);
  }

  /// In picture data 0xFF is always followed by 0, so FF D9 is the real end.
  /// Anything after it, such as a motion photo's video, is ignored.
  bool _hasEnd(int from) {
    for (int i = from; i + 1 < b.length; i++) {
      if (b[i] == 0xFF && b[i + 1] == 0xD9) return true;
    }
    return false;
  }

  static Uint8List? _join(Map<int, Uint8List> parts) {
    if (parts.isEmpty) return null;
    final BytesBuilder out = BytesBuilder(copy: false);
    for (final int key in parts.keys.toList()..sort()) {
      out.add(parts[key]!);
    }
    return out.takeBytes();
  }
}

ImageHeader? _png(Uint8List b, ByteData d) {
  if (b.length < 33 || _tag(b, 12) != 'IHDR') return null;
  final int colourType = b[25];
  bool transparent = colourType == 4 || colourType == 6;
  int orientation = 1;
  bool complete = false;
  List<int>? icc;
  int at = 8;
  while (at + 12 <= b.length) {
    final int length = d.getUint32(at);
    final String type = _tag(b, at + 4);
    final int end = at + 8 + length;
    if (end + 4 > b.length) break;
    if (type == 'IEND') {
      complete = true;
      break;
    }
    final Uint8List body = Uint8List.sublistView(b, at + 8, end);
    if (type == 'tRNS') transparent = true;
    if (type == 'eXIf') orientation = readExifOrientation(body);
    // Name, zero, compression method, then the deflated profile.
    if (type == 'iCCP') {
      final int nameEnd = body.indexOf(0);
      if (nameEnd >= 0) icc = Uint8List.sublistView(body, nameEnd + 2);
    }
    at = end + 4;
  }
  return ImageHeader(
    format: ScanImageFormat.png,
    width: d.getUint32(16),
    height: d.getUint32(20),
    byteLength: b.length,
    orientation: orientation,
    channels: transparent ? 4 : 3,
    bitDepth: b[24],
    isComplete: complete,
    iccProfile: icc,
  );
}

ImageHeader? _webp(Uint8List b, ByteData d) {
  int? width, height;
  bool alpha = false;
  int orientation = 1;
  List<int>? icc;
  int at = 12;
  while (at + 8 <= b.length) {
    final String type = _tag(b, at);
    final int length = d.getUint32(at + 4, Endian.little);
    final int body = at + 8;
    int u24(int o) => b[o] | (b[o + 1] << 8) | (b[o + 2] << 16);
    if (type == 'VP8X') {
      alpha = (b[body] & 0x10) != 0;
      width = u24(body + 4) + 1;
      height = u24(body + 7) + 1;
    } else if (type == 'VP8L' && width == null) {
      final int bits = d.getUint32(body + 1, Endian.little);
      width = (bits & 0x3FFF) + 1;
      height = ((bits >> 14) & 0x3FFF) + 1;
      alpha = (bits & 0x10000000) != 0;
    } else if (type == 'VP8 ' && width == null) {
      width = d.getUint16(body + 6, Endian.little) & 0x3FFF;
      height = d.getUint16(body + 8, Endian.little) & 0x3FFF;
    }
    final int end = body + length;
    if (end > b.length) break;
    if (type == 'ICCP') icc = Uint8List.sublistView(b, body, end);
    if (type == 'EXIF') {
      // Some writers put the JPEG "Exif" prefix in front.
      final bool prefixed = length > 6 && _tag(b, body) == 'Exif';
      orientation = readExifOrientation(
        Uint8List.sublistView(b, prefixed ? body + 6 : body, end),
      );
    }
    at = end + (length & 1);
  }
  if (width == null || height == null) return null;
  return ImageHeader(
    format: ScanImageFormat.webp,
    width: width,
    height: height,
    byteLength: b.length,
    orientation: orientation,
    channels: alpha ? 4 : 3,
    isComplete: d.getUint32(4, Endian.little) + 8 <= b.length + 1,
    iccProfile: icc,
  );
}
