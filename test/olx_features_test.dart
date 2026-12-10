import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/filter_screen.dart';
import 'package:zyn/screens/results_screen.dart';
import 'package:zyn/utils/format.dart';

import 'helpers.dart';

void main() {
  test('new ad fields survive save and load', () {
    final c = buildSampleListings().first.copyWith({
      'sellerVerified': true,
      'negotiable': true,
      'exchange': true,
      'finance': true,
      'makeMonth': 6,
    });
    final again = Car.fromJson(c.toJson());
    expect(again.sellerVerified, isTrue);
    expect(again.negotiable, isTrue);
    expect(again.exchange, isTrue);
    expect(again.finance, isTrue);
    expect(again.makeMonth, 6);
  });

  test('samples have verified dealers, exchange, loans and negotiable', () {
    final all = buildSampleListings();
    expect(all.where((c) => c.sellerVerified), isNotEmpty);
    expect(all.where((c) => c.negotiable), isNotEmpty);
    expect(all.where((c) => c.exchange), isNotEmpty);
    expect(all.where((c) => c.finance), isNotEmpty);
    // Only business sellers are verified; only used vehicles take exchange.
    expect(
      all
          .where((c) => c.sellerVerified)
          .every((c) => c.sellerType != 'Individual'),
      isTrue,
    );
    expect(
      all.where((c) => c.exchange).every((c) => c.isVehicle && !c.isRent),
      isTrue,
    );
  });

  test('exchange and loan filters', () {
    final all = buildSampleListings();
    final f = CarFilter(type: ListingType.car, exchange: true, finance: true);
    final hits = f.apply(all);
    expect(hits, isNotEmpty);
    expect(hits.every((c) => c.exchange && c.finance), isTrue);
    expect(f.activeCount, 2);
    final again = carFilterFromJson(f.toJson());
    expect(again.exchange && again.finance, isTrue);
  });

  testWidgets('ad page: verified, negotiable, listed count, specs, shortcuts', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    final car = state.cars.firstWhere(
      (c) =>
          c.type == ListingType.car &&
          c.sellerVerified &&
          c.exchange &&
          c.makeMonth > 0,
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)));
    await tester.pumpAndSettle();

    expect(find.text('VERIFIED'), findsOneWidget);
    expect(
      find.text('Negotiable'),
      car.negotiable ? findsOneWidget : findsNothing,
    );

    final scroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    Future<void> see(Finder f) async {
      await tester.scrollUntilVisible(f, 250, scrollable: scroll);
      expect(f, findsWidgets);
    }

    await see(find.text(monthNames[car.makeMonth - 1]));
    await see(find.text('Exchange'));
    await see(find.text('Loan available'));
    final listed = state.cars.where((c) => c.sellerId == car.sellerId).length;
    await see(
      find.text(listed == 1 ? '1 item listed' : '$listed items listed'),
    );
    await see(find.text('More like this'));

    final city = car.location.split(',').last.trim();
    final brandLink = find.text('${car.brand} Cars in $city');
    await see(brandLink);
    await tester.ensureVisible(brandLink);
    await tester.pumpAndSettle();
    await tester.tap(brandLink);
    await tester.pumpAndSettle();
    final results = tester.widget<ResultsScreen>(find.byType(ResultsScreen));
    expect(results.filter.brands, {car.brand});
    expect(results.filter.nearPlace, city);
  });

  testWidgets('filters offer exchange and loan for vehicles', (tester) async {
    await bootToHome(tester);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) =>
                FilterScreen(filter: CarFilter(type: ListingType.car)),
          ),
        );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Exchange accepted'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Loan available'), findsOneWidget);
  });
}
