import 'api_client.dart';

// auth endpoints
class AuthApi {
  // constructor with api client
  AuthApi(this._client);

  final ApiClient _client;

  // user login
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) {
    return _client.post('/auth/login', body: <String, dynamic>{
      'email': email,
      'password': password,
    });
  }

  // register new user
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    return _client.post('/auth/register', body: <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      // optional phone number
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }

  // get current user
  Future<Map<String, dynamic>> me() => _client.getObject('/auth/me');

  // update profile fields
  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
  }) {
    // send updated profile
    return _client.put('/auth/me', body: <String, dynamic>{
      'name': name.trim(),
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }
}
