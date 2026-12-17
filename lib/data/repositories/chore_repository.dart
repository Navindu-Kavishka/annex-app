import 'package:uuid/uuid.dart';

import '../../models/chore.dart';
import '../local/chore_dao.dart';
import '../local/synced_store.dart';
import '../local/synced_tables.dart';

// create edit and complete chores
class ChoreRepository {
  // constructor with dependencies
  ChoreRepository({
    required SyncedStore store,
    required ChoreDao dao,
    required String Function() currentUserId,
    Uuid? uuid,
  })  : _store = store,
        _dao = dao,
        _currentUserId = currentUserId,
        _uuid = uuid ?? const Uuid();

  // store, dao and helpers
  final SyncedStore _store;
  final ChoreDao _dao;
  final String Function() _currentUserId;
  final Uuid _uuid;

  // load chores of the house
  Future<List<Chore>> choresForHouse(String houseId) => _dao.choresForHouse(houseId);

  // load chore history
  Future<List<ChoreLog>> logsForChore(String houseId, String choreId) =>
      _dao.logsForChore(houseId, choreId);

  // count completions per person
  Future<Map<String, int>> countsFor(String houseId, String choreId) =>
      _dao.countsFor(houseId, choreId);

  // add a new chore
  Future<Chore> addChore({
    required String houseId,
    required String title,
    required String frequency,
    required List<String> rotation,
  }) async {
    final Chore chore = Chore(
      id: _uuid.v4(),
      houseId: houseId,
      title: title.trim(),
      frequency: frequency,
      rotation: rotation,
      createdBy: _currentUserId(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save chore to store
    await _store.addRecord(SyncedTables.chores, chore.toRow());
    return chore;
  }

  // edit a chore
  Future<void> editChore(
    Chore chore, {
    required String title,
    required String frequency,
    required List<String> rotation,
  }) async {
    // find existing chore row
    final Map<String, Object?>? row = await _store.find(SyncedTables.chores, chore.id);
    if (row == null) return;
    final Chore next = chore.copyWith(
      title: title.trim(),
      frequency: frequency,
      rotation: rotation,
      // keep index in range
      currentIndex: rotation.isEmpty ? 0 : chore.currentIndex % rotation.length,
      updatedAt: DateTime.now().toUtc(),
    );
    // save edited chore
    await _store.changeRecord(SyncedTables.chores, next.toRow());
  }

  // delete a chore
  Future<void> removeChore(Chore chore) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.chores, chore.id);
    if (row == null) return;
    await _store.removeRecord(SyncedTables.chores, row);
  }

  // mark chore done
  Future<Chore?> markDone(Chore chore) async {
    // skip empty rotation
    if (chore.rotation.isEmpty) return null;
    final Map<String, Object?>? row = await _store.find(SyncedTables.chores, chore.id);
    if (row == null) return null;

    // current user and time
    final String doneBy = _currentUserId();
    final DateTime now = DateTime.now().toUtc();
    // move turn to next person
    final Chore next = chore.copyWith(
      currentIndex: (chore.currentIndex + 1) % chore.rotation.length,
      lastDoneBy: doneBy,
      lastDoneAt: now,
      updatedAt: now,
    );
    // save updated chore
    await _store.changeRecord(SyncedTables.chores, next.toRow());

    // save history row locally
    await _store.writeLocal(
      SyncedTables.choreLogs,
      ChoreLog(
        id: _uuid.v4(),
        houseId: chore.houseId,
        choreId: chore.id,
        doneBy: doneBy,
        doneAt: now,
      ).toJson(),
    );
    // return updated chore
    return next;
  }
}
