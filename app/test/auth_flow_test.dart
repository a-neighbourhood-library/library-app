import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_app/auth/auth_providers.dart';
import 'package:library_app/auth/auth_repository.dart';
import 'package:library_app/auth/test_auth_repository.dart';
import 'package:library_app/connection.dart';
import 'package:library_app/main.dart';
import 'package:library_app/router.dart';
import 'package:library_app/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.onboarded = false});

  final _changes = StreamController<void>.broadcast();
  bool onboarded;
  bool offline = false;
  bool broken = false;
  int codesSent = 0;

  @override
  AppUser? currentUser;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<void> sendCode(String email, {required bool createAccount}) async {
    if (offline) throw AuthFailure.network;
    if (!createAccount && !onboarded) throw AuthFailure.accountNotFound;
    codesSent++;
  }

  @override
  Future<void> verifyCode({required String email, required String code}) async {
    if (code != '123456') throw AuthFailure.invalidCode;
    currentUser = (
      email: email,
      name: null,
      libraryCard: null,
      onboarded: onboarded,
    );
    _changes.add(null);
  }

  @override
  Future<void> signInWithGoogle() async => throw AuthFailure.googleUnavailable;

  @override
  Future<void> completeProfile(String? name) async {
    if (broken) throw AuthFailure.unknown;
    currentUser = (
      email: currentUser!.email,
      name: name,
      libraryCard: null,
      onboarded: true,
    );
    _changes.add(null);
  }

  @override
  Future<void> linkLibraryCard(String number) async {
    final user = currentUser!;
    currentUser = (
      email: user.email,
      name: user.name,
      libraryCard: number,
      onboarded: true,
    );
    _changes.add(null);
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    _changes.add(null);
  }
}

Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  Future<bool> Function()? isOnline,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        connectionCheckProvider.overrideWithValue(
          isOnline ?? () async => true,
        ),
      ],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> requestCode(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), ' Kristina@gmail.com ');
  await tester.pump();
  await tester.tap(find.byType(FilledButton));
  await tester.pumpAndSettle();
}

