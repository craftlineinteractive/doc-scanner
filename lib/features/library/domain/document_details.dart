import '../../tags/domain/tag.dart';

class DocumentDetailRow {
  const DocumentDetailRow({
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool copyable;
}

class DocumentDetailsGroup {
  const DocumentDetailsGroup({required this.title, required this.rows});

  final String title;
  final List<DocumentDetailRow> rows;
}

const List<String> _months = <String>[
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

String _formatDetailDate(DateTime date, DateTime mockToday) {
  final DateTime d = DateTime(date.year, date.month, date.day);
  final DateTime today = DateTime(
    mockToday.year,
    mockToday.month,
    mockToday.day,
  );
  if (date.isAfter(mockToday) && d.isAfter(today)) return 'Just now';
  final int diff = today.difference(d).inDays;
  if (diff < 0) return 'Just now';
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String _formatSize(double sizeMb) {
  if (sizeMb < 1.0) return '${(sizeMb * 1024).round()} KB';
  return '${sizeMb.toStringAsFixed(1)} MB';
}

bool _deriveOcrExtracted(String id) {
  final int sum = id.codeUnits.fold<int>(0, (int a, int b) => a + b);
  return sum % 3 != 0;
}

/// Builds grouped metadata rows for [DocumentDetailsSheet] using [mockToday].
List<DocumentDetailsGroup> buildDocumentDetails({
  required String id,
  required String name,
  required int pageCount,
  required double sizeMb,
  required DateTime modifiedAt,
  required String? folderName,
  required bool isSynced,
  required bool isLocked,
  required List<Tag> tags,
  DateTime? mockToday,
  DateTime? createdAt,
  DateTime? lastOpenedAt,
  bool isExactMetadata = false,
}) {
  final DateTime today = mockToday ?? DateTime(2026, 11, 4);
  final int offsetDays = (pageCount % 9) + 1;
  final DateTime resolvedCreatedAt =
      createdAt ?? modifiedAt.subtract(Duration(days: offsetDays));
  final String resolvedLastOpenedText = isExactMetadata
      ? (lastOpenedAt == null ? 'Never' : _formatDetailDate(lastOpenedAt, today))
      : _formatDetailDate(lastOpenedAt ?? modifiedAt, today);
  final String resolvedFolder =
      (folderName == null || folderName.trim().isEmpty)
      ? 'Uncategorized'
      : folderName;

  return <DocumentDetailsGroup>[
    DocumentDetailsGroup(
      title: 'General',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(label: 'Name', value: name),
        const DocumentDetailRow(label: 'Type', value: 'PDF document'),
        DocumentDetailRow(
          label: 'Pages',
          value: pageCount == 1 ? '1 page' : '$pageCount pages',
        ),
        DocumentDetailRow(label: 'Size', value: _formatSize(sizeMb)),
        const DocumentDetailRow(label: 'Resolution', value: '300 DPI'),
        const DocumentDetailRow(label: 'Colour mode', value: 'Colour'),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Dates',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Created',
          value: _formatDetailDate(resolvedCreatedAt, today),
        ),
        DocumentDetailRow(
          label: 'Modified',
          value: _formatDetailDate(modifiedAt, today),
        ),
        DocumentDetailRow(
          label: 'Last opened',
          value: resolvedLastOpenedText,
        ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Location',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(label: 'Folder', value: resolvedFolder),
        DocumentDetailRow(
          label: 'Path',
          value: 'Doc Scanner / $resolvedFolder',
          copyable: true,
        ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Status',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Text recognition',
          value: _deriveOcrExtracted(id) ? 'Text extracted' : 'Not extracted',
        ),
        DocumentDetailRow(
          label: 'Backup',
          value: isSynced ? 'Synced' : 'Not backed up',
        ),
        DocumentDetailRow(
          label: 'Protection',
          value: isLocked ? 'Locked' : 'Not locked',
        ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Tags',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Assigned',
          value: tags.isEmpty
              ? 'None'
              : tags.map((Tag t) => t.name).join(', '),
        ),
      ],
    ),
  ];
}
