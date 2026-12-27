import '../../../core/models/page_edits.dart';
import '../../../core/scan_engine/domain/look/page_look.dart';
import '../../../core/widgets/mock/mock_document_page.dart';
import 'crop_quad.dart';
import 'crop_shape.dart';
import 'page_photo.dart';
import 'scan_filter.dart';

/// Immutable model representing an individual scanned page within a multi-page session.
class ScanPage {
  const ScanPage({
    required this.id,
    required this.variant,
    this.filter = ScanFilter.vividLight,
    this.filterStrength = 1,
    this.rotationQuarterTurns = 0,
    required this.crop,
    this.shape = CropShape.free,
    this.isFlipped = false,
    this.photo,
  });

  final String id;
  final MockDocumentVariant variant;
  final ScanFilter filter;

  /// 0 for no effect of the filter, 1 for the full effect.
  final double filterStrength;
  final int rotationQuarterTurns;
  final CropQuad crop;
  final CropShape shape;
  final bool isFlipped;

  /// The real photo, or `null` for a sample page.
  final PagePhoto? photo;

  PageLook get look => PageLook(filter.pageFilter, strength: filterStrength);

  /// What the database keeps to make this page again.
  PageEdits get edits => PageEdits(
    corners: photo?.corners,
    shapeKey: shape == CropShape.free ? null : shape.name,
    degrees: photo?.degrees,
    isFlipped: isFlipped,
    filterStrength: filterStrength,
  );

  ScanPage copyWith({
    String? id,
    MockDocumentVariant? variant,
    ScanFilter? filter,
    double? filterStrength,
    int? rotationQuarterTurns,
    CropQuad? crop,
    CropShape? shape,
    bool? isFlipped,
    PagePhoto? photo,
  }) {
    return ScanPage(
      id: id ?? this.id,
      variant: variant ?? this.variant,
      filter: filter ?? this.filter,
      filterStrength: filterStrength ?? this.filterStrength,
      rotationQuarterTurns: rotationQuarterTurns ?? this.rotationQuarterTurns,
      crop: crop ?? this.crop,
      shape: shape ?? this.shape,
      isFlipped: isFlipped ?? this.isFlipped,
      photo: photo ?? this.photo,
    );
  }
}
