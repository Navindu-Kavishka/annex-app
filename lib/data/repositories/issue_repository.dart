import 'package:uuid/uuid.dart';

import '../../models/issue.dart';
import '../local/issue_dao.dart';
import '../local/synced_store.dart';
import '../local/synced_tables.dart';

// house issue reporting
class IssueRepository {
  // constructor with dependencies
  IssueRepository({
    required SyncedStore store,
    required IssueDao dao,
    required String Function() currentUserId,
    Uuid? uuid,
  })  : _store = store,
        _dao = dao,
        _currentUserId = currentUserId,
        _uuid = uuid ?? const Uuid();

  // store and helper fields
  final SyncedStore _store;
  final IssueDao _dao;
  final String Function() _currentUserId;
  final Uuid _uuid;

  // load issues of the house
  Future<List<Issue>> issuesForHouse(String houseId) => _dao.issuesForHouse(houseId);

  // report a new issue
  Future<Issue> reportIssue({
    required String houseId,
    required String title,
    required String description,
    required String priority,
  }) async {
    final Issue issue = Issue(
      id: _uuid.v4(),
      houseId: houseId,
      title: title.trim(),
      description: description.trim(),
      priority: priority,
      reportedBy: _currentUserId(),
      updatedAt: DateTime.now().toUtc(),
    );
    // save issue for syncing
    await _store.addRecord(SyncedTables.issues, issue.toRow());
    return issue;
  }

  // edit issue details
  Future<void> editIssue(
    Issue issue, {
    required String title,
    required String description,
    required String priority,
  }) async {
    await _saveIssue(
      issue.copyWith(
        title: title.trim(),
        description: description.trim(),
        priority: priority,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  // change issue status
  Future<void> setStatus(Issue issue, String status) async {
    await _saveIssue(
      issue.copyWith(status: status, updatedAt: DateTime.now().toUtc()),
    );
  }

  // delete an issue
  Future<void> removeIssue(Issue issue) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.issues, issue.id);
    if (row == null) return;
    await _store.removeRecord(SyncedTables.issues, row);
  }

  // save changed issue
  Future<void> _saveIssue(Issue next) async {
    final Map<String, Object?>? row = await _store.find(SyncedTables.issues, next.id);
    if (row == null) return;
    await _store.changeRecord(SyncedTables.issues, next.toRow());
  }
}
