import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/locations.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/filter_screen.dart';

import 'helpers.dart';

void main() {
  final all = buildSampleListings();

  test('only ads inside the range around the chosen place', () {
    final annaNagar = locate('Anna Nagar, Chennai')!.point;
    final near = CarFilter(
      nearPlace: 'Anna Nagar, Chennai',
      radiusKm: 10,
    ).apply(all);
    expect(near, isNotEmpty);
    for (final c in near) {
      expect(
        distanceKm(annaNagar, locate(c.location)!.point),
        lessThanOrEqualTo(10),
        reason: c.location,
      );
    }
    expect(near.any((c) => c.location.contains('Coimbatore')), isFalse);

    // A bigger range never shows fewer ads.
    final wide = CarFilter(
      nearPlace: 'Anna Nagar, Chennai',
      radiusKm: 50,
    ).apply(all);
    expect(wide.length, greaterThanOrEqualTo(near.length));
    expect(CarFilter().apply(all).length, greaterThan(wide.length));
  });

  test('"My location" uses the user\'s position', () {
    final madurai = cityPoint('Madurai, Tamil Nadu');
    final f = CarFilter(radiusKm: 25);
    final mine = f.apply(all, origin: madurai);
    expect(mine, isNotEmpty);
    expect(mine.every((c) => c.location.contains('Madurai')), isTrue);
    // Without a known position the range can't apply.
    expect(f.apply(all).length, all.length);
  });

  test('range survives saved searches and reads well', () {
    final f = carFilterFromJson(
      CarFilter(nearPlace: 'Velachery, Chennai', radiusKm: 5).toJson(),
    );
    expect(f.nearPlace, 'Velachery, Chennai');
    expect(f.radiusKm, 5);
    expect(f.activeCount, 1);
    expect(f.summary((p) => '$p'), 'Within 5 km of Velachery');
  });

  testWidgets('filter screen: pick a place and a range', (tester) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final filter = CarFilter();
    nav.push(MaterialPageRoute(builder: (_) => FilterScreen(filter: filter)));
    await tester.pumpAndSettle();

    expect(find.text('Location'), findsOneWidget);
    expect(find.text('Anywhere'), findsOneWidget);
    expect(find.textContaining('My location'), findsOneWidget);

    await tester.tap(find.textContaining('My location'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'anna');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anna Nagar, Chennai'));
    await tester.pumpAndSettle();
    expect(find.text('Anna Nagar, Chennai'), findsOneWidget);

    // Drag the range slider all the way left → 2 km.
    final slider = find.byType(Slider);
    await tester.drag(slider, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    expect(find.text('Within 2 km'), findsOneWidget);
  });

  testWidgets('Location shows for every category, even without brands', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    for (final t in ListingType.values) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => FilterScreen(filter: CarFilter(type: t)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Location'), findsOneWidget, reason: t.name);
      expect(find.text('Anywhere'), findsOneWidget, reason: t.name);
      nav.pop();
      await tester.pumpAndSettle();
    }
  });
}
