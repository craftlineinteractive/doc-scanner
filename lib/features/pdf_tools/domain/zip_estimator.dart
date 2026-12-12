import 'dart:math' as math;

enum ZipContent { pagesJpg, pagesPng, originalPdf }

extension ZipContentMeta on ZipContent {
  String get label {
    switch (this) {
      case ZipContent.pagesJpg:
        return 'Page images (JPG)';
      case ZipContent.pagesPng:
        return 'Page images (PNG)';
      case ZipContent.originalPdf:
        return 'Original PDF';
    }
  }
}

double estimateZipMb(int pageCount, double sizeMb, ZipContent content) {
  final double raw;
  switch (content) {
    case ZipContent.pagesJpg:
      raw = pageCount * 0.25;
      break;
    case ZipContent.pagesPng:
      raw = pageCount * 0.70;
      break;
    case ZipContent.originalPdf:
      raw = sizeMb;
      break;
  }
  return math.max(0.01, raw);
}
