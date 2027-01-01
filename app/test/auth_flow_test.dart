import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_app/auth/auth_providers.dart';
import 'package:library_app/auth/auth_repository.dart';
import 'package:library_app/auth/email_screen.dart';
import 'package:library_app/auth/test_auth_repository.dart';
import 'package:library_app/connection.dart';
import 'package:library_app/main.dart';
import 'package:library_app/router.dart';
import 'package:library_app/terms/terms.dart';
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
  DateTime Function()? now,
  List<Term> terms = const [],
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
        clockProvider.overrideWithValue(now ?? DateTime.now),
        initialTermsProvider.overrideWithValue(terms),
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

Future<void> openAccount(WidgetTester tester) async {
  await tester.tap(find.text('Кабінет'));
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

    await tester.tap(find.text('Перейти до моїх термінів'));
    await tester.pumpAndSettle();
    expect(find.text('Мої терміни'), findsOneWidget);

    await openAccount(tester);
    expect(find.text('Привіт, Кристина!'), findsOneWidget);

    await tester.tap(find.text('Вийти'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Вийти'));
    await tester.pumpAndSettle();
    expect(find.text(welcome), findsOneWidget);
  });

  testWidgets('returning user goes straight to the terms', (tester) async {
    await pumpApp(tester, FakeAuthRepository(onboarded: true));
    await requestCode(tester);
    await confirmCode(tester);
    expect(find.text('Мої терміни'), findsOneWidget);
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
    await openAccount(tester);
    await tester.tap(find.text('Особисті дані'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ольга');
    await tester.pump();
    await tester.tap(find.text('Зберегти'));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Ольга!'), findsOneWidget);
  });

  testWidgets('leaving personal data asks about an unsaved name', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(tester, repository);
    await openAccount(tester);
    await tester.tap(find.text('Особисті дані'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ольга');
    await tester.pump();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Вийти без збереження?'), findsOneWidget);
    await tester.tap(find.text('Залишитися'));
    await tester.pumpAndSettle();
    expect(find.text('Ольга'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Не зберігати'));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Оля!'), findsOneWidget);
    expect(repository.currentUser?.name, 'Оля');
  });

  testWidgets('personal data without changes closes at once', (tester) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(tester, repository);
    await openAccount(tester);
    await tester.tap(find.text('Особисті дані'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Привіт, Оля!'), findsOneWidget);
  });

  testWidgets('code screen: the keyboard leaves room for the field', (
    tester,
  ) async {
    await pumpApp(tester, FakeAuthRepository());
    await requestCode(tester);
    final scrolled = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.text('Продовжити'),
    );
    expect(scrolled, findsNothing);

    // 336 logical pixels, as on a large iPhone.
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
    await tester.pumpAndSettle();
    expect(scrolled, findsOneWidget);
    expect(find.text('Продовжити'), findsOneWidget);
  });

  testWidgets('full account: library card', (tester) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(tester, repository);
    await openAccount(tester);
    await tester.tap(find.text('Розгорнути список'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    await tester.tap(find.text('Прив’язати читацький квиток'));
    await tester.pumpAndSettle();
    expect(find.text('№ 12345'), findsOneWidget);
  });

  testWidgets('terms: empty state leads to the library card', (tester) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(tester, repository);
    expect(find.text('Поки що немає термінів'), findsOneWidget);

    await tester.tap(find.text('Прив’язати читацький квиток'));
    await tester.pumpAndSettle();
    expect(find.text('Читацький квиток'), findsOneWidget);
  });

  testWidgets('terms: statuses, filters and reminders', (tester) async {
    final repository = FakeAuthRepository()..currentUser = signedInUser;
    await pumpApp(
      tester,
      repository,
      now: () => DateTime(2026, 12, 23, 21),
      terms: [
        (
          id: '1',
          kind: TermKind.book,
          title: 'Кобзар',
          date: DateTime(2026, 12, 20),
          remind: false,
        ),
        (
          id: '2',
          kind: TermKind.medicine,
          title: 'Парацетамол',
          date: DateTime(2027, 1, 6),
          remind: false,
        ),
      ],
    );
    expect(find.text('Прострочено'), findsOneWidget);
    expect(find.text('Повернути до 20.12.2026'), findsOneWidget);
    expect(find.text('Залишилося 14 днів'), findsOneWidget);

    await tester.tap(find.text('Ліки'));
    await tester.pumpAndSettle();
    expect(find.text('Кобзар'), findsNothing);
    expect(find.text('Парацетамол'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  test('days left in Ukrainian', () {
    expect(daysLeftText(-1), 'Прострочено');
    expect(daysLeftText(0), 'Останній день');
    expect(daysLeftText(1), 'Залишився 1 день');
    expect(daysLeftText(3), 'Залишилося 3 дні');
    expect(daysLeftText(12), 'Залишилося 12 днів');
    expect(daysLeftText(21), 'Залишився 21 день');
    expect(daysLeft(DateTime(2027, 1, 6), DateTime(2026, 12, 23, 23)), 14);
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

  testWidgets('five wrong codes lock the code until a new one is sent', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 23, 12);
    final repository = FakeAuthRepository(onboarded: true);
    await pumpApp(tester, repository, now: () => now);
    await requestCode(tester);
    expect(find.text('Залишилось спроб: 5'), findsOneWidget);

    for (var left = 4; left >= 0; left--) {
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      expect(find.text('Залишилось спроб: $left'), findsOneWidget);
    }
    expect(find.text(AuthFailure.attemptsExhausted.message), findsOneWidget);

    // Going back does not give new attempts.
    await tester.tap(find.text('Змінити'));
    await tester.pumpAndSettle();
    await requestCode(tester);
    expect(find.text(AuthFailure.attemptsExhausted.message), findsOneWidget);
    expect(repository.codesSent, 1);

    now = now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Надіслати новий код'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Надіслати новий код'));
    await tester.pumpAndSettle();
    expect(repository.codesSent, 2);
    expect(find.text('Залишилось спроб: 5'), findsOneWidget);

    await confirmCode(tester);
    expect(find.text('Мої терміни'), findsOneWidget);
  });

  testWidgets('after a resend a wrong code points to the last email', (
    tester,
  ) async {
    var now = DateTime(2027, 1, 2, 12);
    await pumpApp(
      tester,
      FakeAuthRepository(onboarded: true),
      now: () => now,
    );
    await requestCode(tester);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.invalidCode.message), findsOneWidget);

    now = now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Надіслати новий код'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Надіслати новий код'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.wrongOrReplacedCode.message), findsOneWidget);
  });

  test('the sixth code is refused for 30 minutes', () async {
    var now = DateTime(2027, 1, 2, 12);
    final repository = FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    final codes = container.read(pendingCodeProvider.notifier);
    Future<void> request(String email) =>
        codes.request(email, createAccount: true);

    for (var i = 0; i < 5; i++) {
      await request('a@b.ua');
      now = now.add(const Duration(seconds: 61));
    }
    expect(repository.codesSent, 5);
    await expectLater(
      request('a@b.ua'),
      throwsA(AuthFailure.codeLimitReached),
    );
    expect(repository.codesSent, 5);

    // Another email has its own limit.
    await request('other@b.ua');
    expect(repository.codesSent, 6);

    now = now.add(const Duration(minutes: 30));
    await request('a@b.ua');
    expect(repository.codesSent, 7);
  });

  testWidgets('the account fits a small phone with the largest text', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..currentUser = (
        email: 'kristina.shevchenko@gmail.com',
        name: 'Кристина',
        libraryCard: '12345678901234567890',
        onboarded: true,
      );
    await pumpApp(tester, repository);
    tester.view.physicalSize = const Size(960, 2000);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await openAccount(tester);

    final expand = find.text('Розгорнути список');
    await tester.scrollUntilVisible(
      expand,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The last scroll step is only laid out with the next frame.
    await tester.pumpAndSettle();
    await tester.tap(expand);
    await tester.pumpAndSettle();
    // Near the top of the full list, so it is built before scrolling.
    expect(find.text('Email'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Налаштування'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the right code is refused after ten minutes', (tester) async {
    var now = DateTime(2026, 12, 23, 12);
    final repository = FakeAuthRepository();
    await pumpApp(tester, repository, now: () => now);
    await requestCode(tester);

    now = now.add(codeLifetime);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.expiredCode.message), findsOneWidget);
    expect(find.text('Залишилось спроб: 5'), findsOneWidget);
    expect(repository.currentUser, isNull);
  });

  testWidgets('a malformed email shows an error and sends nothing', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await pumpApp(tester, repository);
    await tester.enterText(find.byType(TextField), 'kristina@gmail');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Некоректний формат email'), findsOneWidget);
    expect(repository.codesSent, 0);

    await requestCode(tester);
    expect(find.text('Код підтвердження'), findsOneWidget);
  });

  test('email length limits', () {
    // The same addresses as in TC-AUTH-006.
    String address(int length, {int local = 64}) {
      final start = '${'a' * local}@${'b' * 63}.${'c' * 63}.';
      const end = '.invalid';
      return '$start${'d' * (length - start.length - end.length)}$end';
    }

    expect(address(254).length, 254);
    expect(emailProblem(address(253)), isNull);
    expect(emailProblem(address(254)), isNull);
    expect(emailProblem(address(255)), contains('254'));
    expect(emailProblem(address(250, local: 65)), contains('64'));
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
