import 'package:flutter/material.dart';

/// Cards and rows are flat. Only items that float above content (scan pill,
/// menus, floating toolbars, dragged pages) use the single neutral shadow.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.14),
      offset: Offset(0, 8),
      blurRadius: 24,
    ),
  ];

  // Old names, removed once every feature uses the flat style.
  static const List<BoxShadow> level1 = <BoxShadow>[];
  static const List<BoxShadow> level2 = <BoxShadow>[];
  static const List<BoxShadow> level3 = floating;
}
