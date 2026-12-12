import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../signature/application/saved_signatures_provider.dart';
import '../../../watermark/application/watermark_providers.dart';
import '../../../watermark/domain/page_number_spec.dart';
import '../../../watermark/domain/watermark_spec.dart';
import '../../../watermark/presentation/widgets/watermark_overlay.dart';
import '../../application/page_annotations_provider.dart';
import '../../domain/annotation.dart';
import 'annotation_painter.dart';

/// Read-only overlay rendering committed annotations, signatures, watermark,
/// and page numbers over any document page or thumbnail. Skips painting when empty.
class DocumentOverlay extends ConsumerWidget {
  const DocumentOverlay({
    super.key,
    required this.documentId,
    required this.pageIndex,
    required this.totalPages,
    this.overrideAnnotations,
  });

  final String documentId;
  final int pageIndex;
  final int totalPages;

  /// Optional explicit annotation list (used by UI Gallery preview #16).
  final List<Annotation>? overrideAnnotations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Annotation> annotations =
        overrideAnnotations ??
        ref.watch(
          pageAnnotationsProvider.select(
            (Map<String, List<Annotation>> map) =>
                map['$documentId::$pageIndex'] ?? const <Annotation>[],
          ),
        );
    final WatermarkSpec? watermark = ref.watch(
      watermarkProvider.select((Map<String, WatermarkSpec> m) => m[documentId]),
    );
    final PageNumberSpec? pageNumber = ref.watch(
      pageNumbersProvider.select(
        (Map<String, PageNumberSpec> m) => m[documentId],
      ),
    );

    final bool hasWm = watermark != null && watermark.appliesToPage(pageIndex);
    final bool hasPn = pageNumber != null && pageNumber.enabled;

    if (annotations.isEmpty && !hasWm && !hasPn) {
      return const SizedBox.shrink();
    }

    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);

    return IgnorePointer(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (annotations.isNotEmpty)
              CustomPaint(
                painter: CommittedAnnotationsPainter(
                  annotations: annotations,
                  signatureLookup: sigState.findById,
                ),
              ),
            if (hasWm)
              CustomPaint(
                painter: WatermarkOverlayPainter(
                  spec: watermark,
                  pageIndex: pageIndex,
                ),
              ),
            if (hasPn)
              CustomPaint(
                painter: PageNumberOverlayPainter(
                  spec: pageNumber,
                  pageIndex: pageIndex,
                  totalPages: totalPages,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
