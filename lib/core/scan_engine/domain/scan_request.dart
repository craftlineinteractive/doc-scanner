import 'dart:typed_data';

import 'edges/geometry.dart';
import 'edges/page_edge_finder.dart';
import 'edges/page_edges.dart';
import 'edges/quad_scorer.dart';
import 'image_header.dart';
import 'look/page_look.dart';

/// Where the pixels come from. Files are read inside the worker.
sealed class ImageSource {
  const ImageSource();
  const factory ImageSource.file(String path) = FileImageSource;
  const factory ImageSource.bytes(Uint8List bytes) = BytesImageSource;

  /// A small upright camera frame: red, green, blue, 512 pixels at most. Only
  /// for finding edges.
  const factory ImageSource.pixels(Uint8List rgb, int width, int height) =
      PixelsImageSource;
}

final class FileImageSource extends ImageSource {
  const FileImageSource(this.path);

  /// Absolute path. Never logged.
  final String path;
}

final class BytesImageSource extends ImageSource {
  const BytesImageSource(this.bytes);
  final Uint8List bytes;
}

final class PixelsImageSource extends ImageSource {
  const PixelsImageSource(this.rgb, this.width, this.height);
  final Uint8List rgb;
  final int width;
  final int height;
}

/// Longest side of the full-size output for each scan quality setting.
enum FullSizeCap {
  /// A4 at about 200 dpi.
  standard(2400),

  /// A4 at 300 dpi.
  high(3508),

  /// A4 at about 420 dpi.
  max(5000);

  const FullSizeCap(this.longSide);
  final int longSide;
}

/// The size an image is wanted in. Images are never enlarged.
class ScanTarget {
  const ScanTarget(this.longSide, {this.quality = 90});

  /// Small copy for finding page corners.
  static const ScanTarget detection = ScanTarget(512, quality: 95);

  /// Copy shown on screen.
  static const ScanTarget preview = ScanTarget(1600, quality: 88);

  /// Thumbnail on library cards.
  static const ScanTarget thumbnail = ScanTarget(320, quality: 82);

  factory ScanTarget.full(FullSizeCap cap) =>
      ScanTarget(cap.longSide, quality: 92);

  final int longSide;

  /// JPEG quality of the result, 1 to 100.
  final int quality;
}

/// Order in which waiting work runs.
enum ScanPriority { visible, normal, background }

/// Loads an image upright, in sRGB, on white, at a given size.
class LoadRequest {
  const LoadRequest({
    required this.source,
    required this.target,
    this.look = PageLook.original,
    this.priority = ScanPriority.normal,
    this.replaceKey,
    this.timeout = const Duration(seconds: 20),
  });

  final ImageSource source;
  final ScanTarget target;

  /// Filter for a page that is already flat.
  final PageLook look;
  final ScanPriority priority;

  /// A newer request with the same key cancels the older one, so a slider
  /// only ever waits for its latest value.
  final String? replaceKey;
  final Duration timeout;
}

/// Looks for the page in a photo.
class EdgeRequest {
  const EdgeRequest({
    required this.source,
    this.effort = EdgeEffort.full,
    this.refine = true,
    this.withDetail = false,
    this.priority = ScanPriority.normal,
    this.replaceKey,
    this.timeout = const Duration(seconds: 20),
  });

  final ImageSource source;
  final EdgeEffort effort;

  /// Measures the corners on a larger copy. Without it they are right to about
  /// one pixel of the small copy, which is enough for a live outline.
  final bool refine;

  /// Adds what Scan Lab shows about the search.
  final bool withDetail;
  final ScanPriority priority;

  /// A newer request with the same key cancels the older one.
  final String? replaceKey;
  final Duration timeout;
}

/// The page in a photo, and what it took to find it.
class EdgeFinding {
  const EdgeFinding({
    required this.edges,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.timings,
    this.detail,
  });

  final PageEdges edges;

  /// Upright size of the photo.
  final int sourceWidth;
  final int sourceHeight;
  final List<StageTiming> timings;
  final EdgeDetail? detail;

  /// Time of the search on the small copy, without opening the file and
  /// without measuring the corners.
  int get searchMicros => timings
      .where((StageTiming t) => _searchStages.contains(t.stage))
      .fold(0, (int sum, StageTiming t) => sum + t.micros);

  static const Set<String> _searchStages = <String>{
    'edges', 'lines', 'regions', 'score', //
  };
}

/// Inner workings of one search, for Scan Lab.
class EdgeDetail {
  const EdgeDetail({
    required this.width,
    required this.height,
    required this.strength,
    required this.candidates,
  });

  factory EdgeDetail.of(PageSearch s) => EdgeDetail(
    width: s.image.width,
    height: s.image.height,
    strength: Uint8List.fromList(<int>[
      for (final double v in s.maps.strength) (v * 255).round().clamp(0, 255),
    ]),
    candidates: <PageOutline>[
      for (final ScoredQuad q in s.scored)
        PageOutline(<PagePoint>[
          for (final PagePoint p in q.quad)
            (x: (p.x + 0.5) / s.image.width, y: (p.y + 0.5) / s.image.height),
        ], q.chance),
    ],
  );

  /// Size of the small copy.
  final int width;
  final int height;

  /// Edge strength of every pixel of the small copy.
  final Uint8List strength;

  /// Every outline that was compared, best first, before measuring.
  final List<PageOutline> candidates;
}

/// Time spent in one stage.
class StageTiming {
  const StageTiming(this.stage, this.micros);
  final String stage;
  final int micros;
}

/// A finished image: JPEG bytes without any metadata.
class EngineImage {
  const EngineImage({
    required this.jpeg,
    required this.width,
    required this.height,
    required this.sourceFormat,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.timings,
  });

  final Uint8List jpeg;
  final int width;
  final int height;
  final ScanImageFormat sourceFormat;

  /// Upright size of the source.
  final int sourceWidth;
  final int sourceHeight;
  final List<StageTiming> timings;
}
