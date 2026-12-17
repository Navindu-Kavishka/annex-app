import 'package:uuid/uuid.dart';

import '../../models/expense.dart';
import '../local/expense_dao.dart';
import '../local/synced_store.dart';
import '../local/synced_tables.dart';

// bill rules
class ExpenseRepository {
  // constructor with dependencies
  ExpenseRepository({
    required SyncedStore store,
    required ExpenseDao dao,
    required String Function() currentUserId,
    Uuid? uuid,
  })  : _store = store,
        _dao = dao,
        _currentUserId = currentUserId,
        _uuid = uuid ?? const Uuid();

  // store, dao and helpers
  final SyncedStore _store;
  final ExpenseDao _dao;
  final String Function() _currentUserId;
  final Uuid _uuid;

  // load bills of the house
  Future<List<Expense>> billsForHouse(String houseId) => _dao.billsForHouse(houseId);

  // find one bill
  Future<Expense?> findById(String id) => _dao.findById(id);

  // add a new bill
  Future<Expense> addBill({
    required String houseId,
    required String title,
    required String category,
    required int amountCents,
    required String paidBy,
    required DateTime date,
    required String splitType,
    required List<ExpenseShare> shares,
    String note = '',
  }) async {
    // build the bill
    final Expense bill = Expense(
      id: _uuid.v4(),
      houseId: houseId,
      title: title.trim(),
      category: category,
      amountCents: amountCents,
      paidBy: paidBy,
      date: date.toUtc(),
      splitType: splitType,
      shares: shares,
      note: note.trim(),
      createdBy: _currentUserId(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save bill locally
    await _store.addRecord(SyncedTables.expenses, bill.toRow());
    return bill;
  }

  // edit a bill
  Future<void> editBill(
    Expense bill, {
    String? title,
    String? category,
    int? amountCents,
    String? paidBy,
    DateTime? date,
    String? splitType,
    List<ExpenseShare>? shares,
    String? note,
  }) async {
    // copy with changed fields
    final Expense updated = bill.copyWith(
      title: title?.trim(),
      category: category,
      amountCents: amountCents,
      paidBy: paidBy,
      date: date,
      splitType: splitType,
      shares: shares,
      note: note?.trim(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save changed bill
    await _store.changeRecord(SyncedTables.expenses, updated.toRow());
  }

  // remove a bill
  Future<void> removeBill(Expense bill) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.expenses, bill.id);
    // skip if not found
    if (row == null) return;
    await _store.removeRecord(SyncedTables.expenses, row);
  }
}
