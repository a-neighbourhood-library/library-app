import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in user, reduced to what the app needs.
/// [onboarded] becomes true once the name step was completed or skipped.
typedef AppUser = ({
  String email,
  String? name,
  String? libraryCard,
  bool onboarded,
});

/// Everything that can go wrong while signing in, with the text to show.
enum AuthFailure implements Exception {
  network('Немає з’єднання з інтернетом. Перевірте мережу та спробуйте ще раз.'),
  // Supabase reports a wrong and an expired code with the same error, so the
  // app tells them apart by the time when the code was sent.
  invalidCode('Неправильний код. Перевірте лист і спробуйте ще раз.'),
  // After a new code was sent the server does not say whether the entered code
  // is wrong or is the previous one, so the text covers both.
  wrongOrReplacedCode(
    'Код неправильний або вже недійсний. Введіть код з останнього листа.',
  ),
  expiredCode('Термін дії коду закінчився. Надішліть новий код.'),
  attemptsExhausted('Ви використали всі спроби. Надішліть новий код.'),
  codeLimitReached(
    'Ви вичерпали ліміт запитів коду. Спробуйте ще раз через 30 хвилин.',
  ),
  tooManyRequests('Забагато спроб. Зачекайте трохи та спробуйте ще раз.'),
  invalidEmail('Не вдалося надіслати код на цю адресу. Перевірте, чи правильна пошта.'),
  accountNotFound('Акаунта з такою поштою немає. Перевірте адресу або створіть акаунт.'),
  googleUnavailable('Вхід через Google ще налаштовується. Скористайтеся кодом із пошти.'),
  unknown('Виникла технічна помилка. Спробуйте ще раз.');

  const AuthFailure(this.message);

  final String message;

  static AuthFailure from(Object error) {
    if (error is AuthFailure) return error;
    if (error is TimeoutException) return network;
    if (error is AuthRetryableFetchException) {
      // No status code means that the server was never reached.
      return error.statusCode == null ? network : unknown;
    }
    if (error is AuthException) {
      return switch (error.code) {
        'otp_expired' => invalidCode,
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => tooManyRequests,
        // Sign-in without creating an account was asked for an unknown email.
        'otp_disabled' || 'signup_disabled' => accountNotFound,
        'email_address_invalid' ||
        'email_address_not_authorized' ||
        'validation_failed' => invalidEmail,
        _ => error.statusCode == '429' ? tooManyRequests : unknown,
      };
    }
    return unknown;
  }
}

/// Sign-in with a code sent by email. Methods throw [AuthFailure].
abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Emits whenever [currentUser] may have changed.
  Stream<void> get changes;

  /// With [createAccount] false, fails with [AuthFailure.accountNotFound] for
  /// an unknown email.
  Future<void> sendCode(String email, {required bool createAccount});
  Future<void> verifyCode({required String email, required String code});

  /// Finishes the name step; [name] is null when the user skips it.
  Future<void> completeProfile(String? name);

  /// Saves the card number; the library itself is not contacted yet.
  Future<void> linkLibraryCard(String number);
  Future<void> signInWithGoogle();
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);

  /// Required by FR-AUTH-029.
  static const _timeout = Duration(seconds: 15);

  final GoTrueClient _auth;

  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;
    if (user == null) return null;
    final data = user.userMetadata ?? const <String, dynamic>{};
    final name = data['display_name'];
    final libraryCard = data['library_card'];
    return (
      email: user.email ?? '',
      name: name is String && name.isNotEmpty ? name : null,
      libraryCard: libraryCard is String && libraryCard.isNotEmpty
          ? libraryCard
          : null,
      onboarded: data['onboarded'] == true,
    );
  }

  @override
  Stream<void> get changes => _auth.onAuthStateChange;

  @override
  Future<void> sendCode(String email, {required bool createAccount}) => _guard(
    () => _auth.signInWithOtp(email: email, shouldCreateUser: createAccount),
  );

  // TODO: needs a Google Cloud client and the Google provider in Supabase.
  @override
  Future<void> signInWithGoogle() async => throw AuthFailure.googleUnavailable;

  @override
  Future<void> verifyCode({required String email, required String code}) =>
      _guard(
        () => _auth.verifyOTP(email: email, token: code, type: OtpType.email),
      );

  @override
  Future<void> completeProfile(String? name) => _guard(
    () => _auth.updateUser(
      UserAttributes(data: {'onboarded': true, 'display_name': ?name}),
    ),
  );

  @override
  Future<void> linkLibraryCard(String number) => _guard(
    () => _auth.updateUser(UserAttributes(data: {'library_card': number})),
  );

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on AuthException {
      // The session is already removed from the phone; only the call that
      // revokes it on the server failed (for example, no internet).
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action().timeout(_timeout);
    } catch (error) {
      throw AuthFailure.from(error);
    }
  }
}
