// Writes the app's sample listings and catalog to admin/src/data/seed.json,
// so the React admin panel starts with the same data as the app.
// Run:  flutter test tool/export_admin_seed_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car.dart';

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  test('export admin seed', () {
    final now = DateTime.now();
    final listings = [
      for (final c in buildSampleListings())
        {
          ...c.toJson(),
          'color': _hex(c.color.toARGB32()),
          // Admin re-anchors dates to its own "now" on first load.
          'hoursAgo': now.difference(c.postedAt).inHours,
        },
    ];
    final seed = {
      'generatedAt': now.toIso8601String(),
      'listings': listings,
      'catalog': {
        for (final t in ListingType.values)
          t.name: {
            'plural': t.plural,
            'singular': t.singular,
            'brands': [
              for (final b in brandsFor(t))
                {'name': b.name, 'color': _hex(b.color.toARGB32())},
            ],
            'types': bodyTypesFor(t),
            'fuels': fuelTypesFor(t),
            'rentPeriods': rentPeriodsFor(t),
            'sellerTypes': sellerTypesFor(t),
          },
      },
      'cities': cities,
      'transmissions': transmissions,
      'insuranceTypes': insuranceTypes,
      'phoneConditions': phoneConditions,
      'approvals': approvals,
      'facings': facings,
      'areaUnits': areaUnits,
      'testDriveSlots': timeSlots,
      'colours': carColours.keys.toList(),
    };
    final out = File('admin/src/data/seed.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(seed));
    // ignore: avoid_print
    print('Wrote ${listings.length} listings to ${out.path}');
  });
}
