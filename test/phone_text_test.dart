import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/utils/phone_text.dart';

import 'helpers.dart';

void main() {
  testWidgets('Sell won’t take a phone number in the title or description', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => const SellScreen(initialType: ListingType.phone),
      ),
    );
    await tester.pumpAndSettle();
    final form = find.byType(Scrollable).first;

    Finder field(String hintStart) => find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          (w.decoration?.hintText ?? '').startsWith(hintStart),
    );
    final titleField = field('Mention the key features');
    final descField = field('Include condition');
    await tester.dragUntilVisible(descField, form, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.enterText(titleField, 'Pixel 7 call 98400 12345');
    await tester.enterText(
      descField,
      'Good phone, no scratches. WhatsApp +91-90031-55678 for details.',
    );
    await tester.pumpAndSettle();

    final next = find.widgetWithText(FilledButton, 'Next');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(descField, form, const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(find.textContaining('(98400 12345)'), findsOneWidget);
    expect(find.textContaining('(+91-90031-55678)'), findsOneWidget);
  });

  test('finds phone numbers the way sellers type them', () {
    for (final t in [
      'Call 98400 12345',
      '+91-98400-12345',
      '+91 9840012345',
      '919840012345',
      '09840012345',
      'WhatsApp 9.8.4.0.0.1.2.3.4.5',
      '9 8 4 0 0 1 2 3 4 5',
      'Office 044-2345 6789',
      'ph:9840012345.',
    ]) {
      expect(findPhones(t), hasLength(1), reason: t);
    }
  });

  test('leaves prices, years, km and registrations alone', () {
    for (final t in [
      '₹ 14,50,000',
      'Price 1450000',
      'Year 2019, 38500 km',
      'ZYN1001',
      'TN 09 AB 1234',
      'iPhone 13 Pro 128 GB',
      '5 grounds, 2400 sq ft',
      'Survey no. 123/4A, patta ready',
      'Deposit 5000 for 3 days',
      '1,200 sq ft DTCP',
    ]) {
      expect(hasPhone(t), isFalse, reason: t);
    }
  });

  test('no sample ad trips the check', () {
    for (final c in buildSampleListings()) {
      expect(hasPhone('${c.title}\n${c.description}'), isFalse, reason: c.id);
    }
  });
}
