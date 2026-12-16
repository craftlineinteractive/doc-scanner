import 'trash_item.dart';

/// Abstract contract for fetching trash items.
abstract class TrashRepository {
  List<TrashItem> getTrashItems();
}

/// Production empty [TrashRepository] starting with no trashed items.
class InMemoryTrashRepository implements TrashRepository {
  const InMemoryTrashRepository();

  @override
  List<TrashItem> getTrashItems() => const <TrashItem>[];
}
