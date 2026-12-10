import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/filter_screen.dart';
import 'package:zyn/screens/sell_screen.dart';

import 'helpers.dart';

void main() {
  testWidgets('cars never show or ask for a body type', (tester) async {
    final state = await bootToHome(tester);
    expect(find.text('Body type'), findsNothing);
    expect(find.text('Hatchback'), findsNothing);

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final car = state.cars.firstWhere((c) => c.type == ListingType.car);
    for (final screen in <Widget>[
      const SellScreen(initialType: ListingType.car),
      FilterScreen(filter: CarFilter(type: ListingType.car)),
      CarDetailScreen(car: car),
    ]) {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await tester.pumpAndSettle();
      final scroll = find.byType(Scrollable).first;
      for (var i = 0; i < 8; i++) {
        expect(find.text('Body type'), findsNothing, reason: '$screen');
        expect(find.text('Body type *'), findsNothing, reason: '$screen');
        expect(find.text('Sedan'), findsNothing, reason: '$screen');
        await tester.drag(scroll, const Offset(0, -400), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      nav.pop();
      await tester.pumpAndSettle();
    }
  });

  test('old saved car searches drop their body type', () {
    final f = carFilterFromJson({'type': 'car', 'bodyType': 'Sedan'});
    expect(f.bodyType, isNull);
    // Other categories keep theirs.
    final bike = carFilterFromJson({'type': 'bike', 'bodyType': 'Scooter'});
    expect(bike.bodyType, 'Scooter');
  });
}
