import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../signature/application/saved_signatures_provider.dart';
import '../../application/page_annotations_provider.dart';
import '../../domain/annotation.dart';
import 'annotation_painter.dart';

/// Read-only overlay rendering committed annotations (and later watermark/page numbers)
/// over any document page or thumbnail. Skips painting when empty.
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

    if (annotations.isEmpty) {
      return const SizedBox.shrink();
    }

    final SavedSignaturesState sigState = ref.watch(savedSignaturesProvider);

    return IgnorePointer(
      child: ClipRect(
        child: CustomPaint(
          painter: CommittedAnnotationsPainter(
            annotations: annotations,
            signatureLookup: sigState.findById,
          ),
        ),
      ),
    );
  }
}
