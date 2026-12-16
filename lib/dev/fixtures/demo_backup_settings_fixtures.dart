import '../../features/backup/domain/backup_repository.dart';
import '../../features/backup/domain/backup_snapshot.dart';
import '../../features/import_export/domain/import_rules.dart';
import '../../features/local_backup/domain/local_backup_rules.dart';
import '../../features/settings/domain/email_rules.dart';

const List<BackupSnapshot> kDemoBackupSnapshots = <BackupSnapshot>[
  BackupSnapshot(
    id: 'snap_pixel8_oct10',
    deviceName: 'Pixel 8',
    dateLabel: '10 Oct 2026, 10:42 AM',
    sizeLabel: '420 MB',
    documentCount: 42,
  ),
  BackupSnapshot(
    id: 'snap_pixel8_oct03',
    deviceName: 'Pixel 8',
    dateLabel: '3 Oct 2026, 9:15 AM',
    sizeLabel: '398 MB',
    documentCount: 40,
  ),
];

class DemoBackupRepository implements BackupRepository {
  const DemoBackupRepository();

  @override
  List<BackupSnapshot> snapshots({required bool hasBackedUp}) {
    if (!hasBackedUp) return const <BackupSnapshot>[];
    return kDemoBackupSnapshots;
  }

  @override
  Future<BackupSnapshot> startBackup() async => kDemoBackupSnapshots.first;

  @override
  Future<List<BackupSnapshot>> listSnapshots({required bool hasBackedUp}) async {
    return snapshots(hasBackedUp: hasBackedUp);
  }

  @override
  Future<int> restore(String snapshotId) async {
    final BackupSnapshot snapshot = kDemoBackupSnapshots.firstWhere(
      (BackupSnapshot item) => item.id == snapshotId,
      orElse: () => kDemoBackupSnapshots.first,
    );
    return snapshot.documentCount;
  }
}

class DemoLocalBackupRepository implements LocalBackupRepository {
  const DemoLocalBackupRepository();

  @override
  List<LocalBackup> loadInitial() => const <LocalBackup>[
    LocalBackup(
      id: 'lb_1',
      fileName: 'DocScanner_2026-11-04_10-42.dsbak',
      createdLabel: 'Today, 10:42 AM',
      sizeMb: 18.4,
      documentCount: 12,
    ),
    LocalBackup(
      id: 'lb_2',
      fileName: 'DocScanner_2026-10-28_09-15.dsbak',
      createdLabel: '28 Oct 2026, 9:15 AM',
      sizeMb: 15.2,
      documentCount: 10,
      isAuto: true,
    ),
    LocalBackup(
      id: 'lb_3',
      fileName: 'DocScanner_2026-10-21_18-30.dsbak',
      createdLabel: '21 Oct 2026, 6:30 PM',
      sizeMb: 12.1,
      documentCount: 8,
    ),
  ];
}

class DemoImportRepository implements ImportRepository {
  const DemoImportRepository();

  @override
  List<ImportCandidate> loadCandidates() => const <ImportCandidate>[
    ImportCandidate(id: 'imp_1', name: 'Contract_Signed.pdf', sizeMb: 2.4),
    ImportCandidate(id: 'imp_2', name: 'Receipt_Scan.jpg', sizeMb: 1.2),
    ImportCandidate(id: 'imp_3', name: 'Archive_Bundle.zip', sizeMb: 5.0),
    ImportCandidate(
      id: 'imp_4',
      name: 'Architectural_Drawings.pdf',
      sizeMb: 250.0,
    ),
    ImportCandidate(id: 'imp_5', name: 'ID_Front.png', sizeMb: 0.8),
    ImportCandidate(id: 'imp_6', name: 'Contract_Signed.pdf', sizeMb: 1.9),
  ];
}

class DemoSavedEmailsRepository implements SavedEmailsRepository {
  const DemoSavedEmailsRepository();

  @override
  List<SavedEmail> loadInitial() => const <SavedEmail>[
    SavedEmail(
      id: 'email_1',
      address: 'accounts@example.com',
      isDefault: true,
    ),
    SavedEmail(id: 'email_2', address: 'me@example.com', isDefault: false),
  ];
}

const double kDemoCacheMb = 142.0;
