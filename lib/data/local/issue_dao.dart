import '../../models/issue.dart';
import 'synced_store.dart';
import 'synced_tables.dart';

// read punch list items
class IssueDao {
  IssueDao(this._store);

  final SyncedStore _store;

  // sort open issues first
  static const Map<String, int> _statusRank = <String, int>{
    'open': 0,
    'in_progress': 1,
    'fixed': 2,
  };
  // priority sort order
  static const Map<String, int> _priorityRank = <String, int>{
    'high': 0,
    'medium': 1,
    'low': 2,
  };

  // load issues of the house
  Future<List<Issue>> issuesForHouse(String houseId) async {
    final List<Map<String, Object?>> rows = await _store.rowsOf(
      SyncedTables.issues,
      houseId: houseId,
    );
    final List<Issue> issues = rows.map(Issue.fromRow).toList();
    // sort by status then priority
    issues.sort((Issue a, Issue b) {
      final int byStatus =
          (_statusRank[a.status] ?? 9).compareTo(_statusRank[b.status] ?? 9);
      if (byStatus != 0) return byStatus;
      return (_priorityRank[a.priority] ?? 9).compareTo(_priorityRank[b.priority] ?? 9);
    });
    return issues;
  }
}
