import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/auth_providers.dart';
import 'auth/auth_repository.dart';
import 'auth/code_screen.dart';
import 'auth/email_screen.dart';
import 'auth/name_screen.dart';
import 'auth/success_screen.dart';
import 'screens/main_screen.dart';
import 'screens/personal_data_screen.dart';

abstract final class Routes {
  static const login = '/login';
  static const code = '/login/code';
  static const name = '/name';
  static const success = '/success';

  /// The main screen with the bottom menu; it opens on "Мої терміни".
  static const account = '/account';
  static const personalData = '/account/personal-data';
}

/// Where to send the user instead of [location], or null to stay.
String? redirectFor({
  required String location,
  required AppUser? user,
  required bool hasPendingCode,
}) {
  // Also after signing in: the code screen shows the confirmation first and
  // then clears the pending code.
  if (location == Routes.code && hasPendingCode) return null;
  if (user == null) return location == Routes.login ? null : Routes.login;
  if (!user.onboarded) return location == Routes.name ? null : Routes.name;
  return switch (location) {
    Routes.name => Routes.success,
    Routes.login || Routes.code => Routes.account,
    _ => null,
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(currentUserProvider, (_, _) => refresh.value++);
  ref.listen(pendingCodeProvider, (_, next) {
    if (next == null) refresh.value++;
  });

  final router = GoRouter(
    initialLocation: Routes.account,
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(
      location: state.matchedLocation,
      user: ref.read(currentUserProvider),
      hasPendingCode: ref.read(pendingCodeProvider) != null,
    ),
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const EmailScreen(),
        routes: [
          GoRoute(
            path: 'code',
            builder: (context, state) => const CodeScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.name,
        builder: (context, state) => const NameScreen(),
      ),
      GoRoute(
        path: Routes.success,
        builder: (context, state) => const SuccessScreen(),
      ),
      GoRoute(
        path: Routes.account,
        builder: (context, state) => const MainScreen(),
        routes: [
          GoRoute(
            path: 'personal-data',
            builder: (context, state) => const PersonalDataScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
