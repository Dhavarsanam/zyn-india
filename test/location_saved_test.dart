import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/locations.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/state/app_state.dart';
import 'package:zyn/utils/format.dart';

import 'helpers.dart';

void main() {
  test('nearest city and distances', () {
    // A point in Coimbatore's Gandhipuram.
    const p = LatLng(11.0183, 76.9725);
    expect(nearestCity(p, cities), 'Coimbatore, Tamil Nadu');
    final km = distanceKm(
      cityPoint('Chennai, Tamil Nadu')!,
      cityPoint('Coimbatore, Tamil Nadu')!,
    );
    expect(km, inInclusiveRange(400, 470));
    expect(formatDistance(0.43), '400 m');
    expect(formatDistance(4.56), '4.6 km');
    expect(formatDistance(123.4), '123 km');
  });

  test('nearest-first sort uses the origin', () {
    final f = CarFilter(sort: SortBy.nearest);
    const madurai = LatLng(9.9252, 78.1198);
    final sorted = f.apply(buildSampleCars(), origin: madurai);
    expect(sorted.first.location, endsWith('Madurai'));
  });

  test('GPS location sets the nearest city and survives restart', () async {
    final s = await freshState();
    s.setGpsLocation(const LatLng(11.0183, 76.9725));
    expect(s.city, 'Coimbatore, Tamil Nadu');
    expect(
      s.distanceTo(s.cars.firstWhere((c) => c.id == 'ZYN1007')),
      lessThan(1),
    );

    final again = AppState(await SharedPreferences.getInstance());
    expect(again.gpsPoint, isNotNull);
    again.setCity('Chennai, Tamil Nadu');
    expect(again.gpsPoint, isNull);
  });

  test('saved searches: match counts, new matches, persistence', () async {
    final s = await freshState();
    final filter = CarFilter(brands: {'Hyundai'}, maxPrice: 1500000);
    final saved = s.saveSearch('Hyundai under 15L', filter);
    expect(
      s.findSavedSearch(CarFilter(brands: {'Hyundai'}, maxPrice: 1500000)),
      same(saved),
    );
    expect(s.matchesFor(saved), hasLength(2));
    expect(s.newMatches(saved), 0);

    saved.lastSeen = DateTime(2000);
    expect(s.newMatches(saved), 2);
    s.markSearchSeen(saved);
    expect(s.newMatches(saved), 0);

    final again = AppState(await SharedPreferences.getInstance());
    final loaded = again.savedSearches.single;
    expect(loaded.name, 'Hyundai under 15L');
    expect(loaded.filter.brands, {'Hyundai'});
    expect(loaded.filter.summary(formatLakh), 'Hyundai · Under ₹ 15 L');
  });
}
