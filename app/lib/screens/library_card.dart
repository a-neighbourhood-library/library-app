import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../auth/auth_repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Library card in the account: a form while there is no [number], then the
/// saved number.
class LibraryCard extends ConsumerStatefulWidget {
  const LibraryCard({super.key, required this.number});

  final String? number;

  @override
  ConsumerState<LibraryCard> createState() => _LibraryCardState();
}

class _LibraryCardState extends ConsumerState<LibraryCard> {
  static const _minLength = 4;

  late final _controller = TextEditingController(text: widget.number);
  AuthFailure? _failure;
  bool _busy = false;
  bool _editing = false;

  bool get _isValid => _controller.text.length >= _minLength;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    if (_busy || !_isValid) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    AuthFailure? failure;
    try {
      await ref
          .read(authRepositoryProvider)
          .linkLibraryCard(_controller.text);
    } on AuthFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failure = failure;
      if (failure == null) _editing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final number = widget.number;
    final text = Theme.of(context).textTheme;

    return SectionCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Читацький квиток',
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const _Bars(),
                ],
              ),
              const SizedBox(height: 16),
              if (number == null || _editing)
                ..._buildForm(text, isLinked: number != null)
              else
                ..._buildLinked(text, number),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildForm(TextTheme text, {required bool isLinked}) {
    final failure = _failure;

    return [
      TextField(
        controller: _controller,
        readOnly: _busy,
        autocorrect: false,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-zА-Яа-яІіЇїЄєҐґ-]')),
          LengthLimitingTextInputFormatter(20),
        ],
        decoration: const InputDecoration(labelText: '№'),
        onChanged: (_) => setState(() => _failure = null),
        onSubmitted: (_) => _link(),
      ),
      const SizedBox(height: 12),
      if (failure != null) ...[
        ErrorBanner(failure.message),
        const SizedBox(height: 12),
      ],
      if (!isLinked) ...[
        Text.rich(
          const TextSpan(
            text: 'Не прив’язаний. ',
            style: TextStyle(color: AppColors.error),
            children: [
              TextSpan(
                text: 'Додайте квиток для автоматичного отримання книг',
                style: TextStyle(color: AppColors.ink),
              ),
            ],
          ),
          style: text.bodyLarge,
        ),
        const SizedBox(height: 16),
      ],
      PrimaryButton(
        label: isLinked ? 'Зберегти' : 'Прив’язати читацький квиток',
        busy: _busy,
        onPressed: _isValid ? _link : null,
      ),
    ];
  }

  List<Widget> _buildLinked(TextTheme text, String number) {
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: FitText('№ $number', style: text.titleLarge),
      ),
      const SizedBox(height: 4),
      Text(
        '✓ Прив’язаний',
        style: text.bodyLarge?.copyWith(
          color: AppColors.green,
          fontWeight: FontWeight.w600,
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => setState(() => _editing = true),
          child: const Text('Змінити номер'),
        ),
      ),
    ];
  }
}

/// Barcode-like decoration. It does not encode the number: a real barcode
/// needs the format that the library's scanners read.
class _Bars extends StatelessWidget {
  const _Bars();

  static const _widths = [5.0, 3.0, 8.0, 5.0, 8.0, 5.0, 3.0];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final width in _widths)
          Container(
            width: width,
            height: 36,
            margin: const EdgeInsets.only(left: 4),
            color: AppColors.ink,
          ),
      ],
    );
  }
}
