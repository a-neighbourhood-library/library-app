import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';
import 'auth_providers.dart';
import 'auth_repository.dart';

/// Optional name step, shown once after the first sign-in.
class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  final _controller = TextEditingController();
  AuthFailure? _failure;
  bool _busy = false;

  /// What the user chose last, to try it again.
  String? _submittedName;

  String get _name => _controller.text.trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _complete(String? name) async {
    if (_busy) return;
    _submittedName = name;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      // The router opens the next screen when the user changes.
      await ref.read(authRepositoryProvider).completeProfile(name);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;

    if (failure == AuthFailure.unknown) {
      return ProblemPage(
        icon: Icons.error_outline_rounded,
        title: 'Не вдалося створити акаунт',
        message: 'Виникла технічна помилка. Спробуйте ще раз',
        retryLabel: 'Повторити',
        onRetry: () => _complete(_submittedName),
        secondary: TextButton(
          onPressed: ref.read(authRepositoryProvider).signOut,
          child: const Text('Повернутися до входу'),
        ),
      );
    }

    return FormPage(
      offline: failure == AuthFailure.network,
      children: [
        const SizedBox(height: 24),
        const CatAvatar(),
        const SizedBox(height: 24),
        const PageTitle('Як до вас звертатися?'),
        const SizedBox(height: 32),
        if (failure != null && failure != AuthFailure.network) ...[
          ErrorBanner(failure.message),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _controller,
          readOnly: _busy,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.givenName],
          inputFormatters: [LengthLimitingTextInputFormatter(40)],
          decoration: const InputDecoration(labelText: 'Ім’я'),
          onChanged: (_) => setState(() => _failure = null),
          onSubmitted: (_) {
            if (_name.isNotEmpty) _complete(_name);
          },
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Продовжити',
          busy: _busy,
          onPressed: _name.isEmpty ? null : () => _complete(_name),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _busy ? null : () => _complete(null),
          child: const Text('Пропустити'),
        ),
      ],
    );
  }
}
