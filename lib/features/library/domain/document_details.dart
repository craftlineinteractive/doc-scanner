import '../../../core/models/scan_document.dart';
import '../../../core/storage/page_file_probe.dart';
import '../../settings/domain/app_date_formatter.dart';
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

/// Bytes as "812 B", "340 KB" or "1.8 MB".
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final int kb = (bytes / 1024).round();
  if (kb < 1024) return '$kb KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Size line for a stored document ([measured]) in exact small units. Sample
/// documents only know megabytes.
String documentSizeText(double sizeMb, {required bool measured}) => measured
    ? formatFileSize((sizeMb * 1024 * 1024).round())
    : '${sizeMb.toStringAsFixed(1)} MB';

String _imageSizeText(List<(int, int)> sizes) {
  final (int width, int height) = sizes.first;
  final String first = '$width × $height px';
  return sizes.length == 1 ? first : '$first and ${sizes.length - 1} more';
}

/// Location text for [folderName], or for documents outside folders.
String documentPathText(String? folderName) =>
    folderName == null ? 'Doc Scanner' : 'Doc Scanner / $folderName';

/// Builds the details groups for [document] from known values only: rows whose
/// value is unknown are left out.
///
/// [files] is what the page files say, once they have been read. [showPath]
/// follows the folder path setting.
List<DocumentDetailsGroup> buildDocumentDetails({
  required ScanDocument document,
  required String? folderName,
  required List<Tag> tags,
  required AppDateFormatter dates,
  required DateTime now,
  PageFilesReport? files,
  bool showPath = true,
}) {
  final DateTime? createdAt = document.createdAt;
  final DateTime? lastOpenedAt = document.lastOpenedAt;
  final bool filesComplete =
      files != null && files.pageCount > 0 && files.unreadablePages == 0;
  final int bytes = filesComplete
      ? files.totalBytes
      : document.sizeBytesExact ?? (document.sizeMb * 1024 * 1024).round();
  final int pages = document.pageCount;

  return <DocumentDetailsGroup>[
    DocumentDetailsGroup(
      title: 'General',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(label: 'Name', value: document.title),
        DocumentDetailRow(
          label: 'Pages',
          value: pages == 1 ? '1 page' : '$pages pages',
        ),
        DocumentDetailRow(label: 'Size', value: formatFileSize(bytes)),
        if (files != null && files.sizes.isNotEmpty)
          DocumentDetailRow(
            label: 'Image size',
            value: _imageSizeText(files.sizes),
          ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Dates',
      rows: <DocumentDetailRow>[
        if (createdAt != null)
          DocumentDetailRow(
            label: 'Created',
            value: dates.dateTime(createdAt, now: now),
          ),
        DocumentDetailRow(
          label: 'Modified',
          value: dates.dateTime(document.modifiedAt, now: now),
        ),
        // Stored documents have a creation date; for them a missing opening
        // date means "never", not "unknown".
        if (lastOpenedAt != null || createdAt != null)
          DocumentDetailRow(
            label: 'Last opened',
            value: dates.event(lastOpenedAt, now: now, fallback: 'Never'),
          ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Location',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Folder',
          value: folderName ?? 'Uncategorized',
        ),
        if (showPath)
          DocumentDetailRow(
            label: 'Path',
            value: documentPathText(folderName),
            copyable: true,
          ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Status',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Backup',
          value: document.isSynced ? 'Synced' : 'Not backed up',
        ),
        DocumentDetailRow(
          label: 'Protection',
          value: document.isLocked ? 'Locked' : 'Not locked',
        ),
        DocumentDetailRow(
          label: 'Favourite',
          value: document.isFavorite ? 'Yes' : 'No',
        ),
      ],
    ),
    DocumentDetailsGroup(
      title: 'Tags',
      rows: <DocumentDetailRow>[
        DocumentDetailRow(
          label: 'Assigned',
          value: tags.isEmpty ? 'None' : tags.map((Tag t) => t.name).join(', '),
        ),
      ],
    ),
  ];
}
