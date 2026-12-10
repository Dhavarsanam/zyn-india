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
  test('sample land has photos, area and approval', () {
    final plots = buildSampleLand();
    expect(plots, hasLength(9));
    for (final p in plots) {
      expect(p.isLand, isTrue, reason: p.title);
      expect(p.isVehicle, isFalse);
      expect(p.isGadget, isFalse);
      expect(p.brand, isEmpty);
      expect(p.photos, isNotEmpty, reason: p.title);
      expect(p.photos.every((u) => photoCredit(u) != null), isTrue);
      expect(landTypes, contains(p.bodyType));
      expect(approvals, contains(p.approval));
      expect(landSellerTypes, contains(p.sellerType));
      expect(p.areaSqft, greaterThan(0));
      expect(p.pricePerSqft, greaterThan(0));
    }
  });

  test('area units convert to and from square feet', () {
    expect(areaLabel(1200, 'sq ft'), '1,200 sq ft');
    expect(areaLabel(2400, 'grounds'), '1 grounds');
    expect(areaLabel(87120, 'acres'), '2 acres');
    expect(areaLabel((80 * 435.6).round(), 'cents'), '80 cents');
    expect(areaLabel((1.5 * 43560).round(), 'acres'), '1.5 acres');
  });

  test('land survives JSON and reads well on cards', () {
    final omr = buildSampleLand().first;
    expect(cardSpecs(omr), '1,200 sq ft • DTCP approved');
    final again = Car.fromJson(omr.toJson());
    expect(again.type, ListingType.land);
    expect(again.areaSqft, 1200);
    expect(again.approval, 'DTCP approved');
    expect(again.patta, isTrue);
    expect(again.pricePerSqft, 3500);
  });

  test('land filters: approval, facing, budget above 50 L', () {
    final all = buildSampleListings();
    final dtcp = CarFilter(
      type: ListingType.land,
      approvals: {'DTCP approved'},
    ).apply(all);
    expect(dtcp, isNotEmpty);
    expect(dtcp.every((c) => c.approval == 'DTCP approved'), isTrue);

    // ₹1 Cr+ plots are not cut off by the old ₹50 L cap.
    final expensive = CarFilter(
      type: ListingType.land,
      minPrice: 10000000,
    ).apply(all);
    expect(expensive.map((c) => c.id), contains('ZYN5002'));

    // Saved searches keep the land filters; old "₹50 L = no limit" upgrades.
    final f = carFilterFromJson(
      CarFilter(type: ListingType.land, facings: {'East'}).toJson(),
    );
    expect(f.facings, {'East'});
    expect(
      carFilterFromJson({'maxPrice': 5000000}).maxPrice,
      CarFilter.maxPriceLimit,
    );
    expect(CarFilter.sliderMaxFor(ListingType.land), 50000000);
    expect(CarFilter.sliderMaxFor(ListingType.car), 5000000);

    // Cheapest per sq ft first.
    final byRate = CarFilter(
      type: ListingType.land,
      sort: SortBy.rateLow,
    ).apply(all);
    final rates = [for (final c in byRate) c.pricePerSqft!];
    expect(rates, [...rates]..sort());
    expect(SortBy.forType(ListingType.land), isNot(contains(SortBy.kmLow)));
    expect(SortBy.forType(ListingType.car), isNot(contains(SortBy.rateLow)));
  });

  testWidgets('Land tab, sell form and detail page', (tester) async {
    final state = await bootToHome(tester);
    await tester.tap(find.text('Properties').first);
    await tester.pumpAndSettle();
    // The tile opens the category page; come back to Home.
    expect(find.byType(CategoryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(state.homeType, ListingType.land);
    // Brands, types and selling now live on the category page / SELL button.
    expect(find.text('Browse by brand'), findsNothing);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) => const SellScreen(initialType: ListingType.land),
          ),
        );
    await tester.pumpAndSettle();
    // Sell form: land fields instead of brand / km.
    expect(find.text('Brand *'), findsNothing);
    expect(find.text('KM driven *'), findsNothing);
    final form = find.byType(Scrollable).first;
    final areaField = find.widgetWithText(TextFormField, 'e.g. 1200');
    await tester.scrollUntilVisible(areaField, 200, scrollable: form);
    await tester.enterText(areaField, '2');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('acres').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('acres').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('= 87,120 sq ft'),
      100,
      scrollable: form,
    );
    await tester.scrollUntilVisible(
      find.text('Approval *'),
      200,
      scrollable: form,
    );
    await tester.scrollUntilVisible(
      find.text('Ad title *'),
      200,
      scrollable: form,
    );
    // No Owner / Agent / Builder choice in the user app.
    expect(find.text('Listed by'), findsNothing);
    expect(find.text('Builder'), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Detail: land specs, site visit, land loan EMI.
    final omr = state.cars.firstWhere((c) => c.id == 'ZYN5001');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: omr)));
    await tester.pumpAndSettle();
    expect(find.text('₹ 3,500 / sq ft'), findsOneWidget);
    expect(find.text('Book a site visit'), findsOneWidget);
    expect(find.text('Book a test drive'), findsNothing);
    final detail = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Land loan EMI'),
      300,
      scrollable: detail,
    );
    expect(find.text('Patta / Chitta'), findsOneWidget);
    expect(find.text('KM driven'), findsNothing);
  });
}
