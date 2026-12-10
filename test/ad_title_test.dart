import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/utils/ad_title.dart';

import 'helpers.dart';

void main() {
  void checkAll(List<String> titles) {
    expect(titles, isNotEmpty);
    expect(titles.toSet().length, titles.length, reason: 'no duplicates');
    for (final t in titles) {
      expect(t.length, inInclusiveRange(10, maxTitleLength), reason: t);
      expect(t, isNot(contains('  ')), reason: t);
      expect(t, isNot(startsWith(',')), reason: t);
      expect(t, isNot(endsWith(',')), reason: t);
      expect(t, isNot(endsWith('–')), reason: t);
      expect(t, isNot(contains(', ,')), reason: t);
    }
  }

  test('car titles use brand, model, year and the useful details', () {
    final titles = suggestTitles(
      type: ListingType.car,
      brand: 'Maruti Suzuki',
      model: 'Baleno',
      variant: 'Alpha',
      year: 2020,
      fuel: 'Petrol',
      transmission: 'Manual',
      owners: 1,
      km: 41000,
      city: 'Chennai, Tamil Nadu',
    );
    checkAll(titles);
    expect(titles.first, '2020 Maruti Suzuki Baleno Alpha – Petrol, Manual');
    expect(titles.any((t) => t.contains('1st owner')), isTrue);
    expect(titles.any((t) => t.contains('41,000 km')), isTrue);
    expect(titles.every((t) => t.contains('Baleno')), isTrue);
  });

  test('bike titles say Geared / Gearless and rentals say so', () {
    final titles = suggestTitles(
      type: ListingType.bike,
      brand: 'Royal Enfield',
      model: 'Classic 350',
      year: 2021,
      fuel: 'Petrol',
      transmission: 'Manual',
      rentPeriod: 'day',
    );
    checkAll(titles);
    expect(titles.first, contains('Geared'));
    expect(titles.every((t) => t.contains('for daily rent')), isTrue);
  });

  test('phone titles use storage, condition, battery, box and bill', () {
    final titles = suggestTitles(
      type: ListingType.phone,
      brand: 'Apple',
      model: 'iPhone 13',
      storageGb: 128,
      condition: 'Like new',
      battery: 89,
      hasBox: true,
      hasBill: true,
    );
    checkAll(titles);
    expect(titles.first, 'Apple iPhone 13 128 GB – Like new');
    expect(titles.any((t) => t.contains('89% battery')), isTrue);
    expect(titles.any((t) => t.contains('box & bill')), isTrue);
  });

  test('land titles use area, approval, type and place', () {
    final titles = suggestTitles(
      type: ListingType.land,
      bodyType: 'Residential plot',
      areaSqft: 1200,
      approval: 'DTCP approved',
      facing: 'East',
      roadFt: 30,
      corner: true,
      patta: true,
      locality: 'Porur',
    );
    checkAll(titles);
    expect(titles.first, '1,200 sq ft DTCP residential plot in Porur');
    expect(titles.any((t) => t.contains('East facing')), isTrue);
    expect(titles.any((t) => t.startsWith('Corner')), isTrue);
  });

  test('long details are trimmed to 70 characters, never cut mid-word', () {
    final titles = suggestTitles(
      type: ListingType.car,
      brand: 'Mercedes-Benz',
      model: 'GLE Coupe AMG Line Edition',
      variant: 'Night Package 4MATIC Plus',
      year: 2023,
      fuel: 'Diesel',
      transmission: 'Automatic',
      owners: 1,
      km: 12000,
    );
    checkAll(titles);
  });

  test('nothing to suggest until the key details are in', () {
    expect(suggestTitles(type: ListingType.car, model: 'Swift'), isEmpty);
    expect(
      titleNeeds(type: ListingType.car, brand: 'Honda'),
      'Add the brand and model first',
    );
    expect(
      titleNeeds(type: ListingType.land, bodyType: 'Farm land'),
      'Add the land type and plot area first',
    );
  });

  testWidgets('Suggest fills the title, which stays editable', (tester) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => const SellScreen(initialType: ListingType.phone),
      ),
    );
    await tester.pumpAndSettle();
    final form = find.byType(Scrollable).first;
    final suggest = find.text('Suggest');

    // No brand yet → a hint instead of titles.
    await tester.dragUntilVisible(suggest, form, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(suggest);
    await tester.pump();
    expect(find.text('Add the brand and model first'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    // Fill brand and model.
    await tester.dragUntilVisible(
      find.text('Select brand'),
      form,
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select brand'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('iPhone 13').last);
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(suggest, form, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(suggest);
    await tester.pumpAndSettle();
    expect(find.text('Suggested titles'), findsOneWidget);
    final first = find.descendant(
      of: find.byType(ListTile),
      matching: find.textContaining('Apple iPhone 13'),
    );
    await tester.tap(first.first);
    await tester.pumpAndSettle();
    final title = find.widgetWithText(TextFormField, 'Apple iPhone 13');
    expect(title, findsOneWidget);

    // Still a normal text box.
    await tester.enterText(title, 'Apple iPhone 13, sealed pack');
    await tester.pumpAndSettle();
    expect(find.text('Apple iPhone 13, sealed pack'), findsOneWidget);
  });
}
