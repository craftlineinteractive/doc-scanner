import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/scan_engine_provider.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/edges/page_edges.dart';
import '../../../core/scan_engine/domain/look/page_look.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../domain/crop_shape.dart';
import '../domain/page_photo.dart';
import '../domain/scan_page.dart';

/// Screen copy of a photo together with the page that was found in it.
typedef OpenedPhoto = ({EngineImage preview, PageEdges edges});

/// Opens the photo at a path. Leaving the screen stops the work.
final openedPhotoProvider = FutureProvider.autoDispose
    .family<OpenedPhoto, String>((Ref ref, String path) async {
      final ScanEngine engine = ref.watch(scanEngineProvider);
      final ImageSource source = ImageSource.file(path);
      final ScanTask<EngineImage> preview = engine.load(
        LoadRequest(
          source: source,
          target: ScanTarget.preview,
          priority: ScanPriority.visible,
        ),
      );
      final ScanTask<EdgeFinding> edges = engine.findEdges(
        EdgeRequest(source: source, priority: ScanPriority.visible),
      );
      ref.onDispose(() {
        preview.cancel();
        edges.cancel();
      });
      // Both fail together for a bad file; the first failure is enough.
      edges.result.ignore();
      final EngineImage image = await preview.result;
      return (preview: image, edges: (await edges.result).edges);
    }, retry: (_, _) => null);

/// Everything the engine needs to make the flat page of [page] again.
FlattenRequest flattenRequestFor(
  ScanPage page,
  PagePhoto photo,
  List<PagePoint> corners, {
  ScanTarget target = ScanTarget.preview,
  PageLook look = PageLook.original,
  ScanPriority priority = ScanPriority.visible,
}) {
  final double? ratio = page.shape.aspectRatio;
  return FlattenRequest(
    source: ImageSource.file(photo.path),
    corners: corners,
    target: target,
    shape: page.shape == CropShape.free || ratio == null
        ? PageShape.automatic
        : PageShape.fixed(ratio),
    degrees: photo.degrees,
    focal: photo.focal,
    quarterTurns: page.rotationQuarterTurns,
    isFlipped: page.isFlipped,
    look: look,
    priority: priority,
  );
}
