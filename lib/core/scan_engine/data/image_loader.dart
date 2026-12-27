import 'dart:io';
import 'dart:typed_data';

import 'package:dartcv4/dartcv.dart' as cv;

import '../domain/decode_plan.dart';
import '../domain/icc_to_srgb.dart';
import '../domain/image_header.dart';
import '../domain/image_header_reader.dart';
import '../domain/scan_failure.dart';
import '../domain/scan_request.dart';
import 'native_scope.dart';

/// Called between stages; throws when the work was cancelled.
typedef Checkpoint = Future<void> Function();

/// Throws `engineUnavailable` when the native library is not there.
///
/// Dart looks a native function up on its first call and throws an
/// [ArgumentError] when that fails, so one harmless call is enough.
void requireNativeLibrary() {
  try {
    cv.openCvVersion();
  } on ArgumentError {
    throw const ScanException(ScanFailure.engineUnavailable);
  }
}

/// Reads the bytes of [source], refusing oversized files before opening them.
Uint8List readSource(ImageSource source) {
  final Uint8List bytes;
  switch (source) {
    case BytesImageSource(bytes: final Uint8List b):
      bytes = b;
    case FileImageSource(:final String path):
      try {
        final File file = File(path);
        if (file.lengthSync() > kScanMaxFileBytes) {
          throw const ScanException(ScanFailure.tooLarge);
        }
        bytes = file.readAsBytesSync();
      } on FileSystemException {
        throw const ScanException(ScanFailure.unreadable);
      }
  }
  if (bytes.isEmpty) throw const ScanException(ScanFailure.empty);
  if (bytes.length > kScanMaxFileBytes) {
    throw const ScanException(ScanFailure.tooLarge);
  }
  return bytes;
}

/// Header of [bytes], or a typed failure.
ImageHeader requireHeader(Uint8List bytes) {
  final ImageHeader? header = readImageHeader(bytes);
  if (header == null) {
    final bool looksKnown =
        bytes.length > 3 &&
        ((bytes[0] == 0xFF && bytes[1] == 0xD8) ||
            (bytes[0] == 0x89 && bytes[1] == 0x50));
    throw ScanException(
      looksKnown ? ScanFailure.damaged : ScanFailure.unsupportedFormat,
    );
  }
  return header;
}

/// Decodes [source] upright, in sRGB, on white, no longer than the target.
///
/// The JPEG that comes out has no EXIF, no location and no colour profile.
Future<EngineImage> loadImage(
  ImageSource source,
  ScanTarget target,
  Checkpoint checkpoint,
) async {
  final Stopwatch watch = Stopwatch()..start();
  final List<StageTiming> timings = <StageTiming>[];
  void lap(String stage) {
    timings.add(StageTiming(stage, watch.elapsedMicroseconds));
    watch.reset();
  }

  final Uint8List bytes = readSource(source);
  final ImageHeader header = requireHeader(bytes);
  final DecodePlan plan = DecodePlan.of(header, target.longSide);
  lap('read');
  requireNativeLibrary();
  await checkpoint();

  final NativeScope scope = NativeScope();
  try {
    cv.Mat image = _decode(bytes, header, plan, scope);
    lap('decode');
    await checkpoint();

    image = _to8BitOnWhite(image, scope);
    if (image.cols != plan.outWidth || image.rows != plan.outHeight) {
      image = _replace(
        scope,
        image,
        cv.resize(image, (
          plan.outWidth,
          plan.outHeight,
        ), interpolation: cv.INTER_AREA),
      );
    }
    if (image.channels != 3) {
      image = _replace(
        scope,
        image,
        cv.cvtColor(
          image,
          image.channels == 4 ? cv.COLOR_BGRA2BGR : cv.COLOR_GRAY2BGR,
        ),
      );
    }
    lap('resize');
    await checkpoint();

    _toSrgb(image, header);
    image = _upright(image, header.orientation, scope);
    lap('colour and turn');
    await checkpoint();

    final Uint8List jpeg = encodeJpeg(image, target.quality);
    lap('encode');
    return EngineImage(
      jpeg: jpeg,
      width: image.cols,
      height: image.rows,
      sourceFormat: header.format,
      sourceWidth: header.uprightWidth,
      sourceHeight: header.uprightHeight,
      timings: timings,
    );
  } on cv.CvException {
    throw const ScanException(ScanFailure.damaged);
  } finally {
    scope.close();
  }
}

/// JPEG of raw red, green, blue pixels.
Uint8List pixelsToJpeg(Uint8List rgb, int width, int height, int quality) {
  if (rgb.length != width * height * 3) {
    throw const ScanException(ScanFailure.internal);
  }
  final NativeScope scope = NativeScope();
  try {
    final cv.Mat image = scope.keep(
      cv.Mat.zeros(height, width, cv.MatType.CV_8UC3),
    );
    final Uint8List p = image.data;
    for (int i = 0; i < rgb.length; i += 3) {
      p[i] = rgb[i + 2];
      p[i + 1] = rgb[i + 1];
      p[i + 2] = rgb[i];
    }
    return encodeJpeg(image, quality);
  } finally {
    scope.close();
  }
}

