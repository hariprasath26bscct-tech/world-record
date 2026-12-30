import 'package:flutter_test/flutter_test.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  testWidgets('Fair auto shell renders the fare-checking tabs', (tester) async {
    await tester.pumpWidget(const FairAutoApp());
    expect(find.text('fair auto'), findsOneWidget);
    expect(find.text('Check a fare'), findsOneWidget);
    expect(find.text('History'), findsNothing);
    expect(find.text('Know more'), findsOneWidget);
  });

  testWidgets('Fare calculator estimates and saves a quoted ride', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.tap(find.text('Check a fare'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Distance'), '5');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quoted fare'),
      '100',
    );
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹93'), findsOneWidget);
    expect(find.text('Looks fair'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('₹100'), findsOneWidget);
    expect(find.text('1 fare check'), findsOneWidget);
  });
}
