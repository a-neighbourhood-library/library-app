import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_repository.dart';

/// TEMP: sign in without Supabase while the email setup is not ready.
/// On in debug and off in release by default. Change it with
/// --dart-define=TEST_LOGIN=false (real sign-in in debug) or
/// --dart-define=TEST_LOGIN=true (a release build for testers, never a store).
const useTestLogin = bool.fromEnvironment(
  'TEST_LOGIN',
  defaultValue: kDebugMode,
);

const testLoginCode = '123456';

/// Sends no emails and accepts only [testLoginCode]. The user is kept in
/// memory, so restarting the app signs out.
class TestAuthRepository implements AuthRepository {
  final _changes = StreamController<void>.broadcast();
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> sendCode(String email, {required bool createAccount}) async {}

  @override
  Future<void> signInWithGoogle() async =>
      _signIn('google@test.com');

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    if (code != testLoginCode) throw AuthFailure.invalidCode;
    _signIn(email);
  }

  @override
  Future<void> completeProfile(String? name) async {
    final user = _user;
    if (user == null) throw AuthFailure.unknown;
    _setUser((
      email: user.email,
      name: name,
      libraryCard: user.libraryCard,
      onboarded: true,
    ));
  }

  @override
  Future<void> linkLibraryCard(String number) async {
    final user = _user;
    if (user == null) throw AuthFailure.unknown;
    _setUser((
      email: user.email,
      name: user.name,
      libraryCard: number,
      onboarded: user.onboarded,
    ));
  }

  @override
  Future<void> signOut() async => _setUser(null);

  void _signIn(String email) => _setUser((
    email: email,
    name: null,
    libraryCard: null,
    onboarded: false,
  ));

  void _setUser(AppUser? user) {
    _user = user;
    _changes.add(null);
  }
}