/// JPEG bytes of [image], without metadata.
Uint8List encodeJpeg(cv.Mat image, int quality) {
  final cv.VecI32 params = cv.VecI32.fromList(<int>[
    cv.IMWRITE_JPEG_QUALITY,
    quality,
  ]);
  try {
    final (bool ok, Uint8List bytes) = cv.imencode(
      '.jpg',
      image,
      params: params,
    );
    if (!ok) throw const ScanException(ScanFailure.internal);
    return bytes;
  } finally {
    params.dispose();
  }
}

cv.Mat _replace(NativeScope scope, cv.Mat old, cv.Mat next) {
  scope.keep(next);
  scope.free(old);
  return next;
}

cv.Mat _decode(
  Uint8List bytes,
  ImageHeader header,
  DecodePlan plan,
  NativeScope scope,
) {
  // The orientation is applied once, by [_upright], never by the decoder.
  final int flags =
      cv.IMREAD_IGNORE_ORIENTATION |
      (header.format == ScanImageFormat.jpeg
          ? switch (plan.reduction) {
              8 => cv.IMREAD_REDUCED_COLOR_8,
              4 => cv.IMREAD_REDUCED_COLOR_4,
              2 => cv.IMREAD_REDUCED_COLOR_2,
              _ => cv.IMREAD_COLOR,
            }
          : cv.IMREAD_ANYCOLOR | cv.IMREAD_ANYDEPTH);
  final cv.VecUChar buffer = cv.VecUChar.fromList(bytes);
  try {
    final cv.Mat image = scope.keep(
      cv.imdecodeVec(
        buffer,
        header.format == ScanImageFormat.jpeg ? flags : cv.IMREAD_UNCHANGED,
      ),
    );
    if (image.isEmpty) throw const ScanException(ScanFailure.damaged);
    return image;
  } finally {
    buffer.dispose();
  }
}

/// Brings 16-bit images to 8 bits and puts transparent ones on white.
cv.Mat _to8BitOnWhite(cv.Mat source, NativeScope scope) {
  cv.Mat image = source;
  if (image.type.depth == cv.MatType.CV_16U) {
    image = _replace(
      scope,
      image,
      image.convertTo(
        cv.MatType.makeType(cv.MatType.CV_8U, image.channels),
        alpha: 1 / 257,
      ),
    );
  }
  if (image.channels == 4) {
    final Uint8List p = image.data;
    for (int i = 0; i < p.length; i += 4) {
      final int a = p[i + 3];
      if (a == 255) continue;
      final int white = 255 * (255 - a);
      p[i] = (p[i] * a + white + 127) ~/ 255;
      p[i + 1] = (p[i + 1] * a + white + 127) ~/ 255;
      p[i + 2] = (p[i + 2] * a + white + 127) ~/ 255;
      p[i + 3] = 255;
    }
  }
  return image;
}

/// Rewrites the pixels in place when the file has a wide-colour profile.
void _toSrgb(cv.Mat image, ImageHeader header) {
  final List<int>? stored = header.iccProfile;
  if (stored == null) return;
  Uint8List icc = Uint8List.fromList(stored);
  if (header.format == ScanImageFormat.png) {
    try {
      icc = Uint8List.fromList(zlib.decode(icc));
    } on FormatException {
      return;
    }
  }
  final IccToSrgb? profile = IccToSrgb.parse(icc);
  if (profile == null) return;
  const int steps = 4095;
  final Uint8List encode = Uint8List.fromList(<int>[
    for (int i = 0; i <= steps; i++) IccToSrgb.encodeSrgb(i / steps),
  ]);
  int out(double v) =>
      encode[v <= 0 ? 0 : (v >= 1 ? steps : (v * steps + 0.5).toInt())];
  final Float64List r = profile.toLinear[0];
  final Float64List g = profile.toLinear[1];
  final Float64List b = profile.toLinear[2];
  final Float64List m = profile.matrix;
  final Uint8List p = image.data;
  for (int i = 0; i + 2 < p.length; i += 3) {
    final double lb = b[p[i]], lg = g[p[i + 1]], lr = r[p[i + 2]];
    p[i] = out(m[6] * lr + m[7] * lg + m[8] * lb);
    p[i + 1] = out(m[3] * lr + m[4] * lg + m[5] * lb);
    p[i + 2] = out(m[0] * lr + m[1] * lg + m[2] * lb);
  }
}

/// Applies EXIF orientation 1 to 8.
cv.Mat _upright(cv.Mat image, int orientation, NativeScope scope) {
  cv.Mat turned(cv.Mat m) => switch (orientation) {
    2 => cv.flip(m, 1),
    3 => cv.rotate(m, cv.ROTATE_180),
    4 => cv.flip(m, 0),
    5 || 6 => cv.rotate(m, cv.ROTATE_90_CLOCKWISE),
    _ => cv.rotate(m, cv.ROTATE_90_COUNTERCLOCKWISE),
  };
  if (orientation == 1) return image;
  final cv.Mat result = _replace(scope, image, turned(image));
  // 5 and 7 are mirrored as well as turned.
  if (orientation == 5 || orientation == 7) cv.flip(result, 1, dst: result);
  return result;
}
