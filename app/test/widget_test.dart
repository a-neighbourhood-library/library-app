import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:library_app/screens/welcome_screen.dart';

void main() {
  testWidgets('Welcome screen shows title and features', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('Welcome to Terminok'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Medicines'), findsOneWidget);
  });
}
