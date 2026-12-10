import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/extras.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/rent_request_screen.dart';

import 'helpers.dart';

void main() {
  test('licence numbers: shape check and masking', () {
    expect(isValidLicence('TN01 20190012345'), isTrue);
    expect(isValidLicence('tn-01-2019-0012345'), isTrue);
    expect(isValidLicence('12345'), isFalse);
    expect(isValidLicence('HELLO WORLD'), isFalse);
    expect(maskLicence('TN01 20190012345'), 'TN01•••••••2345');
  });

  testWidgets('rental ads ask for trip and licence before the request goes', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final swift = state.carById('ZYN6001')!;
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: swift)));
    await tester.pumpAndSettle();
    // Rentals get a rent request instead of a test drive.
    expect(find.text('Book a test drive'), findsNothing);
    final vertical = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Request to rent'),
      300,
      scrollable: vertical.first,
    );
    await tester.tap(find.text('Request to rent'));
    await tester.pumpAndSettle();

    // Name and phone come from the profile.
    await tester.scrollUntilVisible(
      find.text('9876543210'),
      200,
      scrollable: vertical.first,
    );
    expect(find.text('Test User'), findsOneWidget);

    // Nothing is sent until the important details are in.
    await tester.tap(find.text('Send rent request'));
    await tester.pumpAndSettle();
    expect(state.rentRequests, isEmpty);

    await tester.scrollUntilVisible(
      find.text('9:00 AM'),
      -200,
      scrollable: vertical.first,
    );
    expect(find.text('Pick a time'), findsOneWidget);
    await tester.ensureVisible(find.text('9:00 AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9:00 AM'));
    await tester.tap(find.byIcon(Icons.add));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('3 days'), findsOneWidget);

    final list = vertical.first;
    Future<void> fill(String label, String text) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.scrollUntilVisible(field, 200, scrollable: list);
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
    }

    await fill('Driving licence number *', '12345');
    await tester.tap(find.text('Send rent request'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid licence number, e.g. TN01 20190012345'),
      findsOneWidget,
    );
    expect(state.rentRequests, isEmpty);
    await fill('Driving licence number *', 'TN01 20190012345');

    Future<void> tapText(String text) async {
      await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tapText('Aadhaar');
    await tapText(
      'I will show my original driving licence and ID proof at pickup.',
    );
    await tapText(
      'I am 21 or older and my licence is valid for the whole trip.',
    );
    await tapText(
      'I will pay the ₹ 5,000 refundable deposit at pickup, return it on time with the same fuel level, and pay for any damage, tolls or fines during my trip.',
    );
    // 3 days × ₹ 1,800 + ₹ 5,000 deposit.
    expect(find.text('₹ 10,400'), findsOneWidget);
    await tester.tap(find.text('Send rent request'));
    await tester.pumpAndSettle();

    expect(state.rentRequests, hasLength(1));
    final r = state.rentRequests.first;
    expect(r.units, 3);
    expect(r.licence, 'TN0120190012345');
    expect(r.idProof, 'Aadhaar');
    // The owner gets a summary in chat with the licence masked.
    final msg = state.conversations.first.messages.last.text;
    expect(msg, contains('🚗 Rent request'));
    expect(msg, contains('TN01•••••••2345'));
    expect(msg, isNot(contains('20190012345')));
    expect(msg, contains('Aadhaar'));
    // Remembered for next time.
    expect(state.renterInfo?['licence'], 'TN0120190012345');

    nav.push(MaterialPageRoute(builder: (_) => const RentRequestsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('REQUESTED'), findsOneWidget);
    expect(find.text(swift.title), findsOneWidget);
  });
}
