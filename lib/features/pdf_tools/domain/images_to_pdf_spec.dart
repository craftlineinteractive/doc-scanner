import 'page_size_spec.dart';
import 'tool_limits.dart';

enum ImagesPageSize { fitImage, a4, letter }

extension ImagesPageSizeMeta on ImagesPageSize {
  String get label {
    switch (this) {
      case ImagesPageSize.fitImage:
        return 'Fit image';
      case ImagesPageSize.a4:
        return 'A4';
      case ImagesPageSize.letter:
        return 'Letter';
    }
  }
}

enum ImagePdfQuality { low, medium, high }

extension ImagePdfQualityMeta on ImagePdfQuality {
  String get label {
    switch (this) {
      case ImagePdfQuality.low:
        return 'Low';
      case ImagePdfQuality.medium:
        return 'Medium';
      case ImagePdfQuality.high:
        return 'High';
    }
  }

  double get perImageMb {
    switch (this) {
      case ImagePdfQuality.low:
        return 0.18;
      case ImagePdfQuality.medium:
        return 0.35;
      case ImagePdfQuality.high:
        return 0.60;
    }
  }
}

class ImageItem {
  const ImageItem({
    required this.id,
    required this.name,
    required this.sizeMb,
    required this.widthPx,
    required this.heightPx,
  });

  final String id;
  final String name;
  final double sizeMb;
  final int widthPx;
  final int heightPx;
}

class ImagesToPdfOptions {
  const ImagesToPdfOptions({
    this.pageSize = ImagesPageSize.a4,
    this.orientation = PdfPageOrientation.auto,
    this.margin = PdfPageMargin.small,
    this.quality = ImagePdfQuality.high,
  });

  final ImagesPageSize pageSize;
  final PdfPageOrientation orientation;
  final PdfPageMargin margin;
  final ImagePdfQuality quality;

  ImagesToPdfOptions copyWith({
    ImagesPageSize? pageSize,
    PdfPageOrientation? orientation,
    PdfPageMargin? margin,
    ImagePdfQuality? quality,
  }) {
    return ImagesToPdfOptions(
      pageSize: pageSize ?? this.pageSize,
      orientation: orientation ?? this.orientation,
      margin: margin ?? this.margin,
      quality: quality ?? this.quality,
    );
  }
}

String? validateImages(List<ImageItem> images) {
  if (images.isEmpty) return 'Add at least 1 image';
  if (images.length > PdfToolLimits.maxImagesToPdf) {
    return 'You can add up to 100 images';
  }
  return null;
}

double estimateImagesPdfMb(List<ImageItem> images, ImagePdfQuality quality) {
  if (images.isEmpty) return 0.0;
  return images.length * quality.perImageMb;
}
