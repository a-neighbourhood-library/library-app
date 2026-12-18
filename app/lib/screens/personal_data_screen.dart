import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../auth/auth_repository.dart';
import '../router.dart';
import '../widgets/common.dart';

/// Shows the email and lets the user change their name.
class PersonalDataScreen extends ConsumerStatefulWidget {
  const PersonalDataScreen({super.key});

  @override
  ConsumerState<PersonalDataScreen> createState() => _PersonalDataScreenState();
}

class _PersonalDataScreenState extends ConsumerState<PersonalDataScreen> {
  late final AppUser? _user = ref.read(currentUserProvider);
  late final _controller = TextEditingController(text: _user?.name);
  AuthFailure? _failure;
  bool _busy = false;

  String get _name => _controller.text.trim();
  bool get _canSave => _name.isNotEmpty && _name != _user?.name;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_canSave) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    AuthFailure? failure;
    try {
      await ref.read(authRepositoryProvider).completeProfile(_name);
    } on AuthFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failure = failure;
    });
    if (failure == null) context.go(Routes.account);
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    final text = Theme.of(context).textTheme;

    return FormPage(
      offline: failure == AuthFailure.network,
      title: 'Особисті дані',
      showBack: true,
      bottom: PrimaryButton(
        label: 'Зберегти',
        busy: _busy,
        onPressed: _canSave ? _save : null,
      ),
      children: [
        if (failure != null && failure != AuthFailure.network) ...[
          ErrorBanner(failure.message),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _controller,
          readOnly: _busy,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Ім’я',
            counterText: '',
          ),
          onChanged: (_) => setState(() => _failure = null),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 24),
        Text('Email', style: text.bodyMedium),
        const SizedBox(height: 4),
        Text(_user?.email ?? '', style: text.bodyLarge),
      ],
    );
  }
}
