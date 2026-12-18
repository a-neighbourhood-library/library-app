import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router.dart';
import '../widgets/common.dart';

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FormPage(
      children: [
        const SizedBox(height: 64),
        Center(
          child: Image.asset(
            'assets/images/firework.png',
            width: 152,
            height: 152,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 48),
        const PageTitle('Вітаємо! Акаунт успішно створено'),
        const SizedBox(height: 20),
        Text(
          'Тепер ви можете дбати про важливе в одному місці',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 64),
        PrimaryButton(
          label: 'Перейти до особистого кабінету',
          onPressed: () => context.go(Routes.account),
        ),
      ],
    );
  }
}
