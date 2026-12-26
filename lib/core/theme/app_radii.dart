import 'package:flutter/material.dart';

/// Corner radii for UI v3: 10 thumbnail, 12 icon tile, 16 field, 20 card,
/// 22 grouped list, 28 dialog, 32 sheet, and fully round controls.
class AppRadii {
  AppRadii._();

  static const double sm = 6.0;
  static const double md = 10.0;
  static const double input = 16.0;
  static const double card = 20.0;
  static const double cardLarge = 22.0;
  static const double sheet = 32.0;
  static const double tile = 12.0;
  static const double dialog = 28.0;
  static const double pill = 9999.0;

  // BorderRadius instances
  static const BorderRadius roundedSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius roundedMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius roundedInput = BorderRadius.all(
    Radius.circular(input),
  );
  static const BorderRadius roundedCard = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius roundedCardLarge = BorderRadius.all(
    Radius.circular(cardLarge),
  );
  static const BorderRadius roundedTile = BorderRadius.all(
    Radius.circular(tile),
  );
  static const BorderRadius roundedDialog = BorderRadius.all(
    Radius.circular(dialog),
  );
  static const BorderRadius roundedPill = BorderRadius.all(
    Radius.circular(pill),
  );

  // Bottom sheet top-only radius
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );

  // Drawer right-only radius
  static const BorderRadius drawerRadius = BorderRadius.horizontal(
    right: Radius.circular(sheet),
  );

  // Header bottom-only radius
  static const BorderRadius headerBottomRadius = BorderRadius.vertical(
    bottom: Radius.circular(cardLarge),
  );
}
