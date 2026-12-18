import 'package:annex/data/remote/api_exception.dart';
import 'package:annex/data/repositories/auth_repository.dart';
import 'package:annex/models/user.dart';
import 'package:annex/viewmodels/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

// fake auth repository
class _FakeAuthRepository implements AuthRepository {
  // next sign in result
  ApiException? failWith;
  AppUser? _user;

  // current user getter
  @override
  AppUser? get currentUser => _user;

  @override
  bool get isSignedIn => _user != null;

  // fake sign in
  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final ApiException? problem = failWith;
    if (problem != null) throw problem;
    return _user = AppUser(id: 'u1', name: 'Amal', email: email);
  }

  // fake sign up
  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    return signIn(email: email, password: password);
  }

  // restore and sign out
  @override
  Future<AppUser?> restoreSession() async => _user;

  @override
  Future<void> signOut() async => _user = null;

  // ignore unused members
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuthRepository repository;
  late AuthViewModel auth;

  // fresh viewmodel per test
  setUp(() {
    repository = _FakeAuthRepository();
    auth = AuthViewModel(repository);
  });

  // wrong login shows message
  test('a 401 puts the server message on the ViewModel', () async {
    repository.failWith = const ApiException(
      statusCode: 401,
      code: 'invalid_credentials',
      message: 'Email or password is wrong',
    );

    final bool ok = await auth.signIn(email: 'amal@example.com', password: 'nope');

    // check error state
    expect(ok, isFalse);
    expect(auth.errorMessage, 'Email or password is wrong');
    expect(auth.busy, isFalse);
    expect(auth.isSignedIn, isFalse);
  });

  // field errors on signup
  test('a 400 puts the field messages on fieldErrors', () async {
    repository.failWith = const ApiException(
      statusCode: 400,
      code: 'validation_failed',
      message: 'Please fix the highlighted fields',
      fields: <String, String>{'email': 'That email is already registered'},
    );

    final bool ok = await auth.signUp(
      name: 'Amal',
      email: 'amal@example.com',
      password: 'secret1',
    );

    expect(ok, isFalse);
    expect(auth.fieldErrors['email'], 'That email is already registered');
  });

  // success clears old errors
  test('a success returns true and clears old errors', () async {
    repository.failWith = const ApiException(statusCode: 401, code: 'x', message: 'old');
    await auth.signIn(email: 'amal@example.com', password: 'nope');
    repository.failWith = null;

    final bool ok = await auth.signIn(email: 'amal@example.com', password: 'secret1');

    // check signed in state
    expect(ok, isTrue);
    expect(auth.errorMessage, isNull);
    expect(auth.fieldErrors, isEmpty);
    expect(auth.user?.name, 'Amal');
  });
}