import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/brand_logos.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/data/stock_photos.dart';
import 'package:zyn/models/car.dart';

void main() {
  test('almost every brand has a credited logo', () {
    final missing = <String>[];
    for (final t in ListingType.values) {
      for (final b in brandsFor(t)) {
        final logo = brandLogoFor(b.name, t);
        if (logo == null) {
          missing.add(b.name);
          continue;
        }
        // Bundled with the app, so they are sharp and work offline.
        expect(logo.url, startsWith('assets/logos/'));
        expect(File(logo.url).existsSync(), isTrue, reason: logo.url);
        expect(photoCredit(logo.url), isNotNull, reason: b.name);
        expect(logo.license, isNotEmpty, reason: b.name);
      }
    }
    // Not on Wikimedia Commons; these keep their initials / photo.
    expect(missing.toSet(), {'Jawa', 'boAt'});
  });

  test('Honda bikes use the wing, Honda cars the H', () {
    expect(
      brandLogoFor('Honda', ListingType.bike)!.url,
      isNot(brandLogoFor('Honda', ListingType.car)!.url),
    );
    expect(brandLogoFor('Apple', ListingType.electronics), isNotNull);
  });
}
