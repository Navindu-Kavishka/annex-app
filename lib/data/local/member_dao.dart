import '../../models/member.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// read member list
class MemberDao {
  // constructor with store
  MemberDao(this._store);

  final SyncedStore _store;

  // load members of the house
  Future<List<Member>> membersForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.members,
      houseId: houseId,
    );
    // active members sorted by name
    return rows
        .map(Member.fromRow)
        .where((Member member) => member.active)
        .toList()
      ..sort((Member a, Member b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
  }
}
