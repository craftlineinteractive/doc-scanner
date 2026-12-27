import '../models/page_edits.dart';
import 'app_database.dart';

/// The edit settings stored with a page.
PageEdits pageEditsOf(PageRow row) => PageEdits(
  corners: PageEdits.parseCorners(row.cropCorners),
  shapeKey: row.cropShapeKey,
  degrees: row.contentDegrees,
  isFlipped: row.isFlipped,
  filterStrength: row.filterStrength,
);
