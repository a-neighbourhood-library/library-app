import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../connection.dart';
import '../router.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_providers.dart';
import 'auth_repository.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// What is wrong with [email], or null if a code can be sent to it.
/// The lengths are the limits of the email standard (RFC 5321).
String? emailProblem(String email) {
  if (!_emailPattern.hasMatch(email)) {
    return 'Некоректний формат email. Приклад: name@gmail.com';
  }
  if (email.length > 254) return 'Email задовгий. Максимум 254 символи.';
  if (email.indexOf('@') > 64) {
    return 'Частина email до @ задовга. Максимум 64 символи.';
  }
  return null;
}

/// First screen: creates an account or, after "Увійти", signs in to one.
class EmailScreen extends ConsumerStatefulWidget {
  const EmailScreen({super.key});

  @override
  ConsumerState<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends ConsumerState<EmailScreen> {
  final _controller = TextEditingController();
  AuthFailure? _failure;
  String? _emailProblem;
  bool _busy = false;

  /// The user said that they already have an account.
  bool _hasAccount = false;

  /// There was no internet when the app was opened.
  bool _offlineAtStart = false;
  bool _checking = false;

  String get _email => _controller.text.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    _checking = true;
    final online = await ref.read(connectionCheckProvider)();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _offlineAtStart = !online;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Returns whether [action] succeeded; shows the error if it did not.
  Future<bool> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    AuthFailure? failure;
    try {
      await action();
    } on AuthFailure catch (error) {
      failure = error;
    }
    if (!mounted) return false;
    setState(() {
      _busy = false;
      _failure = failure;
    });
    return failure == null;
  }

  Future<void> _submit() async {
    if (_busy || _email.isEmpty) return;
    final problem = emailProblem(_email);
    setState(() {
      _emailProblem = problem;
      if (problem != null) _failure = null;
    });
    if (problem != null) return;
    final sent = await _run(
      () => ref
          .read(pendingCodeProvider.notifier)
          .request(_email, createAccount: !_hasAccount),
    );
    if (sent && mounted) context.go(Routes.code);
  }

  // The router opens the next screen when the user changes.
  Future<void> _signInWithGoogle() =>
      _run(() => ref.read(authRepositoryProvider).signInWithGoogle());

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    final text = Theme.of(context).textTheme;

    if (_offlineAtStart) {
      return ProblemPage(
        icon: Icons.wifi_off_rounded,
        title: 'Немає з’єднання з інтернетом',
        message: 'Перевірте підключення до інтернету',
        retryLabel: 'Повторити спробу',
        busy: _checking,
        onRetry: () {
          setState(() => _checking = true);
          _checkConnection();
        },
      );
    }

    return FormPage(
      offline: failure == AuthFailure.network,
      children: [
        PageTitle(
          _hasAccount ? 'З поверненням!' : 'Привіт!',
          color: AppColors.teal,
        ),
        const SizedBox(height: 24),
        const CatAvatar(size: 120),
        const SizedBox(height: 24),
        PageTitle(
          _hasAccount
              ? 'Увійдіть до свого акаунта'
              : 'Раді вас бачити у нашому додатку',
        ),
        const SizedBox(height: 32),
        if (failure != null && failure != AuthFailure.network) ...[
          ErrorBanner(failure.message),
          const SizedBox(height: 16),
        ],
        Text(
          'Вкажіть вашу електронну пошту',
          style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          readOnly: _busy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(
            hintText: 'Email',
            errorText: _emailProblem,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {
            _failure = null;
            _emailProblem = null;
          }),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: failure == AuthFailure.network
              ? 'Повторити спробу'
              : 'Отримати код',
          busy: _busy,
          onPressed: _email.isNotEmpty ? _submit : null,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _signInWithGoogle,
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.ink),
          icon: Image.asset(
            'assets/images/google.png',
            width: 24,
            height: 24,
            excludeFromSemantics: true,
          ),
          label: const Text('Увійти через Google'),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _hasAccount ? 'Ще не маєте акаунта?' : 'Вже маєте акаунт?',
              style: text.bodyLarge,
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _hasAccount = !_hasAccount;
                      _failure = null;
                    }),
              child: Text(_hasAccount ? 'Створити' : 'Увійти'),
            ),
          ],
        ),
      ],
    );
  }
}
