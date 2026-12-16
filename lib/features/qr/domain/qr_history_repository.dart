import 'qr_history_entry.dart';

/// Repository contract for loading QR history entries.
abstract class QrHistoryRepository {
  List<QrHistoryEntry> loadInitial();
}

/// Production empty [QrHistoryRepository].
class EmptyQrHistoryRepository implements QrHistoryRepository {
  const EmptyQrHistoryRepository();

  @override
  List<QrHistoryEntry> loadInitial() => const <QrHistoryEntry>[];
}
