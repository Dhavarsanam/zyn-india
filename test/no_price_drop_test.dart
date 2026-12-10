import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/category_screen.dart';
import 'package:zyn/screens/filter_screen.dart';

import 'helpers.dart';

void main() {
  testWidgets('price drops appear nowhere', (tester) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> scan(String where) async {
      final scroll = find.byType(Scrollable).first;
      for (var i = 0; i < 10; i++) {
        expect(find.textContaining('Price drop'), findsNothing, reason: where);
        expect(find.byIcon(Icons.trending_down), findsNothing, reason: where);
        await tester.drag(scroll, const Offset(0, -500), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
    }

    await scan('home');
    for (final screen in <Widget>[
      const CategoryScreen(),
      FilterScreen(filter: CarFilter(type: ListingType.car)),
    ]) {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await tester.pumpAndSettle();
      await scan('$screen');
      nav.pop();
      await tester.pumpAndSettle();
    }
    expect(state.notifications.where((n) => n.kind == 'priceDrop'), isEmpty);
  });
}
