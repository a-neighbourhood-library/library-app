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

/// The email that a code was sent to, and when.
typedef PendingCode = ({String email, DateTime sentAt});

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
        DateTime.now().difference(last.sentAt) < resendDelay) {
      return;
    }
    await ref
        .read(authRepositoryProvider)
        .sendCode(email, createAccount: createAccount);
    state = (email: email, sentAt: DateTime.now());
  }

  void clear() => state = null;
}
