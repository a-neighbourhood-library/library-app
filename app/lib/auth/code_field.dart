import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Six boxes drawn under one invisible text field, so the system keyboard,
/// code autofill and screen readers work as with a normal field.
class CodeField extends StatelessWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.hasError = false,
    this.confirmed = false,
    this.readOnly = false,
  });

  static const length = 6;

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final bool hasError;
  final bool confirmed;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: ListenableBuilder(
                listenable: Listenable.merge([controller, focusNode]),
                builder: (context, _) => Row(
                  children: [
                    for (var i = 0; i < length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: _buildBox(context, i)),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: 'Код із 6 цифр',
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                readOnly: readOnly,
                showCursor: false,
                enableInteractiveSelection: false,
                // Keeps the attempts left, shown below, above the keyboard.
                scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 72),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(length),
                ],
                style: const TextStyle(color: Colors.transparent),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBox(BuildContext context, int index) {
    final text = controller.text;
    final filled = index < text.length;
    final active = focusNode.hasFocus && index == text.length;
    final digitColor = confirmed ? AppColors.green : AppColors.ink;
    final color = hasError
        ? AppColors.error
        : filled || active
        ? AppColors.green
        : AppColors.outline;

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: filled || active ? 2 : 1),
      ),
      child: Text(
        filled ? text[index] : '',
        // The boxes have a fixed size, so the digits grow only a little.
        textScaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: 1.3),
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: digitColor,
        ),
      ),
    );
  }
}
