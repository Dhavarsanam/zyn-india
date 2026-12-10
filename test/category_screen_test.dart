import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/screens/category_screen.dart';
import 'package:zyn/screens/filter_screen.dart';
import 'package:zyn/screens/results_screen.dart';
import 'package:zyn/widgets/common.dart';

import 'helpers.dart';

void main() {
  testWidgets('Cars tile opens the cars page with everything for cars', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    // Leave the Home tab on another category first.
    state.setHomeType(ListingType.bike);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cars').first);
    await tester.pumpAndSettle();

    expect(find.byType(CategoryScreen), findsOneWidget);
    expect(state.homeType, ListingType.car);
    expect(find.text('Find your next car'), findsOneWidget);
    expect(find.text('Buy a car'), findsOneWidget);
    expect(find.text('Rent a car'), findsOneWidget);
    expect(find.text('Maruti Suzuki'), findsWidgets);

    final scroll = find
        .descendant(
          of: find.byType(CategoryScreen),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first;
    // Banner has 3 counts; brands show at most 8, none with 0 ads.
    expect(find.text('Brands'), findsNothing);
    expect(find.text('0 ads'), findsNothing);
    expect(find.byType(BrandAvatar), findsAtLeastNWidgets(1));
    expect(
      tester.widgetList(find.byType(BrandAvatar)).length,
      lessThanOrEqualTo(8),
    );

    await tester.dragUntilVisible(
      find.textContaining('All Cars'),
      scroll,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('All Cars'), findsOneWidget);
    // Removed sections stay gone.
    for (final gone in ['Body type', 'Budget', 'Fuel']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    // Only cars here — no bikes.
    expect(find.textContaining('Royal Enfield'), findsNothing);

    // Car tools sit just above All Cars; the EMI calculator works on its own.
    await tester.dragUntilVisible(
      find.text('Car tools'),
      scroll,
      const Offset(0, 250),
    );
    await tester.pumpAndSettle();
    expect(find.text('Car tools'), findsOneWidget);
    final emi = find.text('EMI calculator');
    await tester.ensureVisible(emi);
    await tester.pumpAndSettle();
    await tester.tap(emi);
    await tester.pumpAndSettle();
    expect(find.text('Monthly EMI'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '1000000');
    await tester.pumpAndSettle();
    expect(find.text('₹ 10 L'), findsOneWidget);
  });

  testWidgets('every category tile opens its own page', (tester) async {
    final state = await bootToHome(tester);
    final cases = {
      'Bikes': ('Find your next bike', 'Rent a bike', 'Bike tools'),
      'Phones': ('Find your next phone', null, 'Phone tools'),
      'Electronics': ('Find your next gadget', null, 'Electronics tools'),
      'Properties': ('Find your next property', 'Rent land', 'Property tools'),
    };
    for (final MapEntry(key: tile, value: (hero, rent, tools))
        in cases.entries) {
      await tester.tap(find.text(tile).first);
      await tester.pumpAndSettle();
      final page = tester.widget<CategoryScreen>(find.byType(CategoryScreen));
      expect(state.homeType, page.type, reason: tile);
      expect(find.text(hero), findsOneWidget, reason: tile);
      expect(
        find.text(rent ?? 'Rent a car'),
        rent == null ? findsNothing : findsOneWidget,
        reason: tile,
      );
      if (page.type == ListingType.land) {
        // No brands for land — land types instead.
        expect(find.text('Browse by brand'), findsNothing);
        expect(find.text('Residential plot'), findsOneWidget);
      } else {
        expect(find.text('Browse by brand'), findsOneWidget, reason: tile);
      }
      // Tools (just the EMI calculator) only for bikes and land.
      if (rent != null) {
        final scroll = find
            .descendant(
              of: find.byType(CategoryScreen),
              matching: find.byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              ),
            )
            .first;
        await tester.dragUntilVisible(
          find.text(tools),
          scroll,
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        expect(find.text(tools), findsOneWidget, reason: tile);
        expect(find.text('EMI calculator'), findsOneWidget, reason: tile);
      }
      // Options that live elsewhere aren't repeated here.
      for (final dup in ['Compare', 'Saved searches', 'My site visits']) {
        expect(find.text(dup), findsNothing, reason: '$tile: $dup');
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Filters and Sort sit at the top of the cars page', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const CategoryScreen()));
    await tester.pumpAndSettle();
    final scroll = find
        .descendant(
          of: find.byType(CategoryScreen),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first;
    final sort = find.widgetWithText(OutlinedButton, 'Sort');
    // Visible straight away, above the banner.
    expect(sort, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Filters'), findsOneWidget);
    expect(
      tester.getTopLeft(sort).dy,
      lessThan(tester.getTopLeft(find.text('Find your next car')).dy),
    );
    // Still there after scrolling far down.
    await tester.drag(scroll, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(sort, findsOneWidget);

    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Price: Low to High'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultsScreen), findsOneWidget);
    final results = tester.state(find.byType(ResultsScreen));
    expect(results, isNotNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Filters opens the filter screen for cars.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(FilterScreen), findsOneWidget);
  });
}
