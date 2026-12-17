import 'package:flutter/foundation.dart';

import '../core/balance_calculator.dart';
import '../data/repositories/expense_repository.dart';
import '../data/repositories/member_repository.dart';
import '../data/repositories/settlement_repository.dart';
import '../models/expense.dart';
import '../models/member.dart';
import '../models/settlement.dart';
import 'house_view_model.dart';
import 'sync_view_model.dart';

// compute balances from local data
class BalanceViewModel extends ChangeNotifier {
  BalanceViewModel({
    required ExpenseRepository expenses,
    required SettlementRepository settlements,
    required MemberRepository members,
    required HouseViewModel houses,
    required SyncViewModel sync,
  })  : _expenses = expenses,
        _settlements = settlements,
        _members = members,
        _houses = houses,
        _sync = sync;

  // repositories and view models
  final ExpenseRepository _expenses;
  final SettlementRepository _settlements;
  final MemberRepository _members;
  final HouseViewModel _houses;
  final SyncViewModel _sync;

  // screen state
  Balances _balances = Balances.empty;
  List<Member> _memberList = const <Member>[];
  List<Settlement> _history = const <Settlement>[];
  bool _loading = false;
  String? _errorMessage;
  String? _message;

  // getters
  Balances get balances => _balances;
  List<Member> get members => _memberList;
  List<Settlement> get history => _history;
  bool get loading => _loading;
  String? get errorMessage => _errorMessage;
  String? get message => _message;

  // load balances for house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    // no house selected
    if (houseId == null) {
      _balances = Balances.empty;
      _memberList = const <Member>[];
      _history = const <Settlement>[];
      notifyListeners();
      return;
    }
    _loading = _balances.netCents.isEmpty;
    notifyListeners();
    // read members bills settlements
    _memberList = await _members.membersForHouse(houseId);
    final List<Expense> bills = await _expenses.billsForHouse(houseId);
    final List<Settlement> settlements = await _settlements.settlementsForHouse(houseId);
    // compute balances
    _balances = BalanceCalculator.calculate(
      members: _memberList,
      expenses: bills,
      settlements: settlements,
    );
    _history = settlements;
    _loading = false;
    notifyListeners();
  }

  // record suggested payment
  Future<void> settle(Transfer transfer) async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) return;
    // save settlement row
    await _settlements.recordPayment(
      houseId: houseId,
      fromUserId: transfer.fromUserId,
      toUserId: transfer.toUserId,
      amountCents: transfer.amountCents,
      date: DateTime.now(),
      note: 'Settle up',
    );
    _message = 'Payment recorded. Balances updated.';
    await _afterWrite();
  }

  // reload and sync
  Future<void> _afterWrite() async {
    await load();
    await _sync.syncNow();
  }

  // clear message
  void dismissMessage() {
    _message = null;
    notifyListeners();
  }
}
