import 'qr_history_entry.dart';

/// Repository contract for loading mock QR history entries.
abstract class QrHistoryRepository {
  List<QrHistoryEntry> loadInitial();
}
