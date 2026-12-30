import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('Fair auto shell renders the fare-checking tabs', (tester) async {
    await tester.pumpWidget(const FairAutoApp());
    expect(find.text('fair auto'), findsOneWidget);
    expect(find.text('Calculate fare'), findsOneWidget);
    expect(find.text('Tariff setting'), findsOneWidget);
    expect(find.text('History'), findsNWidgets(2));
    expect(find.text('Help'), findsNWidgets(2));
  });

  testWidgets('Fare calculator estimates and saves a quoted ride', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '2.5');
    await tester.enterText(find.byType(TextFormField).at(1), '48');
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹48'), findsOneWidget);
    expect(find.text('Looks fair'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('₹48'), findsOneWidget);
    expect(find.textContaining('2.5 km · ₹48 estimated'), findsOneWidget);
    expect(find.text('1 fare check'), findsOneWidget);
  });

  testWidgets('Tariff settings are used by the fare calculator', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.tap(find.text('Tariff setting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '50');
    await tester.enterText(find.byType(TextFormField).at(4), '2');
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save tariff settings'));
    await tester.tap(find.text('Save tariff settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    expect(find.textContaining('₹50 minimum'), findsOneWidget);
    expect(find.textContaining('₹2.00/min wait'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '1');
    await tester.enterText(find.byType(TextFormField).at(1), '50');
    await tester.enterText(find.byType(TextFormField).at(2), '10');
    await tester.tap(find.text('Night ride'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹84'), findsOneWidget);
  });
}
