import '../../models/chore.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// chore wheel queries
class ChoreDao {
  ChoreDao(this._store);

  // local synced store
  final SyncedStore _store;

  // load chores of the house
  Future<List<Chore>> choresForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.chores,
      houseId: houseId,
    );
    // map rows to chores
    final List<Chore> chores = rows.map(Chore.fromRow).toList();
    // order chores by title
    chores.sort(
      (Chore a, Chore b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    return chores;
  }

  // newest history first
  Future<List<ChoreLog>> logsForChore(String houseId, String choreId) async {
    // load chore log rows
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.choreLogs,
      houseId: houseId,
    );
    // keep logs for this chore
    final List<ChoreLog> logs = rows
        .map(ChoreLog.fromRow)
        .where((ChoreLog log) => log.choreId == choreId && !log.deleted)
        .toList();
    // sort newest first
    logs.sort((ChoreLog a, ChoreLog b) => b.doneAt.compareTo(a.doneAt));
    return logs;
  }

  // count completions per person
  Future<Map<String, int>> countsFor(String houseId, String choreId) async {
    // count logs per person
    final Map<String, int> counts = <String, int>{};
    for (final ChoreLog log in await logsForChore(houseId, choreId)) {
      counts[log.doneBy] = (counts[log.doneBy] ?? 0) + 1;
    }
    return counts;
  }
}
