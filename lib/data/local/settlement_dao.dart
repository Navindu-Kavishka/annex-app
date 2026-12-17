import '../../models/settlement.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// read settlements
class SettlementDao {
  SettlementDao(this._store);

  final SyncedStore _store;

  // load settlements of the house
  Future<List<Settlement>> settlementsForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.settlements,
      houseId: houseId,
    );
    // convert rows to settlements
    return rows.map(Settlement.fromRow).toList();
  }
}
