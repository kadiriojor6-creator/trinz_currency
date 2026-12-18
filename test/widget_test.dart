import 'package:flutter_test/flutter_test.dart';

import 'package:trinz_currency/main.dart';

void main() {
  testWidgets('Welcome screen shows name, notice and both buttons',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TrinzApp());

    expect(find.text('Trinz Currency'), findsOneWidget);
    expect(find.text('TZD'), findsOneWidget);
    expect(find.textContaining('SIMULATED MONEY ONLY'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}