import '../../system_states/domain/storage_check.dart';

/// Auto local backup schedule options.
enum LocalAutoBackupFrequency {
  off('Off'),
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly');

  const LocalAutoBackupFrequency(this.label);

  final String label;
}

const List<int> kLocalBackupKeepOptions = <int>[3, 5, 10];

/// Metadata for a single local backup archive.
class LocalBackup {
  const LocalBackup({
    required this.id,
    required this.fileName,
    this.createdLabel = '',
    this.createdAt,
    required this.sizeMb,
    required this.documentCount,
    this.isAuto = false,
  });

  final String id;
  final String fileName;

  /// Shown only when [createdAt] is unknown.
  final String createdLabel;
  final DateTime? createdAt;
  final double sizeMb;
  final int documentCount;
  final bool isAuto;
}

/// User preferences for automated local backups and retention.
class LocalBackupSettings {
  const LocalBackupSettings({
    this.autoFrequency = LocalAutoBackupFrequency.off,
    this.keepCount = 5,
  });

  final LocalAutoBackupFrequency autoFrequency;
  final int keepCount;

  LocalBackupSettings copyWith({
    LocalAutoBackupFrequency? autoFrequency,
    int? keepCount,
  }) {
    return LocalBackupSettings(
      autoFrequency: autoFrequency ?? this.autoFrequency,
      keepCount: keepCount ?? this.keepCount,
    );
  }
}

/// Returns a deterministic local backup filename. The date part is fixed so
/// files sort by age; it does not follow the date setting.
///
/// The `.dsbak` extension is a placeholder; the logic phase finalises the
/// container format.
String backupFileName(DateTime dt) {
  String two(int v) => v.toString().padLeft(2, '0');
  return 'DocScanner_${dt.year}-${two(dt.month)}-${two(dt.day)}_'
      '${two(dt.hour)}-${two(dt.minute)}.dsbak';
}

/// Validates [count] against allowed retention options (3, 5, 10).
bool validateKeepCount(int count) => kLocalBackupKeepOptions.contains(count);

/// Returns oldest backups beyond [keepCount], assuming [existingNewestFirst]
/// is ordered newest-first.
List<LocalBackup> backupsToPrune(
  List<LocalBackup> existingNewestFirst,
  int keepCount,
) {
  if (keepCount <= 0) {
    return List<LocalBackup>.unmodifiable(existingNewestFirst);
  }
  if (existingNewestFirst.length <= keepCount) {
    return const <LocalBackup>[];
  }
  return List<LocalBackup>.unmodifiable(existingNewestFirst.sublist(keepCount));
}

/// Estimates compressed local backup size in megabytes from [documentsMbTotal].
double estimateBackupSizeMb(double documentsMbTotal) {
  if (documentsMbTotal <= 0) return 0.1;
  return double.parse((documentsMbTotal * 0.92).toStringAsFixed(1));
}

/// Returns true when [freeMb] covers [backup.sizeMb] plus the 50 MB reserve.
bool canRestoreBackup(LocalBackup backup, double? freeMb) {
  return hasEnoughSpace(backup.sizeMb, freeMb);
}

/// Repository abstraction for local backup snapshots.
abstract class LocalBackupRepository {
  List<LocalBackup> loadInitial();
}

/// Production empty [LocalBackupRepository].
class EmptyLocalBackupRepository implements LocalBackupRepository {
  const EmptyLocalBackupRepository();

  @override
  List<LocalBackup> loadInitial() => const <LocalBackup>[];
}
