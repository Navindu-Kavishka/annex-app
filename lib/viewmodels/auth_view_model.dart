import 'package:flutter/foundation.dart';

import '../data/remote/api_exception.dart';
import '../data/repositories/auth_repository.dart';
import '../models/user.dart';

// login and register state
class AuthViewModel extends ChangeNotifier {
  // constructor with repository
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  // screen state fields
  bool _busy = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  // state getters
  AppUser? get user => _repository.currentUser;
  bool get isSignedIn => _repository.isSignedIn;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;

  // refresh profile at startup
  Future<void> restore() async {
    await _repository.restoreSession();
    notifyListeners();
  }

  // sign in with email
  Future<bool> signIn({required String email, required String password}) {
    return _runAuthCall(() => _repository.signIn(email: email, password: password));
  }

  // register new account
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    return _runAuthCall(
      () => _repository.signUp(
        name: name,
        email: email,
        password: password,
        phone: phone,
      ),
    );
  }

  // sign out and reset
  Future<void> signOut() async {
    await _repository.signOut();
    _clearState();
    notifyListeners();
  }

  // run profile update call
  Future<bool> updateProfile({required String name, String? phone}) {
    return _runAuthCall(() => _repository.updateProfile(name: name, phone: phone));
  }

  // handle auth call state
  Future<bool> _runAuthCall(Future<AppUser> Function() action) async {
    // mark as busy
    _busy = true;
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();
    // run the auth call
    try {
      await action();
      _busy = false;
      notifyListeners();
      return true;
    } on ApiException catch (problem) {
      _errorMessage = problem.message;
      _fieldErrors = problem.fields;
      _busy = false;
      notifyListeners();
      return false;
    }
  }

  // reset screen state
  void _clearState() {
    _busy = false;
    _errorMessage = null;
    _fieldErrors = const <String, String>{};
  }
}