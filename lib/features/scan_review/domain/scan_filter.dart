import 'package:flutter/material.dart';

import '../../../core/scan_engine/domain/look/page_look.dart';

/// Preset scanning filter with display labels and simulated ColorFilter matrices.
enum ScanFilter {
  original,
  autoEnhance,
  vividLight,
  grayscale,
  blackAndWhite;

  String get label {
    switch (this) {
      case ScanFilter.original:
        return 'Original';
      case ScanFilter.autoEnhance:
        return 'Auto Enhance';
      case ScanFilter.vividLight:
        return 'Vivid Light';
      case ScanFilter.grayscale:
        return 'Grayscale';
      case ScanFilter.blackAndWhite:
        return 'B&W';
    }
  }

  /// The filter of the image engine, for pages with a real photo.
  PageFilter get pageFilter => switch (this) {
    ScanFilter.original => PageFilter.original,
    ScanFilter.autoEnhance => PageFilter.enhance,
    ScanFilter.vividLight => PageFilter.vivid,
    ScanFilter.grayscale => PageFilter.grey,
    ScanFilter.blackAndWhite => PageFilter.blackWhite,
  };

  /// Name in the database and in the settings.
  String get key => switch (this) {
    ScanFilter.original => 'original',
    ScanFilter.autoEnhance => 'auto',
    ScanFilter.vividLight => 'vivid_light',
    ScanFilter.grayscale => 'grayscale',
    ScanFilter.blackAndWhite => 'bw',
  };

  String get fullLabel {
    switch (this) {
      case ScanFilter.blackAndWhite:
        return 'Black & White';
      default:
        return label;
    }
  }

  /// Rough stand-in for sample pages, which have no real picture.
  ColorFilter? get colorFilter {
    switch (this) {
      case ScanFilter.original:
        return null;
      case ScanFilter.autoEnhance:
        return const ColorFilter.matrix(<double>[
          1.15,
          0,
          0,
          0,
          -10,
          0,
          1.15,
          0,
          0,
          -10,
          0,
          0,
          1.15,
          0,
          -10,
          0,
          0,
          0,
          1,
          0,
        ]);
      case ScanFilter.vividLight:
        return const ColorFilter.matrix(<double>[
          1.25,
          0,
          0,
          0,
          5,
          0,
          1.25,
          0,
          0,
          5,
          0,
          0,
          1.30,
          0,
          10,
          0,
          0,
          0,
          1,
          0,
        ]);
      case ScanFilter.grayscale:
        return const ColorFilter.matrix(<double>[
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]);
      case ScanFilter.blackAndWhite:
        return const ColorFilter.matrix(<double>[
          1.5,
          1.5,
          1.5,
          0,
          -160,
          1.5,
          1.5,
          1.5,
          0,
          -160,
          1.5,
          1.5,
          1.5,
          0,
          -160,
          0,
          0,
          0,
          1,
          0,
        ]);
    }
  }
}
