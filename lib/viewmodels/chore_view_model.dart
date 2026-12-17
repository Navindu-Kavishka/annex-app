import 'package:flutter/foundation.dart';

import '../data/repositories/chore_repository.dart';
import '../models/chore.dart';
import 'house_view_model.dart';
import 'sync_view_model.dart';

// chore wheel state
class ChoreViewModel extends ChangeNotifier {
  // constructor with dependencies
  ChoreViewModel({
    required ChoreRepository repository,
    required HouseViewModel houses,
    required SyncViewModel sync,
  })  : _repository = repository,
        _houses = houses,
        _sync = sync;

  // repository and other view models
  final ChoreRepository _repository;
  final HouseViewModel _houses;
  final SyncViewModel _sync;

  // chore list and screen state
  List<Chore> _chores = const <Chore>[];
  final Map<String, List<ChoreLog>> _logs = <String, List<ChoreLog>>{};
  bool _loading = false;
  String? _message;
  String? _errorMessage;

  // getters for the screen
  List<Chore> get chores => _chores;
  bool get loading => _loading;
  String? get message => _message;
  String? get errorMessage => _errorMessage;

  // history of one chore
  List<ChoreLog> logsOf(String choreId) => _logs[choreId] ?? const <ChoreLog>[];

  // chores on user's turn
  List<Chore> myTurn(String userId) =>
      _chores.where((Chore chore) => chore.currentUserId == userId).toList();

  // find chore by id
  Chore? byId(String id) {
    for (final Chore chore in _chores) {
      if (chore.id == id) return chore;
    }
    return null;
  }

  // load chores of the house
  Future<void> load() async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) {
      _chores = const <Chore>[];
      notifyListeners();
      return;
    }
    _loading = _chores.isEmpty;
    notifyListeners();
    _chores = await _repository.choresForHouse(houseId);
    // load logs per chore
    for (final Chore chore in _chores) {
      _logs[chore.id] = await _repository.logsForChore(houseId, chore.id);
    }
    _loading = false;
    notifyListeners();
  }

  // add a new chore
  Future<void> addChore({
    required String title,
    required String frequency,
    required List<String> rotation,
  }) async {
    final String? houseId = _houses.selectedHouseId;
    if (houseId == null) return;
    await _repository.addChore(
      houseId: houseId,
      title: title,
      frequency: frequency,
      rotation: rotation,
    );
    _message = 'Chore added.';
    await _afterWrite();
  }

  // edit a chore
  Future<void> editChore(
    Chore chore, {
    required String title,
    required String frequency,
    required List<String> rotation,
  }) async {
    await _repository.editChore(
      chore,
      title: title,
      frequency: frequency,
      rotation: rotation,
    );
    _message = 'Chore updated.';
    await _afterWrite();
  }

  // remove a chore
  Future<void> removeChore(Chore chore) async {
    await _repository.removeChore(chore);
    _message = 'Chore removed.';
    await _afterWrite();
  }

  // pass turn to next person
  Future<void> markDone(Chore chore) async {
    final Chore? next = await _repository.markDone(chore);
    _message = next == null ? 'Nothing to do.' : 'Marked done. The turn moved on.';
    await _afterWrite();
  }

  // reload and sync after change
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
