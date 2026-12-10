import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/catalog.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/screens/sell_screen.dart';

import 'helpers.dart';

void main() {
  test('every brand with ads has models, and sample models are listed', () {
    for (final t in [
      ListingType.car,
      ListingType.bike,
      ListingType.phone,
      ListingType.electronics,
    ]) {
      for (final b in brandsFor(t)) {
        expect(modelsFor(t, b.name), isNotEmpty, reason: '${t.name} ${b.name}');
      }
    }
    for (final c in buildSampleListings().where((c) => c.brand.isNotEmpty)) {
      expect(
        modelsFor(c.type, c.brand),
        contains(c.model),
        reason: '${c.brand} ${c.model}',
      );
    }
    // Land has no brands or models.
    expect(modelsFor(ListingType.land, 'Anything'), isEmpty);
  });

  test('models follow the brand, variants follow the model', () {
    expect(modelsFor(ListingType.car, 'Maruti Suzuki'), contains('Swift'));
    expect(
      modelsFor(ListingType.car, 'Maruti Suzuki'),
      isNot(contains('Creta')),
    );
    expect(variantsFor(ListingType.car, 'Maruti Suzuki', 'Swift'), [
      'LXI',
      'VXI',
      'ZXI',
      'ZXI+',
    ]);
    // Honda bikes and Honda cars are different lists.
    expect(modelsFor(ListingType.bike, 'Honda'), contains('Activa 6G'));
    expect(modelsFor(ListingType.car, 'Honda'), isNot(contains('Activa 6G')));
    expect(variantsFor(ListingType.car, 'Honda', 'Unknown'), isEmpty);
  });

  testWidgets('sell form: brand → model → variant, or type your own', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => const SellScreen(initialType: ListingType.car),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select brand'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maruti Suzuki').last);
    await tester.pumpAndSettle();

    // Models of that brand only.
    await tester.tap(find.text('Select model'));
    await tester.pumpAndSettle();
    expect(find.text('Swift'), findsOneWidget);
    expect(find.text('Creta'), findsNothing);
    expect(find.text('Other (type it)'), findsOneWidget);
    await tester.tap(find.text('Swift'));
    await tester.pumpAndSettle();

    // Variants of that model.
    await tester.tap(find.text('Select variant'));
    await tester.pumpAndSettle();
    expect(find.text('ZXI+'), findsOneWidget);
    await tester.tap(find.text('ZXI+'));
    await tester.pumpAndSettle();
    expect(find.text('Swift'), findsOneWidget);
    expect(find.text('ZXI+'), findsOneWidget);

    // A different brand clears the model and variant.
    await tester.tap(find.text('Maruti Suzuki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hyundai').last);
    await tester.pumpAndSettle();
    expect(find.text('Swift'), findsNothing);
    expect(find.text('Select model'), findsOneWidget);

    // Not in the list → type it.
    await tester.tap(find.text('Select model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other (type it)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. Swift, Creta, Nexon'),
      'Santro',
    );
    await tester.pumpAndSettle();
    expect(find.text('Santro'), findsOneWidget);
    // Unknown model → variant is a text box too.
    expect(
      find.widgetWithText(TextFormField, 'e.g. VXI, SX, XZ+'),
      findsOneWidget,
    );
  });
}