/// Enters the right code and waits until its confirmation is over.
Future<void> confirmCode(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '123456');
  await tester.pump();
  await tester.pump();
  expect(find.text('Код підтверджено'), findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

const AppUser signedInUser = (
  email: 'a@b.ua',
  name: 'Оля',
  libraryCard: null,
  onboarded: true,
);

const welcome = 'Раді вас бачити у нашому додатку';

void main() {
  testWidgets('new user: email, wrong code, right code, name, sign out', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    expect(find.text(welcome), findsOneWidget);

    await requestCode(tester);
    expect(find.textContaining('kristina@gmail.com'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.invalidCode.message), findsOneWidget);

    await confirmCode(tester);
    expect(find.text('Як до вас звертатися?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Кристина');
    await tester.pump();
    await tester.tap(find.text('Продовжити'));
    await tester.pumpAndSettle();
    expect(find.text('Вітаємо! Акаунт успішно створено'), findsOneWidget);

    await tester.tap(find.text('Перейти до особистого кабінету'));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Кристина!'), findsOneWidget);

    await tester.tap(find.text('Вийти'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Вийти'));
    await tester.pumpAndSettle();
    expect(find.text(welcome), findsOneWidget);
  });

  testWidgets('returning user goes straight to the account', (tester) async {
    await pumpApp(tester, FakeAuthRepository(onboarded: true));
    await requestCode(tester);
    await confirmCode(tester);
    expect(find.text('Особистий кабінет'), findsOneWidget);
  });

  testWidgets('name step can be skipped', (tester) async {
    final repository = FakeAuthRepository();
    await pumpApp(tester, repository);
    await requestCode(tester);
    await confirmCode(tester);
    await tester.tap(find.text('Пропустити'));
    await tester.pumpAndSettle();
    expect(find.text('Вітаємо! Акаунт успішно створено'), findsOneWidget);
    expect(repository.currentUser?.name, isNull);
  });

  testWidgets('offline error keeps the email and can be retried', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..offline = true;
    await pumpApp(tester, repository);
    await requestCode(tester);
    expect(find.byType(NetworkBanner), findsOneWidget);

    repository.offline = false;
    await tester.tap(find.text('Повторити спробу'));
    await tester.pumpAndSettle();
    expect(find.text('Код підтвердження'), findsOneWidget);
  });

  testWidgets('going back with the same email does not send a second code', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await pumpApp(tester, repository);
    await requestCode(tester);
    await tester.tap(find.text('Змінити'));
    await tester.pumpAndSettle();
    await requestCode(tester);
    expect(find.text('Код підтвердження'), findsOneWidget);
    expect(repository.codesSent, 1);
  });

  testWidgets('signing in to an unknown account shows an error', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();
    expect(find.text('З поверненням!'), findsOneWidget);
    await requestCode(tester);
    expect(find.text(AuthFailure.accountNotFound.message), findsOneWidget);
  });

  testWidgets('Google button explains that it is not ready', (tester) async {
    await pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('Увійти через Google'));
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.googleUnavailable.message), findsOneWidget);
  });

  testWidgets('name can be changed in personal data', (tester) async {
    final repository = FakeAuthRepository()
      ..currentUser = signedInUser;
    await pumpApp(tester, repository);
    await tester.tap(find.text('Особисті дані'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ольга');
    await tester.pump();
    await tester.tap(find.text('Зберегти'));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Ольга!'), findsOneWidget);
  });

  testWidgets('full account: library card', (tester) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(tester, repository);
    await tester.tap(find.text('Розгорнути список'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    await tester.tap(find.text('Прив’язати читацький квиток'));
    await tester.pumpAndSettle();
    expect(find.text('№ 12345'), findsOneWidget);
  });

  testWidgets('opening the app offline', (tester) async {
    var online = false;
    await pumpApp(tester, FakeAuthRepository(), isOnline: () async => online);
    expect(find.text('Немає з’єднання з інтернетом'), findsOneWidget);

    online = true;
    await tester.tap(find.text('Повторити спробу'));
    await tester.pumpAndSettle();
    expect(find.text(welcome), findsOneWidget);
  });

  testWidgets('account creation fails and is retried', (tester) async {
    final repository = FakeAuthRepository()..broken = true;
    await pumpApp(tester, repository);
    await requestCode(tester);
    await confirmCode(tester);
    await tester.tap(find.text('Пропустити'));
    await tester.pumpAndSettle();
    expect(find.text('Не вдалося створити акаунт'), findsOneWidget);

    repository.broken = false;
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();
    expect(find.text('Вітаємо! Акаунт успішно створено'), findsOneWidget);
  });

  test('test login accepts only the built-in code', () async {
    final repository = TestAuthRepository();
    await expectLater(
      repository.verifyCode(email: 'a@b.ua', code: '000000'),
      throwsA(AuthFailure.invalidCode),
    );
    expect(repository.currentUser, isNull);

    await repository.verifyCode(email: 'a@b.ua', code: testLoginCode);
    expect(repository.currentUser?.email, 'a@b.ua');
  });

  test('code screen needs a requested code', () {
    expect(
      redirectFor(location: Routes.code, user: null, hasPendingCode: false),
      Routes.login,
    );
  });

  test('Supabase errors map to messages', () {
    AuthFailure from(String code) =>
        AuthFailure.from(AuthApiException('', statusCode: '400', code: code));

    expect(from('otp_expired'), AuthFailure.invalidCode);
    expect(from('over_email_send_rate_limit'), AuthFailure.tooManyRequests);
    expect(from('email_address_not_authorized'), AuthFailure.invalidEmail);
    expect(from('something_else'), AuthFailure.unknown);
    expect(
      AuthFailure.from(AuthRetryableFetchException()),
      AuthFailure.network,
    );
    expect(
      AuthFailure.from(AuthRetryableFetchException(statusCode: '500')),
      AuthFailure.unknown,
    );
  });
}
