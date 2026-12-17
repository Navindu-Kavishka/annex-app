import 'package:uuid/uuid.dart';

import '../../models/settlement.dart';
import '../local/settlement_dao.dart';
import '../local/synced_store.dart';
import '../local/synced_tables.dart';

// record settlement
class SettlementRepository {
  // constructor with dependencies
  SettlementRepository({
    required SyncedStore store,
    required SettlementDao dao,
    required String Function() currentUserId,
    Uuid? uuid,
  })  : _store = store,
        _dao = dao,
        _currentUserId = currentUserId,
        _uuid = uuid ?? const Uuid();

  // store, dao and helpers
  final SyncedStore _store;
  final SettlementDao _dao;
  final String Function() _currentUserId;
  final Uuid _uuid;

  // load settlements of the house
  Future<List<Settlement>> settlementsForHouse(String houseId) =>
      _dao.settlementsForHouse(houseId);

  // record a payment
  Future<Settlement> recordPayment({
    required String houseId,
    required String fromUserId,
    required String toUserId,
    required int amountCents,
    required DateTime date,
    String note = '',
  }) async {
    // build the settlement
    final Settlement settlement = Settlement(
      id: _uuid.v4(),
      houseId: houseId,
      fromUserId: fromUserId,
      toUserId: toUserId,
      amountCents: amountCents,
      date: date.toUtc(),
      note: note.trim(),
      createdBy: _currentUserId(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save settlement to synced store
    await _store.addRecord(SyncedTables.settlements, settlement.toRow());
    return settlement;
  }

  // remove a payment
  Future<void> removePayment(Settlement settlement) async {
    final Map<String, Object?>? row =
        await _store.find(SyncedTables.settlements, settlement.id);
    // skip if not found
    if (row == null) return;
    await _store.removeRecord(SyncedTables.settlements, row);
  }
}
