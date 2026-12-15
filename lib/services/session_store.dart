import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// store token and house id
class SessionStore {
  // constructor with optional storage
  SessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  // storage keys
  static const String _tokenKey = 'authToken';
  static const String _houseIdKey = 'currentHouseId';
  static const String _houseNameKey = 'currentHouseName';
  static const String _userKey = 'currentUser';

  // secure storage instance
  final FlutterSecureStorage _storage;

  // cached session values
  String? _token;
  String? _houseId;
  String? _houseName;
  String? _userJson;

  // session getters
  String? get token => _token;
  String? get currentHouseId => _houseId;
  String? get currentHouseName => _houseName;
  String? get userJson => _userJson;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  // read storage at startup
  Future<void> load() async {
    _token = await _storage.read(key: _tokenKey);
    _houseId = await _storage.read(key: _houseIdKey);
    _houseName = await _storage.read(key: _houseNameKey);
    _userJson = await _storage.read(key: _userKey);
  }

  // save auth token
  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  // remove auth token
  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  // save current user
  Future<void> saveUserJson(String json) async {
    _userJson = json;
    await _storage.write(key: _userKey, value: json);
  }

  // remove current user
  Future<void> clearUserJson() async {
    _userJson = null;
    await _storage.delete(key: _userKey);
  }

  // save selected house
  Future<void> saveCurrentHouse({required String id, required String name}) async {
    _houseId = id;
    _houseName = name;
    await _storage.write(key: _houseIdKey, value: id);
    await _storage.write(key: _houseNameKey, value: name);
  }

  // clear selected house
  Future<void> clearCurrentHouse() async {
    _houseId = null;
    _houseName = null;
    await _storage.delete(key: _houseIdKey);
    await _storage.delete(key: _houseNameKey);
  }
}
