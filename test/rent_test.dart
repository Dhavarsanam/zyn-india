import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/stock_photos.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/utils/format.dart';
import 'package:zyn/widgets/car_cards.dart';

import 'helpers.dart';

void main() {
  test('sample rentals: real photos, period, deposit, own ids', () {
    final all = buildSampleListings();
    final rentals = all.where((c) => c.isRent).toList();
    expect(rentals, hasLength(7));
    expect(all.map((c) => c.id).toSet(), hasLength(all.length));
    for (final r in rentals) {
      expect(rentPeriodsFor(r.type), contains(r.rentPeriod), reason: r.title);
      expect(r.deposit, greaterThan(0));
      expect(r.photos.every((u) => photoCredit(u) != null), isTrue);
    }
    // Phones and electronics are sale-only.
    expect(rentPeriodsFor(ListingType.phone), isEmpty);
    expect(rentals.where((c) => c.isGadget), isEmpty);
  });

  test('price text shows the rent period', () {
    final all = buildSampleListings();
    final swift = all.firstWhere((c) => c.id == 'ZYN6001');
    expect(priceText(swift), '₹ 1,800 / day');
    final lease = all.firstWhere((c) => c.id == 'ZYN6006');
    expect(priceText(lease), '₹ 90,000 / year');
    expect(priceText(all.first), formatPrice(all.first.price));
    final again = Car.fromJson(swift.toJson());
    expect(again.rentPeriod, 'day');
    expect(again.deposit, 5000);
  });

  test('buy / rent filter', () {
    final all = buildSampleListings();
    final rent = CarFilter(type: ListingType.car, forRent: true).apply(all);
    expect(rent, isNotEmpty);
    expect(rent.every((c) => c.isRent), isTrue);
    final sale = CarFilter(type: ListingType.car, forRent: false).apply(all);
    expect(sale.any((c) => c.isRent), isFalse);
    expect(
      CarFilter(type: ListingType.car).apply(all).length,
      rent.length + sale.length,
    );
    expect(
      carFilterFromJson(CarFilter(forRent: true).toJson()).forRent,
      isTrue,
    );
  });

  testWidgets('rent out a car from the sell form; detail shows deposit', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const SellScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Ad type'), findsOneWidget);
    await tester.tap(find.text('Rent per day'));
    await tester.pumpAndSettle();
    // Rentals don't ask for year or km.
    expect(find.text('Year *'), findsNothing);
    expect(find.text('KM driven *'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. Swift, Creta, Nexon'),
      'Swift',
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    // The choice is kept in the draft.
    expect(state.sellDraft?['rentPeriod'], 'day');

    final swift = state.carById('ZYN6001')!;
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: swift)));
    await tester.pumpAndSettle();
    expect(find.text('₹ 1,800 / day'), findsOneWidget);
    expect(find.text('FOR RENT'), findsWidgets);
    expect(find.text('Security deposit: ₹ 5,000 (refundable)'), findsOneWidget);
    expect(find.text('EMI calculator'), findsNothing);
    expect(find.text('KM driven'), findsNothing);
    expect(find.text(formatKm(swift.kmDriven)), findsNothing);
  });

  test('rental cards show fuel and gearbox, not year and km', () {
    final r = buildSampleListings().firstWhere((c) => c.isRent && c.isVehicle);
    final spec = cardSpecs(r);
    expect(spec, isNot(contains('km')));
    expect(spec, isNot(contains('${r.year}')));
    expect(spec, contains(r.fuel));
  });
}
