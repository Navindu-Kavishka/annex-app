import '../../models/house.dart';
import '../../services/session_store.dart';
import '../remote/houses_api.dart';

// houses and current house
class HouseRepository {
  HouseRepository({required HousesApi api, required SessionStore session})
      : _api = api,
        _session = session;

  // api and session store
  final HousesApi _api;
  final SessionStore _session;

  // saved house from storage
  String? get savedHouseId => _session.currentHouseId;
  String? get savedHouseName => _session.currentHouseName;

  // load my houses
  Future<List<House>> myHouses() async {
    final List<Map<String, dynamic>> json = await _api.mine();
    return json.map(House.fromJson).toList();
  }

  // create a new house
  Future<House> createHouse({
    required String name,
    String address = '',
    String landlordName = '',
    String landlordPhone = '',
  }) async {
    final Map<String, dynamic> json = await _api.create(
      name: name.trim(),
      address: address.trim(),
      landlordName: landlordName.trim(),
      landlordPhone: landlordPhone.trim(),
    );
    return House.fromJson(json);
  }

  // join house with invite code
  Future<House> joinHouse(String inviteCode) async {
    final Map<String, dynamic> json = await _api.join(inviteCode.trim().toUpperCase());
    return House.fromJson(json);
  }

  // remember chosen house
  Future<void> rememberHouse(House house) =>
      _session.saveCurrentHouse(id: house.id, name: house.name);

  // forget chosen house
  Future<void> forgetHouse() => _session.clearCurrentHouse();
}
