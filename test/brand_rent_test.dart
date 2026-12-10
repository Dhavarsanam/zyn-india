import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/category_screen.dart';
import 'package:zyn/screens/results_screen.dart';
import 'package:zyn/widgets/car_cards.dart';

import 'helpers.dart';

void main() {
  testWidgets('a brand shows its rental cars on their own', (tester) async {
    final state = await bootToHome(tester);
    final maruti = state.cars.where(
      (c) => c.type == ListingType.car && c.brand == 'Maruti Suzuki',
    );
    final rent = maruti.where((c) => c.isRent).length;
    final sale = maruti.length - rent;
    expect(rent, greaterThan(0));

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          filter: CarFilter(type: ListingType.car, brands: {'Maruti Suzuki'}),
          title: 'Maruti Suzuki',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('All (${maruti.length})'), findsOneWidget);
    expect(find.text('For sale ($sale)'), findsOneWidget);
    expect(find.text('For rent ($rent)'), findsOneWidget);

    await tester.ensureVisible(find.text('For rent ($rent)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('For rent ($rent)'));
    await tester.pumpAndSettle();
    expect(find.text('$rent ads'), findsOneWidget);
    final cards = tester.widgetList<CarListCard>(find.byType(CarListCard));
    expect(cards, isNotEmpty);
    expect(
      cards.every((c) => c.car.isRent && c.car.brand == 'Maruti Suzuki'),
      isTrue,
    );
  });

  testWidgets('Cars page brand tiles show how many are for rent', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const CategoryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('2 for rent'), findsWidgets); // Maruti Suzuki
  });

  testWidgets('no buy / rent chips where nothing is for rent', (tester) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) =>
            ResultsScreen(filter: CarFilter(type: ListingType.phone)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('For rent'), findsNothing);
  });
}
