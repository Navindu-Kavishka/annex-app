import '../../models/shopping_item.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// shopping table reads
class ShoppingDao {
  ShoppingDao(this._store);

  // local synced store
  final SyncedStore _store;

  // load shopping items of house
  Future<List<ShoppingItem>> itemsForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.shoppingItems,
      houseId: houseId,
    );
    // turn rows into items
    return rows.map(ShoppingItem.fromRow).toList();
  }

  // find one item by id
  Future<ShoppingItem?> findById(String id) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.shoppingItems, id);
    return row == null ? null : ShoppingItem.fromRow(row);
  }
}
