import '../domain/local_backup_rules.dart';

class MockLocalBackupRepository implements LocalBackupRepository {
  const MockLocalBackupRepository();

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

class EmptyLocalBackupRepository implements LocalBackupRepository {
  const EmptyLocalBackupRepository();

  @override
  List<LocalBackup> loadInitial() => const <LocalBackup>[];
}
