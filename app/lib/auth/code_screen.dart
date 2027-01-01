import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_providers.dart';
import 'auth_repository.dart';
import 'code_field.dart';
import 'test_auth_repository.dart';

class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key});

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late final Timer _ticker;
  late final String _email;
  AuthFailure? _failure;
  bool _verifying = false;
  bool _resending = false;
  bool _confirmed = false;

  bool get _busy => _verifying || _resending || _confirmed;
  bool get _isComplete => _controller.text.length == CodeField.length;

  int get _secondsLeft {
    final sentAt = ref.read(pendingCodeProvider)?.sentAt;
    if (sentAt == null) return 0;
    final left = resendDelay - ref.read(clockProvider)().difference(sentAt);
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  int get _attemptsLeft =>
      maxCodeAttempts - (ref.read(pendingCodeProvider)?.failedAttempts ?? 0);

  @override
  void initState() {
    super.initState();
    _email = ref.read(pendingCodeProvider)?.email ?? '';
    // Redraws the resend countdown.
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    setState(() => _failure = null);
    if (_isComplete) _verify();
  }

  Future<void> _verify() async {
    if (_busy || !_isComplete || _attemptsLeft <= 0) return;
    setState(() {
      _verifying = true;
      _failure = null;
    });
    // Read before waiting: a successful sign-in closes this screen.
    final pendingCode = ref.read(pendingCodeProvider.notifier);
    try {
      await pendingCode.verify(_controller.text);
      if (mounted) {
        setState(() {
          _verifying = false;
          _confirmed = true;
        });
      }
      // Let the user see the confirmation. The router opens the next screen
      // once the pending code is cleared.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      pendingCode.clear();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _failure = error;
        // Keep the code after a network error, so that it can be retried.
        if (_isCodeRejected(error)) _controller.clear();
      });
      _focusNode.requestFocus();
    }
  }

  static bool _isCodeRejected(AuthFailure? failure) => switch (failure) {
    AuthFailure.invalidCode ||
    AuthFailure.wrongOrReplacedCode ||
    AuthFailure.expiredCode ||
    AuthFailure.attemptsExhausted => true,
    _ => false,
  };

  Future<void> _resend() async {
    if (_busy || _secondsLeft > 0) return;
    setState(() {
      _resending = true;
      _failure = null;
    });
    AuthFailure? failure;
    try {
      // The first request already created the account if it was needed.
      await ref
          .read(pendingCodeProvider.notifier)
          .request(_email, createAccount: false);
    } on AuthFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _resending = false;
      _failure = failure;
      if (failure == null) _controller.clear();
    });
    if (failure == null) _showMessage('Новий код надіслано');
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || _busy || _attemptsLeft <= 0) return;
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length != CodeField.length) {
      _showMessage('У буфері обміну немає коду з 6 цифр');
      return;
    }
    _controller.text = digits;
    _onChanged(digits);
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final attemptsLeft = _attemptsLeft;
    final locked = attemptsLeft <= 0;
    // Also when the user left this screen and came back to a locked code.
    final failure =
        _failure ?? (locked ? AuthFailure.attemptsExhausted : null);
    final secondsLeft = _secondsLeft;
    final countdown = '${secondsLeft ~/ 60}:'
        '${(secondsLeft % 60).toString().padLeft(2, '0')}';

    final text = Theme.of(context).textTheme;

    return FormPage(
      offline: failure == AuthFailure.network,
      showBack: true,
      bottom: PrimaryButton(
        label: 'Продовжити',
        busy: _verifying,
        onPressed: _isComplete && !_busy && !locked ? _verify : null,
      ),
      children: [
        const PageTitle('Код підтвердження'),
        const SizedBox(height: 12),
        Text(
          'Ми надіслали його на ваш email',
          textAlign: TextAlign.center,
          style: text.bodyLarge,
        ),
        FitText(
          _email,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        Center(
          child: TextButton(
            onPressed: _busy ? null : () => context.go(Routes.login),
            child: const Text(
              'Змінити',
              style: TextStyle(decoration: TextDecoration.underline),
            ),
          ),
        ),
        if (useTestLogin)
          const Text(
            'Тестовий режим: лист не надсилається, код $testLoginCode',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: 16),
        if (failure != null && failure != AuthFailure.network) ...[
          ErrorBanner(failure.message),
          const SizedBox(height: 16),
        ],
        if (_confirmed)
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.green),
                const SizedBox(width: 8),
                Text(
                  'Код підтверджено',
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          Text('Введіть його', style: text.bodyLarge),
        const SizedBox(height: 12),
        CodeField(
          controller: _controller,
          focusNode: _focusNode,
          hasError: _isCodeRejected(failure),
          confirmed: _confirmed,
          readOnly: _busy || locked,
          onChanged: _onChanged,
        ),
        if (!_confirmed) ...[
          const SizedBox(height: 8),
          Text(
            'Залишилось спроб: $attemptsLeft',
            style: text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton(
            onPressed: _busy || locked ? null : _paste,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: AppColors.ink,
              side: const BorderSide(color: AppColors.ink, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Вставити код'),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Не отримали код?',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        ),
        Center(
          child: secondsLeft > 0
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Надіслати повторно через $countdown',
                    style: text.bodyLarge?.copyWith(color: AppColors.muted),
                  ),
                )
              : TextButton(
                  onPressed: _busy ? null : _resend,
                  child: const Text('Надіслати новий код'),
                ),
        ),
      ],
    );
  }
}
