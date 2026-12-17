import '../../models/expense.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// read bills
class ExpenseDao {
  ExpenseDao(this._store);

  final SyncedStore _store;

  // load bills of the house
  Future<List<Expense>> billsForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.expenses,
      houseId: houseId,
    );
    return rows.map(Expense.fromRow).toList();
  }

  // find one bill by id
  Future<Expense?> findById(String id) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.expenses, id);
    return row == null ? null : Expense.fromRow(row);
  }
}
