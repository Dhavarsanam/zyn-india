import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/l10n/ta.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/utils/format.dart';
import 'package:zyn/widgets/car_image.dart';
import 'package:zyn/widgets/common.dart';

/// Every string that reaches tr() must have a Tamil translation.
void main() {
  // Brand names / proper nouns that are intentionally not translated.
  const untranslated = {
    'OpenStreetMap contributors',
    'Language / மொழி',
    'TECHNOLOGY PRIVATE LIMITED',
  };

  test('every tr() literal has a Tamil translation', () {
    final lit = RegExp(
      r"""\btr\(\s*(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")""",
    );
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final m in lit.allMatches(f.readAsStringSync())) {
        final key = (m[1] ?? m[2]!)
            .replaceAll(r"\'", "'")
            .replaceAll(r'\"', '"')
            .replaceAll(r'\n', '\n');
        if (!tamil.containsKey(key) && !untranslated.contains(key)) {
          missing.add(key);
        }
      }
    }
    expect(missing, isEmpty, reason: 'Add these to lib/l10n/ta.dart');
  });

  test('every data value shown via tr() has a Tamil translation', () {
    final values = <String>{
      ...fuelTypes,
      ...transmissions,
      ...bodyTypes,
      ...insuranceTypes,
      ...sellerTypes,
      ...carColours.keys,
      ...bikeFuelTypes,
      ...bikeTypes,
      ...phoneTypes,
      ...phoneConditions,
      ...electronicsTypes,
      ...ownerLabels,
      ...landTypes,
      ...approvals,
      ...facings,
      ...landSellerTypes,
      ...areaUnits.keys,
      ...rentSuffix.values,
      for (final t in ListingType.values) ...[t.plural, t.singular],
      for (final s in SortBy.values) s.label,
      for (final v in [
        ...CarImage.views,
        ...CarImage.bikeViews,
        ...CarImage.phoneViews,
        ...CarImage.electronicsViews,
        ...CarImage.landViews,
      ])
        v.$2,
      for (final t in transmissions)
        for (final type in ListingType.values) transmissionLabel(type, t),
    };
    final missing = values.where((v) => !tamil.containsKey(v)).toList();
    expect(missing, isEmpty, reason: 'Add these to lib/l10n/ta.dart');
  });
}
