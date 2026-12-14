import 'api_client.dart';

// auth endpoints
class AuthApi {
  AuthApi(this._client);

  // shared http client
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

  // user sign up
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

  // load current user
  Future<Map<String, dynamic>> me() => _client.getObject('/auth/me');
}
