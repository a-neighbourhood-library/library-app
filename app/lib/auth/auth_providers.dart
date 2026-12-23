import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';
import 'test_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => useTestLogin
      ? TestAuthRepository()
      : SupabaseAuthRepository(Supabase.instance.client.auth),
);

final currentUserProvider = NotifierProvider<CurrentUser, AppUser?>(
  CurrentUser.new,
);

class CurrentUser extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.changes.listen(
      (_) => state = repository.currentUser,
      // For example, the session could not be refreshed offline. The user
      // stays signed in and Supabase retries by itself.
      onError: (Object _) {},
    );
    ref.onDispose(subscription.cancel);
    return repository.currentUser;
  }
}

/// How long to wait before another code can be requested. Supabase enforces
/// the same 60 seconds by default.
const resendDelay = Duration(seconds: 60);

/// How long a code can be used. Keep it equal to "Email OTP expiration" in
/// Supabase, which is what really makes a code stop working.
const codeLifetime = Duration(minutes: 10);

/// Wrong entries allowed for one code. Supabase has no such limit, so this one
/// protects only the app, not direct requests to the API.
const maxCodeAttempts = 5;

/// The current time; replaced in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The email that a code was sent to, when, and how many times a wrong code
/// was entered since then.
typedef PendingCode = ({String email, DateTime sentAt, int failedAttempts});

final pendingCodeProvider = NotifierProvider<PendingCodeNotifier, PendingCode?>(
  PendingCodeNotifier.new,
);

class PendingCodeNotifier extends Notifier<PendingCode?> {
  @override
  PendingCode? build() => null;

  /// Sends a code unless one was sent to the same address a moment ago, for
  /// example when the user goes back and continues with the same email.
  Future<void> request(String email, {required bool createAccount}) async {
    final last = state;
    if (last != null &&
        last.email == email &&
        ref.read(clockProvider)().difference(last.sentAt) < resendDelay) {
      return;
    }
    await ref
        .read(authRepositoryProvider)
        .sendCode(email, createAccount: createAccount);
    state = (
      email: email,
      sentAt: ref.read(clockProvider)(),
      failedAttempts: 0,
    );
  }

  /// Signs in with [code]. Throws [AuthFailure]; only a wrong code uses up an
  /// attempt, a network error does not.
  Future<void> verify(String code) async {
    final pending = state;
    if (pending == null) throw AuthFailure.expiredCode;
    if (pending.failedAttempts >= maxCodeAttempts) {
      throw AuthFailure.attemptsExhausted;
    }
    final age = ref.read(clockProvider)().difference(pending.sentAt);
    if (age >= codeLifetime) throw AuthFailure.expiredCode;

    try {
      await ref
          .read(authRepositoryProvider)
          .verifyCode(email: pending.email, code: code);
    } on AuthFailure catch (error) {
      if (error != AuthFailure.invalidCode) rethrow;
      final failedAttempts = pending.failedAttempts + 1;
      // Another code may have been requested in the meantime.
      if (state == pending) {
        state = (
          email: pending.email,
          sentAt: pending.sentAt,
          failedAttempts: failedAttempts,
        );
      }
      if (failedAttempts >= maxCodeAttempts) {
        throw AuthFailure.attemptsExhausted;
      }
      rethrow;
    }
  }

  void clear() => state = null;
}
