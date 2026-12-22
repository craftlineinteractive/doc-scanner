import '../widgets/mock/mock_document_page.dart';

/// Immutable model representing a scanned document item.
class ScanDocument {
  const ScanDocument({
    required this.id,
    required this.title,
    required this.modifiedAt,
    required this.pageCount,
    this.sizeMb = 1.0,
    this.isLocked = false,
    this.isFavorite = false,
    this.isSynced = false,
    this.thumbnailVariant = MockDocumentVariant.invoice,
    this.folderId,
    this.tagIds = const <String>{},
    this.createdAt,
    this.lastOpenedAt,
    this.syncedAt,
    this.sizeBytesExact,
  });

  final String id;
  final String title;
  final DateTime modifiedAt;
  final int pageCount;
  final double sizeMb;
  final bool isLocked;
  final bool isFavorite;
  final bool isSynced;
  final MockDocumentVariant thumbnailVariant;
  final String? folderId;
  final Set<String> tagIds;
  final DateTime? createdAt;
  final DateTime? lastOpenedAt;
  final DateTime? syncedAt;
  final int? sizeBytesExact;

  ScanDocument copyWith({
    String? id,
    String? title,
    DateTime? modifiedAt,
    int? pageCount,
    double? sizeMb,
    bool? isLocked,
    bool? isFavorite,
    bool? isSynced,
    MockDocumentVariant? thumbnailVariant,
    String? folderId,
    bool clearFolderId = false,
    Set<String>? tagIds,
    DateTime? createdAt,
    DateTime? lastOpenedAt,
    DateTime? syncedAt,
    int? sizeBytesExact,
  }) {
    return ScanDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      pageCount: pageCount ?? this.pageCount,
      sizeMb: sizeMb ?? this.sizeMb,
      isLocked: isLocked ?? this.isLocked,
      isFavorite: isFavorite ?? this.isFavorite,
      isSynced: isSynced ?? this.isSynced,
      thumbnailVariant: thumbnailVariant ?? this.thumbnailVariant,
      folderId: clearFolderId ? null : (folderId ?? this.folderId),
      tagIds: tagIds ?? this.tagIds,
      createdAt: createdAt ?? this.createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      sizeBytesExact: sizeBytesExact ?? this.sizeBytesExact,
    );
  }

  /// Default baseline reference date matching fixed mockup timestamp (4 Nov 2026).
  static final DateTime mockToday = DateTime(2026, 11, 4);

  /// Computes human-friendly relative date text (e.g. "2 days ago", "3 weeks ago")
  /// or absolute date (e.g. "30 Jul 2026") when older than 30 days.
  ///
  /// Future timestamps (clock skew) clamp cleanly to `'Just now'`, while
  /// same-day ages under 24 hours render `'Today'`.
  String relativeDateText({DateTime? referenceDate}) {
    final DateTime now = referenceDate ?? mockToday;
    final Duration diff = now.difference(modifiedAt);

    if (diff.isNegative) {
      return 'Just now';
    } else if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else if (diff.inDays < 30) {
      final int weeks = (diff.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else {
      return formattedAbsoluteDate;
    }
  }

  /// Formatted absolute date representation (e.g. "30 Jul 2026").
  String get formattedAbsoluteDate {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final String day = modifiedAt.day.toString();
    final String month = months[modifiedAt.month - 1];
    final String year = modifiedAt.year.toString();
    return '$day $month $year';
  }
}
