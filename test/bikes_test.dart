import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/stock_photos.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';

import 'package:zyn/screens/category_screen.dart';

import 'helpers.dart';

void main() {
  test('sample bikes all have real photos and bike data', () {
    final bikes = buildSampleBikes();
    expect(bikes, hasLength(14));
    for (final b in bikes) {
      expect(b.isBike, isTrue);
      expect(b.photos, isNotEmpty, reason: b.title);
      expect(b.photos.every((p) => photoCredit(p) != null), isTrue);
      expect(bikeTypes, contains(b.bodyType));
      expect(
        bikeBrands.any((br) => br.name == b.brand),
        isTrue,
        reason: b.brand,
      );
    }
    // Every bike brand used has a brand photo or is shown with initials.
    expect(bikeBrandPhotos.keys, contains('Royal Enfield'));
  });

  test('category filter separates cars and bikes', () {
    final all = buildSampleListings();
    final bikes = CarFilter(type: ListingType.bike).apply(all);
    final cars = CarFilter(type: ListingType.car).apply(all);
    expect(bikes.every((c) => c.isBike), isTrue);
    expect(cars.any((c) => c.isBike), isFalse);
    expect(bikes.length + cars.length, lessThan(all.length));
    // Honda makes both — the category keeps them apart.
    final hondaBikes = CarFilter(
      type: ListingType.bike,
      brands: {'Honda'},
      forRent: false,
    ).apply(all);
    expect(hondaBikes.single.model, 'Activa 6G');
  });

  test('bike fields survive JSON and labels read Geared / Gearless', () {
    final b = buildSampleBikes().first;
    final again = Car.fromJson(b.toJson());
    expect(again.type, ListingType.bike);
    expect(again.engineCc, 346);
    expect(transmissionLabel(ListingType.bike, 'Manual'), 'Geared');
    expect(transmissionLabel(ListingType.bike, 'Automatic'), 'Gearless');
    expect(transmissionLabel(ListingType.car, 'Manual'), 'Manual');
    // Old saved ads without a type are cars.
    final json = b.toJson()..remove('type');
    expect(Car.fromJson(json).type, ListingType.car);
  });

  testWidgets('Home switches between cars and bikes', (tester) async {
    final state = await bootToHome(tester);
    expect(find.text('Body type'), findsNothing);

    await tester.tap(find.text('Bikes'));
    await tester.pumpAndSettle();
    // The tile opens the category page; come back to Home.
    expect(find.byType(CategoryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(state.homeType, ListingType.bike);
    // Brands, types and selling now live on the category page / SELL button.
    expect(find.text('Browse by brand'), findsNothing);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) => const SellScreen(initialType: ListingType.bike),
          ),
        );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Gearless'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Gear type *'), findsOneWidget);
    expect(find.text('Geared'), findsOneWidget);
    expect(find.text('Gearless'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Select brand'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Select brand'));
    await tester.pumpAndSettle();
    expect(find.text('Royal Enfield'), findsWidgets);
    expect(find.text('Maruti Suzuki'), findsNothing);
    await tester.tapAt(const Offset(20, 20)); // close the sheet
    await tester.pumpAndSettle();

    // Switching the ad to a car swaps the options.
    await tester.scrollUntilVisible(
      find.text('Car'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Car').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Transmission *'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('Manual'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Manual'), findsOneWidget);
  });
}
