import 'package:flutter/widgets.dart';

/// Immutable model representing a category or custom folder.
class ScanFolder {
  const ScanFolder({
    required this.id,
    required this.name,
    required this.itemCount,
    required this.lastModified,
    required this.categoryColorKey,
    required this.icon,
    this.parentId,
  });

  final String id;
  final String name;
  final int itemCount;
  final DateTime lastModified;
  final String categoryColorKey; // 'indigo', 'orange', 'emerald', 'rose', etc.
  final IconData icon;

  /// The folder this one is in, or null at the top.
  final String? parentId;

  ScanFolder copyWith({
    String? id,
    String? name,
    int? itemCount,
    DateTime? lastModified,
    String? categoryColorKey,
    IconData? icon,
    String? parentId,
    bool clearParentId = false,
  }) {
    return ScanFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      itemCount: itemCount ?? this.itemCount,
      lastModified: lastModified ?? this.lastModified,
      categoryColorKey: categoryColorKey ?? this.categoryColorKey,
      icon: icon ?? this.icon,
      parentId: clearParentId ? null : (parentId ?? this.parentId),
    );
  }
}
