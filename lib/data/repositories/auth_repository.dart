import 'dart:convert';

import '../../models/user.dart';
import '../../services/session_store.dart';
import '../remote/api_exception.dart';
import '../remote/auth_api.dart';

// manage token and user
class AuthRepository {
  // constructor with api and session
  AuthRepository({required AuthApi api, required SessionStore session})
      : _api = api,
        _session = session;

  // dependencies
  final AuthApi _api;
  final SessionStore _session;

  // signed-in user in memory
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;

  // check token is stored
  bool get isSignedIn => _session.hasToken;

  // sign in with email
  Future<AppUser> signIn({required String email, required String password}) async {
    final Map<String, dynamic> json = await _api.login(
      email: email.trim().toLowerCase(),
      password: password,
    );
    return _acceptSession(json);
  }

  // create new account
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final Map<String, dynamic> json = await _api.register(
      name: name.trim(),
      email: email.trim().toLowerCase(),
      password: password,
      phone: phone,
    );
    return _acceptSession(json);
  }

  // save profile and cache locally
  Future<AppUser> updateProfile({required String name, String? phone}) async {
    final AppUser user = AppUser.fromJson(
      await _api.updateProfile(name: name, phone: phone),
    );
    // save updated user locally
    _currentUser = user;
    await _session.saveUserJson(jsonEncode(user.toJson()));
    return user;
  }

  // restore session at startup
  Future<AppUser?> restoreSession() async {
    // no token, no session
    if (!isSignedIn) return null;
    final String? cached = _session.userJson;
    if (cached != null) {
      _currentUser = AppUser.fromJson(Map<String, dynamic>.from(jsonDecode(cached) as Map));
    }
    // refresh profile from server
    try {
      final AppUser user = AppUser.fromJson(await _api.me());
      _currentUser = user;
      await _session.saveUserJson(jsonEncode(user.toJson()));
    } on ApiException catch (error) {
      // token rejected, sign out
      if (error.isUnauthorized) {
        await signOut();
        return null;
      }
      // keep token and cached user
    }
    return _currentUser;
  }

  // sign out and clear storage
  Future<void> signOut() async {
    _currentUser = null;
    await _session.clearToken();
    await _session.clearUserJson();
    await _session.clearCurrentHouse();
  }

  // save token and user
  Future<AppUser> _acceptSession(Map<String, dynamic> json) async {
    final String? token = json['token'] as String?;
    final Object? user = json['user'];
    // check response has token
    if (token == null || user is! Map) {
      throw const ApiException(
        statusCode: 0,
        code: 'bad_response',
        message: 'The server did not send a token. Try again.',
      );
    }
    // store token on the phone
    await _session.saveToken(token);
    final AppUser signedIn = AppUser.fromJson(Map<String, dynamic>.from(user));
    _currentUser = signedIn;
    await _session.saveUserJson(jsonEncode(signedIn.toJson()));
    return signedIn;
  }
}