import 'package:flutter/foundation.dart';

import '../data/local/synced_tables.dart';
import '../data/repositories/expense_repository.dart';
import '../models/expense.dart';
import 'house_view_model.dart';
import 'sync_view_model.dart';

// filter bills list
class ExpenseViewModel extends ChangeNotifier {
  ExpenseViewModel({
    required ExpenseRepository repository,
    required HouseViewModel houses,
    required SyncViewModel sync,
  })  : _repository = repository,
        _houses = houses,
        _sync = sync;

  // dependencies
  final ExpenseRepository _repository;
  final HouseViewModel _houses;
  final SyncViewModel _sync;

  // list and loading state
  List<Expense> _all = const <Expense>[];
  Set<String> _pendingIds = const <String>{};
  bool _loading = false;
  String? _errorMessage;

  // filter values
  String _search = '';
  String? _category;
  String? _month;

  // getters
  List<Expense> get all => _all;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  String? get category => _category;
  String? get month => _month;

  // check unsynced bill
  bool isPending(String id) => _pendingIds.contains(id);
  // load bill by id
  Expense? byId(String id) {
    // find bill with matching id
    for (final Expense bill in _all) {
      if (bill.id == id) return bill;
    }
    return null;
  }

  // get visible bills
  List<Expense> get bills {
    final String needle = _search.trim().toLowerCase();
    return _all.where((Expense bill) {
      if (_category != null && bill.category != _category) return false;
      if (_month != null && bill.monthKey != _month) return false;
      if (needle.isNotEmpty && !bill.title.toLowerCase().contains(needle)) {
        return false;
      }
      return true;
    }).toList();
  }

  // total of visible bills
  int get totalCents =>
      bills.fold(0, (int total, Expense bill) => total + bill.amountCents);

  // list months with bills
  List<String> get months {
    final Set<String> keys = _all.map((Expense bill) => bill.monthKey).toSet();
    final List<String> sorted = keys.toList()..sort();
    return sorted.reversed.toList();
  }

  // load bills of the house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) {
      _all = const <Expense>[];
      notifyListeners();
      return;
    }
    _loading = _all.isEmpty;
    notifyListeners();
    _all = await _repository.billsForHouse(houseId);
    _pendingIds = await _sync.pendingIds(SyncedTables.expenses.name);
    _loading = false;
    notifyListeners();
  }

  // update search text
  void searchFor(String text) {
    _search = text;
    notifyListeners();
  }

  // toggle category filter
  void filterByCategory(String? category) {
    _category = _category == category ? null : category;
    notifyListeners();
  }

  // toggle month filter
  void filterByMonth(String? month) {
    _month = _month == month ? null : month;
    notifyListeners();
  }

  // add a new bill
  Future<void> addBill({
    required String title,
    required String category,
    required int amountCents,
    required String paidBy,
    required DateTime date,
    required String splitType,
    required List<ExpenseShare> shares,
    String note = '',
  }) async {
    // check house and title
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null || title.trim().isEmpty) return;
    await _repository.addBill(
      houseId: houseId,
      title: title,
      category: category,
      amountCents: amountCents,
      paidBy: paidBy,
      date: date,
      splitType: splitType,
      shares: shares,
      note: note,
    );
    await _afterWrite();
  }

  // edit a bill
  Future<void> editBill(
    Expense bill, {
    required String title,
    required String category,
    required int amountCents,
    required String paidBy,
    required DateTime date,
    required String splitType,
    required List<ExpenseShare> shares,
    String note = '',
  }) async {
    await _repository.editBill(
      bill,
      title: title,
      category: category,
      amountCents: amountCents,
      paidBy: paidBy,
      date: date,
      splitType: splitType,
      shares: shares,
      note: note,
    );
    await _afterWrite();
  }

  // delete a bill
  Future<void> removeBill(Expense bill) async {
    await _repository.removeBill(bill);
    await _afterWrite();
  }

  // reload and sync
  Future<void> _afterWrite() async {
    await load();
    await _sync.syncNow();
  }
}