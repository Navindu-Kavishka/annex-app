import 'package:flutter/foundation.dart';

import '../data/repositories/issue_repository.dart';
import '../models/issue.dart';
import 'house_view_model.dart';
import 'sync_view_model.dart';

// punch list with filter chips
class IssueViewModel extends ChangeNotifier {
  // constructor with dependencies
  IssueViewModel({
    required IssueRepository repository,
    required HouseViewModel houses,
    required SyncViewModel sync,
  })  : _repository = repository,
        _houses = houses,
        _sync = sync;

  // repositories and other view models
  final IssueRepository _repository;
  final HouseViewModel _houses;
  final SyncViewModel _sync;

  // issue list state
  List<Issue> _all = const <Issue>[];
  String _status = '';
  bool _loading = false;
  String? _message;

  // public getters
  bool get loading => _loading;
  String? get message => _message;
  String get status => _status;

  // empty filter shows everything
  List<Issue> get issues => _status.isEmpty
      ? _all
      : _all.where((Issue issue) => issue.status == _status).toList();

  // count open issues
  int get openCount => _all.where((Issue issue) => issue.isOpen).length;

  // find issue by id
  Issue? byId(String id) {
    for (final Issue issue in _all) {
      if (issue.id == id) return issue;
    }
    return null;
  }

  // toggle chip filter
  void filterByStatus(String status) {
    _status = _status == status ? '' : status;
    notifyListeners();
  }

  // load issues for the house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    // no house selected
    if (houseId == null) {
      _all = const <Issue>[];
      notifyListeners();
      return;
    }
    _loading = _all.isEmpty;
    notifyListeners();
    _all = await _repository.issuesForHouse(houseId);
    _loading = false;
    notifyListeners();
  }

  // report a new issue
  Future<void> reportIssue({
    required String title,
    required String description,
    required String priority,
  }) async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) return;
    await _repository.reportIssue(
      houseId: houseId,
      title: title,
      description: description,
      priority: priority,
    );
    _message = 'Reported. The landlord can be told.';
    await _afterWrite();
  }

  // edit an issue
  Future<void> editIssue(
    Issue issue, {
    required String title,
    required String description,
    required String priority,
  }) async {
    await _repository.editIssue(
      issue,
      title: title,
      description: description,
      priority: priority,
    );
    _message = 'Issue updated.';
    await _afterWrite();
  }

  // change issue status
  Future<void> setStatus(Issue issue, String status) async {
    await _repository.setStatus(issue, status);
    _message = status == 'fixed'
        ? 'Marked fixed. Nice.'
        : 'Status is now ${status.replaceAll('_', ' ')}.';
    await _afterWrite();
  }

  // remove an issue
  Future<void> removeIssue(Issue issue) async {
    await _repository.removeIssue(issue);
    _message = 'Issue removed.';
    await _afterWrite();
  }

  // reload and sync after changes
  Future<void> _afterWrite() async {
    await load();
    await _sync.syncNow();
  }

  // clear the message
  void dismissMessage() {
    _message = null;
    notifyListeners();
  }
}
