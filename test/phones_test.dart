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
  test('sample phones have real photos and phone data', () {
    final phones = buildSamplePhones();
    expect(phones, hasLength(12));
    for (final p in phones) {
      expect(p.isPhone, isTrue);
      expect(p.isVehicle, isFalse);
      expect(p.photos, isNotEmpty, reason: p.title);
      expect(p.photos.every((u) => photoCredit(u) != null), isTrue);
      expect(storageOptions, contains(p.storageGb));
      expect(phoneConditions, contains(p.condition));
      expect(phoneTypes, contains(p.bodyType));
      expect(p.kmDriven, 0);
    }
    expect(phoneBrandPhotos.keys, containsAll(['Apple', 'Samsung', 'Google']));
  });

  test('storage and condition filters', () {
    final all = buildSampleListings();
    final f = CarFilter(
      type: ListingType.phone,
      storages: {256},
      conditions: {'Like new'},
    );
    final r = f.apply(all);
    expect(r, isNotEmpty);
    expect(
      r.every((c) => c.storageGb == 256 && c.condition == 'Like new'),
      isTrue,
    );
    expect(f.activeCount, 2);

    final again = carFilterFromJson(f.toJson());
    expect(again.storages, {256});
    expect(again.conditions, {'Like new'});
    expect(again.summary((p) => '$p'), contains('256 GB'));
  });

  test('phone fields survive JSON and card specs read like a phone', () {
    final p = buildSamplePhones().first;
    final again = Car.fromJson(p.toJson());
    expect(again.type, ListingType.phone);
    expect(again.storageGb, 128);
    expect(again.condition, 'Like new');
    expect(again.hasBox, isTrue);
    expect(cardSpecs(p), '128 GB • Like new');
    expect(cardSpecs(p, long: true), '128 GB • 6 GB RAM • Like new');
    expect(storageLabel(1024), '1 TB');
  });

  testWidgets('Phones tab, sell form and detail page', (tester) async {
    final state = await bootToHome(tester);
    await tester.tap(find.text('Phones'));
    await tester.pumpAndSettle();
    // The tile opens the category page; come back to Home.
    expect(find.byType(CategoryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(state.homeType, ListingType.phone);
    // Brands, types and selling now live on the category page / SELL button.
    expect(find.text('Browse by brand'), findsNothing);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) => const SellScreen(initialType: ListingType.phone),
          ),
        );
    await tester.pumpAndSettle();
    // Selling a phone shows phone fields, not vehicle ones.
    expect(find.text('Year of purchase *'), findsOneWidget);
    expect(find.text('KM driven *'), findsNothing);
    expect(find.text('Fuel *'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('128 GB'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('128 GB'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close)); // leave the sell form
    await tester.pumpAndSettle();

    // Phone detail: specs, no EMI, no test drive.
    final phone = state.cars.firstWhere((c) => c.model == 'iPhone 13 Pro');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: phone)));
    await tester.pumpAndSettle();
    expect(find.text('6 GB RAM'), findsOneWidget);
    expect(find.text('Battery 88%'), findsOneWidget);
    expect(find.text('Book a test drive'), findsNothing);
    expect(find.text('EMI calculator'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Original box'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Original box'), findsOneWidget);
  });
}
