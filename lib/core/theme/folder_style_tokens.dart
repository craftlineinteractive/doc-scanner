import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'doc_colors.dart';

/// Descriptor for a selectable folder icon choice.
class FolderIconOption {
  const FolderIconOption(this.key, this.label, this.icon);

  /// Stored in the database; never rename one.
  final String key;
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
    'teal',
    'red',
    'pink',
    'lime',
    'navy',
    'brown',
  ];

  /// Colors beside the ones of the design, readable versions are made of them.
  static const Map<String, Color> _extraColors = <String, Color>{
    'teal': Color(0xFF0F8A7E),
    'red': Color(0xFFD32F2F),
    'pink': Color(0xFFD81B7A),
    'lime': Color(0xFF6A9A12),
    'navy': Color(0xFF2F4A9E),
    'brown': Color(0xFF8A5A3C),
  };

  static const String _ownPrefix = 'own_';

  /// Key of a color the user mixed.
  static String keyForOwnColor(Color color) =>
      '$_ownPrefix${hexOf(color).toLowerCase()}';

  /// The mixed color of [key], or null when it is not one.
  static Color? ownColorOf(String key) => key.startsWith(_ownPrefix)
      ? colorFromHex(key.substring(_ownPrefix.length))
      : null;

  /// Six digits, without a #.
  static String hexOf(Color color) => (color.toARGB32() & 0xFFFFFF)
      .toRadixString(16)
      .padLeft(6, '0')
      .toUpperCase();

  static Color? colorFromHex(String text) {
    final String digits = text.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(digits)) return null;
    return Color(0xFF000000 | int.parse(digits, radix: 16));
  }

  static const List<FolderIconOption> icons = <FolderIconOption>[
    FolderIconOption('folder', 'Folder', Symbols.folder_rounded),
    FolderIconOption('work', 'Briefcase', Symbols.work_outline_rounded),
    FolderIconOption('home', 'Home', Symbols.home_rounded),
    FolderIconOption('badge', 'ID Card', Symbols.badge_rounded),
    FolderIconOption('receipt', 'Receipt', Symbols.receipt_long_rounded),
    FolderIconOption('school', 'School', Symbols.school_rounded),
    FolderIconOption('medical', 'Medical', Symbols.medical_services_rounded),
    FolderIconOption('flight', 'Travel', Symbols.flight_rounded),
    FolderIconOption('folder_special', 'Star', Symbols.folder_special_rounded),
    FolderIconOption('person', 'Person', Symbols.person_rounded),
    FolderIconOption('family', 'Family', Symbols.family_restroom_rounded),
    FolderIconOption('heart', 'Heart', Symbols.favorite_rounded),
    FolderIconOption('bank', 'Bank', Symbols.account_balance_rounded),
    FolderIconOption('payments', 'Money', Symbols.payments_rounded),
    FolderIconOption('card', 'Card', Symbols.credit_card_rounded),
    FolderIconOption('contract', 'Contract', Symbols.contract_rounded),
    FolderIconOption('law', 'Law', Symbols.gavel_rounded),
    FolderIconOption('building', 'Building', Symbols.apartment_rounded),
    FolderIconOption('car', 'Car', Symbols.directions_car_rounded),
    FolderIconOption('truck', 'Delivery', Symbols.local_shipping_rounded),
    FolderIconOption('shopping', 'Shopping', Symbols.shopping_cart_rounded),
    FolderIconOption('food', 'Food', Symbols.restaurant_rounded),
    FolderIconOption('book', 'Book', Symbols.menu_book_rounded),
    FolderIconOption('notes', 'Notes', Symbols.sticky_note_2_rounded),
    FolderIconOption('calendar', 'Calendar', Symbols.calendar_month_rounded),
    FolderIconOption('mail', 'Mail', Symbols.mail_rounded),
    FolderIconOption('photo', 'Photo', Symbols.photo_camera_rounded),
    FolderIconOption('music', 'Music', Symbols.music_note_rounded),
    FolderIconOption('sport', 'Sport', Symbols.fitness_center_rounded),
    FolderIconOption('pets', 'Pets', Symbols.pets_rounded),
    FolderIconOption('nature', 'Nature', Symbols.eco_rounded),
    FolderIconOption('tools', 'Tools', Symbols.build_rounded),
    FolderIconOption('key', 'Key', Symbols.key_rounded),
    FolderIconOption('archive', 'Archive', Symbols.inventory_2_rounded),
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
    }
    final Color? free = _extraColors[key] ?? ownColorOf(key);
    if (free != null) {
      return readablePair(
        free,
        isDark: docColors.surfaceSubdued.computeLuminance() < 0.2,
      );
    }
    return (docColors.categoryIndigo, docColors.categoryIndigoTint);
  }

  /// [color] as an icon color with a tint behind it. It is made darker, or
  /// lighter in dark mode, until the icon stands out well.
  static (Color, Color) readablePair(Color color, {required bool isDark}) {
    final Color tint = Color.alphaBlend(
      color.withValues(alpha: isDark ? 0.24 : 0.14),
      isDark ? const Color(0xFF1B1C1F) : const Color(0xFFFFFFFF),
    );
    final HSLColor hsl = HSLColor.fromColor(color);
    double lightness = hsl.lightness;
    Color accent = color;
    final double end = isDark ? 1 : 0;
    while (contrast(accent, tint) < 4.5 && lightness != end) {
      lightness = (lightness + (isDark ? 0.02 : -0.02)).clamp(0.0, 1.0);
      accent = hsl.withLightness(lightness).toColor();
    }
    return (accent, tint);
  }

  /// WCAG contrast between two solid colors.
  static double contrast(Color a, Color b) {
    final double x = a.computeLuminance(), y = b.computeLuminance();
    return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
  }

  /// Human-readable color name for accessibility announcements.
  static String colorLabel(String key) {
    final Color? own = ownColorOf(key);
    if (own != null) return 'Own color #${hexOf(own)}';
    if (key.isEmpty) return 'Indigo';
    return '${key[0].toUpperCase()}${key.substring(1)}';
  }

  /// Serializes [icon] into a stable DB `icon_key` string.
  static String keyForIcon(IconData icon) => icons
      .firstWhere(
        (FolderIconOption o) => o.icon.codePoint == icon.codePoint,
        orElse: () => icons.first,
      )
      .key;

  /// Resolves a DB `icon_key` string back to its matching [IconData].
  static IconData iconForKey(String key) {
    final String wanted = key.trim().toLowerCase();
    return icons
        .firstWhere(
          (FolderIconOption o) => o.key == wanted,
          orElse: () => icons.first,
        )
        .icon;
  }
}
