import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/fare_check.dart';
import 'package:rainwater_calculator/models/fare_tariff.dart';
import 'package:rainwater_calculator/screens/show_drive_screen.dart';

void main() {
  test('Fare verdict distinguishes fair, slightly high, and overcharged', () {
    FareCheck checkWithQuote(double quote) => FareCheck(
      distanceKm: 1,
      quotedFare: quote,
      baseFare: 100,
      distanceFare: 0,
      nightCharge: 0,
      waitingCharge: 0,
      estimatedFare: 100,
      waitingMinutes: 0,
      isNightRide: false,
      checkedAt: DateTime(2026),
    );

    expect(checkWithQuote(105).verdict, 'Fair');
    expect(checkWithQuote(115).verdict, 'Slightly high');
    expect(checkWithQuote(125).verdict, 'Overcharged');
    expect(checkWithQuote(115).priceDifference, 15);
    expect(checkWithQuote(115).priceDifferencePercent, 15);
    expect(checkWithQuote(80).priceDifferencePercent, -20);
    expect(checkWithQuote(0).priceDifferencePercent, -100);
  });

  test('Difference percentage is unavailable for a zero estimate', () {
    final check = FareCheck(
      distanceKm: 1,
      quotedFare: 10,
      baseFare: 0,
      distanceFare: 0,
      nightCharge: 0,
      waitingCharge: 0,
      estimatedFare: 0,
      waitingMinutes: 0,
      isNightRide: false,
      checkedAt: DateTime(2026),
    );

    expect(check.priceDifference, 10);
    expect(check.priceDifferencePercent, isNull);
  });

  test('Fare checks calculate the per-person amount for three passengers', () {
    final check = FareCheck(
      distanceKm: 1,
      quotedFare: 60,
      baseFare: 90,
      distanceFare: 0,
      nightCharge: 0,
      waitingCharge: 0,
      estimatedFare: 90,
      waitingMinutes: 0,
      isNightRide: false,
      checkedAt: DateTime(2026),
      passengerCount: 3,
    );

    expect(check.estimatedFarePerPerson, 30);
    expect(check.quotedFarePerPerson, 20);
    final restored = FareCheck.fromJson(check.toJson());
    expect(restored.distanceKm, check.distanceKm);
    expect(restored.estimatedFare, check.estimatedFare);
    expect(restored.quotedFare, check.quotedFare);
    expect(restored.passengerCount, 3);
  });

  test('Tariff serialization retains night charge state and hours', () {
    const tariff = FareTariff(
      nightChargeEnabled: false,
      nightStartMinuteOfDay: 21 * 60 + 30,
      nightEndMinuteOfDay: 6 * 60 + 15,
    );
    final restored = FareTariff.fromJson(tariff.toJson());

    expect(restored.nightChargeEnabled, isFalse);
    expect(restored.nightStartMinuteOfDay, 21 * 60 + 30);
    expect(restored.nightEndMinuteOfDay, 6 * 60 + 15);
  });

  test('Night charge hours support a range that crosses midnight', () {
    const tariff = FareTariff(
      nightStartMinuteOfDay: 22 * 60,
      nightEndMinuteOfDay: 5 * 60,
    );

    expect(tariff.isNightChargeTime(DateTime(2026, 12, 30, 21, 59)), isFalse);
    expect(tariff.isNightChargeTime(DateTime(2026, 12, 30, 22)), isTrue);
    expect(tariff.isNightChargeTime(DateTime(2026, 12, 31, 4, 59)), isTrue);
    expect(tariff.isNightChargeTime(DateTime(2026, 12, 31, 5)), isFalse);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Fair auto shell renders the fare-checking tabs', (tester) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    expect(find.text('fair auto'), findsOneWidget);
    expect(find.text('Calculate fare'), findsOneWidget);
    expect(find.text('Tariff setting'), findsOneWidget);
    expect(find.text('History'), findsNWidgets(2));
    expect(find.text('Help'), findsNWidgets(2));
  });

  testWidgets('Calculator offers Tamil voice input selection', (tester) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();

    expect(find.text('Voice input language'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('தமிழ்').last);
    await tester.pumpAndSettle();

    expect(find.text('தமிழ்'), findsOneWidget);
  });

  testWidgets('Help explains the fare formula and estimate limitations', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help').last);
    await tester.pumpAndSettle();

    expect(find.text('How the fare is estimated'), findsOneWidget);
    expect(
      find.textContaining(
        'Estimated total = base + distance + waiting + night',
      ),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.textContaining('only an estimate'), findsOneWidget);
    expect(
      find.textContaining('not a guaranteed or official fare'),
      findsOneWidget,
    );
  });

  testWidgets('Fare calculation and history work with networking disabled', (
    tester,
  ) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = _OfflineHttpOverrides();
    try {
      await tester.pumpWidget(const FairAutoApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Calculate fare'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), '1');
      await tester.enterText(find.byType(TextFormField).at(1), '50');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      final nightChargeSwitch = find.widgetWithText(
        SwitchListTile,
        'Night charge',
      );
      if (tester.widget<SwitchListTile>(nightChargeSwitch).value) {
        await tester.tap(find.text('Night charge'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('See my fare estimate'));
      await tester.tap(find.text('See my fare estimate'));
      await tester.pumpAndSettle();
      expect(find.text('Fare breakdown'), findsOneWidget);

      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      expect(find.text('1 trip'), findsOneWidget);
      expect(find.textContaining('1.00 km'), findsOneWidget);
    } finally {
      HttpOverrides.global = previousOverrides;
    }
  });

  testWidgets('Live drive screen updates the large fare and shows SOS', (
    tester,
  ) async {
    final fare = ValueNotifier<double>(100);
    final distance = ValueNotifier<double>(2.5);
    final farePerPerson = ValueNotifier<double>(50);
    final passengerCount = ValueNotifier<int>(2);

    await tester.pumpWidget(
      MaterialApp(
        home: ShowDriveScreen(
          estimatedFare: fare,
          distanceKm: distance,
          farePerPerson: farePerPerson,
          passengerCount: passengerCount,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('₹100'), findsOneWidget);
    expect(find.text('₹50 each · 2 passengers'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    fare.value = 140;
    await tester.pump();
    expect(find.text('₹140'), findsOneWidget);

    fare.dispose();
    distance.dispose();
    farePerPerson.dispose();
    passengerCount.dispose();
  });

  testWidgets('Fare estimate displays the selected passenger split', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<int>),
        matching: find.text('3'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '1');
    await tester.enterText(find.byType(TextFormField).at(1), '60');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    final nightChargeSwitch = find.widgetWithText(
      SwitchListTile,
      'Night charge',
    );
    if (tester.widget<SwitchListTile>(nightChargeSwitch).value) {
      await tester.tap(find.text('Night charge'));
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹10 per person (3 passengers)'), findsOneWidget);
    expect(
      find.text('Driver’s price per person (3 passengers)'),
      findsOneWidget,
    );
    expect(find.text('₹20'), findsOneWidget);
  });

  testWidgets('Fare calculator estimates and saves a quoted ride', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '2.5');
    await tester.enterText(find.byType(TextFormField).at(1), '48');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    final nightChargeSwitch = find.widgetWithText(
      SwitchListTile,
      'Night charge',
    );
    if (tester.widget<SwitchListTile>(nightChargeSwitch).value) {
      await tester.tap(find.text('Night charge'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('Fare breakdown'), findsOneWidget);
    expect(find.text('Base fare'), findsOneWidget);
    expect(find.text('Distance charge'), findsOneWidget);
    expect(find.text('Night charge'), findsNWidgets(2));
    expect(find.text('Waiting charge'), findsOneWidget);
    expect(find.text('Total fare'), findsOneWidget);
    expect(find.text('₹30'), findsOneWidget);
    expect(find.text('₹18'), findsOneWidget);
    expect(find.text('₹48'), findsOneWidget);
    expect(find.text('₹0 (0.0%) matches estimate'), findsOneWidget);
    expect(find.text('Fair'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Share fare estimate on WhatsApp'), findsOneWidget);

    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('₹48 paid'), findsOneWidget);
    expect(find.textContaining('2.50 km · ₹48 estimated'), findsOneWidget);
    expect(find.text('Monthly auto spending'), findsOneWidget);
    expect(find.text('₹48'), findsOneWidget);
    expect(find.text('1 trip'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('₹48 paid'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '2.5');
    await tester.pumpAndSettle();
    expect(find.text('1 trip'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'no matching trip');
    await tester.pumpAndSettle();
    expect(find.text('No trips match your search.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Delete trip record'));
    await tester.tap(find.byTooltip('Delete trip record'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No trips yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('History').last);
    await tester.pumpAndSettle();
    expect(find.text('No trips yet'), findsOneWidget);
  });

  testWidgets('Fare inputs report empty, zero, and negative values', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required'), findsNWidgets(2));

    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '0');
    await tester.enterText(find.byType(TextFormField).at(1), '-5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('Value must be greater than zero'), findsOneWidget);
    expect(find.text('Negative values are not allowed'), findsOneWidget);
  });

  testWidgets('Waiting timer adds its elapsed charge to the fare', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff setting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(4), '60');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enable night charge'));
    await tester.tap(find.text('Enable night charge'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save tariff settings'));
    await tester.tap(find.text('Save tariff settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '1');
    await tester.enterText(find.byType(TextFormField).at(1), '60');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start'));
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 30));

    expect(find.text('00:00:30'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(2))
          .controller
          ?.text,
      '0.500',
    );

    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹30'), findsNWidgets(2));
    expect(find.text('₹60'), findsOneWidget);
  });

  testWidgets('Reset trip details clears inputs and the fare result', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculate fare'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '2.5');
    await tester.enterText(find.byType(TextFormField).at(1), '48');
    await tester.enterText(find.byType(TextFormField).at(2), '6');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();
    expect(find.text('Fare breakdown'), findsOneWidget);

    await tester.ensureVisible(find.text('Reset trip details'));
    await tester.tap(find.text('Reset trip details'));
    await tester.pumpAndSettle();

    expect(find.text('Fare breakdown'), findsNothing);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(2))
          .controller
          ?.text,
      '0',
    );
  });

  testWidgets('Tariff settings are used by the fare calculator', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff setting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '50');
    await tester.enterText(find.byType(TextFormField).at(4), '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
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
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final nightChargeSwitch = find.widgetWithText(
      SwitchListTile,
      'Night charge',
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Night charge'));
    if (!tester.widget<SwitchListTile>(nightChargeSwitch).value) {
      await tester.tap(find.text('Night charge'));
      await tester.pumpAndSettle();
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('See my fare estimate'));
    await tester.tap(find.text('See my fare estimate'));
    await tester.pumpAndSettle();

    expect(find.text('₹50'), findsOneWidget);
    expect(find.text('₹20'), findsOneWidget);
    expect(find.text('₹14'), findsOneWidget);
    expect(find.text('-₹34 (-40.5%) below estimate'), findsOneWidget);
    expect(find.text('₹84'), findsOneWidget);
  });

  testWidgets('Tariff settings remain after restarting the app', (
    tester,
  ) async {
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff setting'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '61');
    await tester.enterText(find.byType(TextFormField).at(4), '3.5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enable night charge'));
    await tester.tap(find.text('Enable night charge'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save tariff settings'));
    await tester.tap(find.text('Save tariff settings'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller
          ?.text,
      '61',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(4))
          .controller
          ?.text,
      '3.5',
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Enable night charge'),
          )
          .value,
      isFalse,
    );
  });
}

class _OfflineHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw const SocketException('Network disabled for offline test.');
  }
}
