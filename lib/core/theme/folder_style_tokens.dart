import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'doc_colors.dart';

/// Descriptor for a selectable folder icon choice.
class FolderIconOption {
  const FolderIconOption({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Shared color keys, icons, and color resolution for custom and seeded folders.
class FolderStyleTokens {
  FolderStyleTokens._();

  static const List<String> colorKeys = <String>[
    'indigo',
    'orange',
    'emerald',
    'rose',
    'amber',
    'sky',
    'violet',
    'slate',
  ];

  static const List<FolderIconOption> icons = <FolderIconOption>[
    FolderIconOption(label: 'Folder', icon: Symbols.folder_rounded),
    FolderIconOption(label: 'Briefcase', icon: Symbols.work_outline_rounded),
    FolderIconOption(label: 'Home', icon: Symbols.home_rounded),
    FolderIconOption(label: 'ID Card', icon: Symbols.badge_rounded),
    FolderIconOption(label: 'Receipt', icon: Symbols.receipt_long_rounded),
    FolderIconOption(label: 'School', icon: Symbols.school_rounded),
    FolderIconOption(
      label: 'Medical',
      icon: Symbols.medical_services_rounded,
    ),
    FolderIconOption(label: 'Travel', icon: Symbols.flight_rounded),
  ];

  /// Returns `(accent, pastelTint)` pair for a [categoryColorKey].
  static (Color, Color) resolveColors(String key, DocColors docColors) {
    switch (key) {
      case 'orange':
        return (docColors.categoryOrange, docColors.categoryOrangeTint);
      case 'emerald':
        return (docColors.categoryEmerald, docColors.categoryEmeraldTint);
      case 'rose':
        return (docColors.categoryRose, docColors.categoryRoseTint);
      case 'amber':
        return (docColors.categoryAmber, docColors.categoryAmberTint);
      case 'sky':
        return (docColors.categorySky, docColors.categorySkyTint);
      case 'violet':
        return (docColors.categoryViolet, docColors.categoryVioletTint);
      case 'slate':
        return (docColors.categorySlate, docColors.categorySlateTint);
      case 'indigo':
      default:
        return (docColors.categoryIndigo, docColors.categoryIndigoTint);
    }
  }

  /// Human-readable color name for accessibility announcements.
  static String colorLabel(String key) {
    if (key.isEmpty) return 'Indigo';
    return '${key[0].toUpperCase()}${key.substring(1)}';
  }
}
