import 'package:uuid/uuid.dart';

import '../../models/shopping_item.dart';
import '../local/shopping_dao.dart';
import '../local/synced_store.dart';
import '../local/synced_tables.dart';

// shopping list rules
class ShoppingRepository {
  // constructor with dependencies
  ShoppingRepository({
    required SyncedStore store,
    required ShoppingDao dao,
    required String Function() currentUserId,
    Uuid? uuid,
  })  : _store = store,
        _dao = dao,
        _currentUserId = currentUserId,
        _uuid = uuid ?? const Uuid();

  // store, dao and helpers
  final SyncedStore _store;
  final ShoppingDao _dao;
  final String Function() _currentUserId;
  final Uuid _uuid;

  // load items of the house
  Future<List<ShoppingItem>> itemsForHouse(String houseId) => _dao.itemsForHouse(houseId);

  // generate id on phone
  Future<ShoppingItem> addItem({
    required String houseId,
    required String name,
    String quantity = '',
    String note = '',
  }) async {
    // build new item
    final ShoppingItem item = ShoppingItem(
      id: _uuid.v4(),
      houseId: houseId,
      name: name.trim(),
      quantity: quantity.trim(),
      note: note.trim(),
      addedBy: _currentUserId(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save item locally
    await _store.addRecord(SyncedTables.shoppingItems, item.toRow());
    return item;
  }

  // edit an item
  Future<void> editItem(
    ShoppingItem item, {
    String? name,
    String? quantity,
    String? note,
  }) async {
    final ShoppingItem updated = item.copyWith(
      name: name?.trim(),
      quantity: quantity?.trim(),
      note: note?.trim(),
      updatedAt: DateTime.now().toUtc(),
    );
    await _store.changeRecord(SyncedTables.shoppingItems, updated.toRow());
  }

  // toggle bought status
  Future<void> toggleBought(ShoppingItem item) async {
    final bool bought = !item.bought;
    final ShoppingItem updated = item.copyWith(
      bought: bought,
      boughtBy: bought ? _currentUserId() : null,
      updatedAt: DateTime.now().toUtc(),
    );
    await _store.changeRecord(SyncedTables.shoppingItems, updated.toRow());
  }

  // remove an item
  Future<void> removeItem(ShoppingItem item) async {
    final Map<String, Object?>? row =
        await _store.find(SyncedTables.shoppingItems, item.id);
    // skip if not found
    if (row == null) return;
    await _store.removeRecord(SyncedTables.shoppingItems, row);
  }
}
