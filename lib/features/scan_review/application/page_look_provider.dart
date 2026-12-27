import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/scan_engine_provider.dart';
import '../../../core/scan_engine/domain/crop/flatten_request.dart';
import '../../../core/scan_engine/domain/edges/geometry.dart';
import '../../../core/scan_engine/domain/look/page_look.dart';
import '../../../core/scan_engine/domain/scan_engine.dart';
import '../../../core/scan_engine/domain/scan_request.dart';
import '../domain/scan_filter.dart';
import '../domain/scan_page.dart';
import 'page_photo_provider.dart';

/// A page cut out of its photo. Two are equal when the same flat page comes
/// out, whatever the filter.
@immutable
class PageCut {
  const PageCut(this.page);
  final ScanPage page;

  Object get _key => (
    page.photo?.path,
    page.photo?.degrees,
    page.shape,
    page.isFlipped,
    page.rotationQuarterTurns,
    Object.hashAll(page.photo?.corners ?? const <PagePoint>[]),
  );

  @override
  bool operator ==(Object other) =>
      other is PageCut &&
      other._key == _key &&
      listEquals(other.page.photo?.corners, page.photo?.corners);

  @override
  int get hashCode => _key.hashCode;
}

/// Longest side of a picture in the filter strip.
const ScanTarget _stripTarget = ScanTarget(280, quality: 85);

/// The flat page in screen size, without a filter.
final flatPreviewProvider = FutureProvider.autoDispose
    .family<Uint8List, PageCut>((Ref ref, PageCut cut) async {
      final ScanPage page = cut.page;
      final Uint8List? ready = page.photo!.flat?.jpeg;
      if (ready != null) return ready;
      final ScanEngine engine = ref.watch(scanEngineProvider);
      List<PagePoint>? corners = page.photo!.corners;
      if (corners == null) {
        final ScanTask<EdgeFinding> edges = engine.findEdges(
          EdgeRequest(
            source: ImageSource.file(page.photo!.path),
            priority: ScanPriority.visible,
          ),
        );
        ref.onDispose(edges.cancel);
        corners = (await edges.result).edges.corners;
        if (!ref.mounted) return Uint8List(0);
      }
      final ScanTask<FlatPage> flat = engine.flatten(
        flattenRequestFor(page, page.photo!, corners),
      );
      ref.onDispose(flat.cancel);
      return (await flat.result).jpeg;
    }, retry: (_, _) => null);

typedef LookedPage = ({PageCut cut, PageLook look, bool isSmall});

/// The page as it will be saved, in screen size or for the filter strip.
/// Choosing another filter drops the work on the one before.
final lookedPageProvider = FutureProvider.autoDispose
    .family<Uint8List, LookedPage>((Ref ref, LookedPage wanted) async {
      final Uint8List flat = await ref.watch(
        flatPreviewProvider(wanted.cut).future,
      );
      if (!ref.mounted || (wanted.look.changesNothing && !wanted.isSmall)) {
        return flat;
      }
      final ScanTask<EngineImage> work = ref
          .watch(scanEngineProvider)
          .load(
            LoadRequest(
              source: ImageSource.bytes(flat),
              target: wanted.isSmall ? _stripTarget : ScanTarget.preview,
              look: wanted.look,
              priority: wanted.isSmall
                  ? ScanPriority.normal
                  : ScanPriority.visible,
            ),
          );
      ref.onDispose(work.cancel);
      return (await work.result).jpeg;
    }, retry: (_, _) => null);

/// The page in the filter strip with [filter] instead of its own.
LookedPage stripPicture(ScanPage page, ScanFilter filter) =>
    (cut: PageCut(page), look: PageLook(filter.pageFilter), isSmall: true);
