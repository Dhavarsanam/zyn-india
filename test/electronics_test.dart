import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/stock_photos.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/widgets/car_cards.dart';

import 'package:zyn/screens/category_screen.dart';

import 'helpers.dart';

void main() {
  test('sample electronics have real photos and gadget data', () {
    final items = buildSampleElectronics();
    expect(items, hasLength(11));
    for (final e in items) {
      expect(e.isElectronics, isTrue);
      expect(e.isGadget, isTrue);
      expect(e.isVehicle, isFalse);
      expect(e.photos, isNotEmpty, reason: e.title);
      expect(e.photos.every((u) => photoCredit(u) != null), isTrue);
      expect(electronicsTypes, contains(e.bodyType));
      expect(phoneConditions, contains(e.condition));
      // Extra fields only where they make sense.
      if (!needsScreen(ListingType.electronics, e.bodyType)) {
        expect(e.screenInches, isNull, reason: e.title);
      }
      if (!needsRam(ListingType.electronics, e.bodyType)) {
        expect(e.ramGb, isNull, reason: e.title);
      }
    }
  });

  test('every listing belongs to exactly one category', () {
    final all = buildSampleListings();
    final total = ListingType.values
        .map((t) => CarFilter(type: t).apply(all).length)
        .reduce((a, b) => a + b);
    expect(total, all.length);
    // Apple is both a phone brand and an electronics brand.
    final appleGadgets = CarFilter(
      type: ListingType.electronics,
      brands: {'Apple'},
    ).apply(all);
    expect(
      appleGadgets.map((c) => c.model),
      containsAll(['MacBook Air', 'Watch Series 7']),
    );
  });

  test('field rules per item type', () {
    expect(needsStorage(ListingType.electronics, 'Laptop'), isTrue);
    expect(needsStorage(ListingType.electronics, 'TV'), isFalse);
    expect(needsScreen(ListingType.electronics, 'TV'), isTrue);
    expect(needsRam(ListingType.electronics, 'Camera'), isFalse);
    expect(needsBattery(ListingType.electronics, 'Smartwatch'), isTrue);
    expect(needsStorage(ListingType.phone, null), isTrue);
    expect(needsScreen(ListingType.car, null), isFalse);
  });

  test('card specs read like electronics', () {
    final mac = buildSampleElectronics().first;
    expect(cardSpecs(mac), 'Laptop • 13" • 256 GB • Like new');
    final again = Car.fromJson(mac.toJson());
    expect(again.screenInches, 13);
    expect(again.type, ListingType.electronics);
  });

  testWidgets('Electronics tab, sell form and detail page', (tester) async {
    final state = await bootToHome(tester);
    await tester.tap(find.text('Electronics').first);
    await tester.pumpAndSettle();
    // The tile opens the category page; come back to Home.
    expect(find.byType(CategoryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(state.homeType, ListingType.electronics);
    // Brands, types and selling now live on the category page / SELL button.
    expect(find.text('Browse by brand'), findsNothing);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) =>
                const SellScreen(initialType: ListingType.electronics),
          ),
        );
    await tester.pumpAndSettle();
    // Sell form: pick "TV" → screen size shows, storage / RAM don't.
    expect(find.text('KM driven *'), findsNothing);
    final form = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('TV').last,
      200,
      scrollable: form,
    );
    await tester.tap(find.text('TV').last);
    await tester.pumpAndSettle();
    expect(find.text('Screen size'), findsOneWidget);
    expect(find.text('55"'), findsOneWidget);
    expect(find.text('RAM'), findsNothing);
    // Switch to Laptop → RAM and storage appear, TV sizes go.
    await tester.tap(find.text('Laptop').last);
    await tester.pumpAndSettle();
    expect(find.text('RAM'), findsOneWidget);
    expect(find.text('13"'), findsOneWidget);
    expect(find.text('55"'), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Detail: gadget specs, no EMI / test drive.
    final tv = state.cars.firstWhere((c) => c.model == 'OLED TV');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: tv)));
    await tester.pumpAndSettle();
    expect(find.text('55"'), findsOneWidget);
    expect(find.text('EMI calculator'), findsNothing);
    expect(find.text('Book a test drive'), findsNothing);
  });
}
