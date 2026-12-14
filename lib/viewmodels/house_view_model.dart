import 'package:flutter/foundation.dart';

import '../data/remote/api_exception.dart';
import '../data/repositories/house_repository.dart';
import '../models/house.dart';

// current house state
class HouseViewModel extends ChangeNotifier {
  HouseViewModel(this._repository);

  final HouseRepository _repository;

  // house state
  List<House> _houses = const <House>[];
  House? _selected;
  bool _busy = false;
  String? _errorMessage;

  // getters for the screens
  List<House> get houses => _houses;
  House? get selectedHouse => _selected;
  String? get selectedHouseId => _selected?.id;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;
  bool get hasHouse => _selected != null;

  // load user houses
  Future<void> load() async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _houses = await _repository.myHouses();
      final String? savedId = _repository.savedHouseId;
      _selected = _houseWithId(savedId) ?? (_houses.isEmpty ? null : _houses.first);
      if (_selected != null) await _repository.rememberHouse(_selected!);
    } on ApiException catch (problem) {
      _errorMessage = problem.message;
      final String? savedId = _repository.savedHouseId;
      if (savedId != null) {
        _selected = House(id: savedId, name: _repository.savedHouseName ?? 'My house');
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // create a new house
  Future<bool> createHouse({
    required String name,
    String address = '',
    String landlordName = '',
    String landlordPhone = '',
  }) {
    return _runHouseCall(
      () => _repository.createHouse(
        name: name,
        address: address,
        landlordName: landlordName,
        landlordPhone: landlordPhone,
      ),
    );
  }

  // join house with invite code
  Future<bool> joinHouse(String inviteCode) {
    return _runHouseCall(() => _repository.joinHouse(inviteCode));
  }

  // switch to another house
  Future<void> selectHouse(House house) async {
    _selected = house;
    await _repository.rememberHouse(house);
    notifyListeners();
  }

  // leave current house
  Future<void> forgetHouse() async {
    _selected = null;
    await _repository.forgetHouse();
    notifyListeners();
  }

  // run create or join call
  Future<bool> _runHouseCall(Future<House> Function() action) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final House house = await action();
      // add house if new
      if (!_houses.any((House existing) => existing.id == house.id)) {
        _houses = <House>[..._houses, house];
      }
      _selected = house;
      await _repository.rememberHouse(house);
      return true;
    } on ApiException catch (problem) {
      _errorMessage = problem.message;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // find house by id
  House? _houseWithId(String? id) {
    if (id == null) return null;
    for (final House house in _houses) {
      if (house.id == id) return house;
    }
    return null;
  }
}
