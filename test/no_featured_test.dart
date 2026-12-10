import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/category_screen.dart';

import 'helpers.dart';

void main() {
  testWidgets('no featured badge on home, category or detail', (tester) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> scan(String where) async {
      final scroll = find.byType(Scrollable).first;
      for (var i = 0; i < 8; i++) {
        expect(find.text('FEATURED'), findsNothing, reason: where);
        await tester.drag(scroll, const Offset(0, -500), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
    }

    await scan('home');
    nav.push(MaterialPageRoute(builder: (_) => const CategoryScreen()));
    await tester.pumpAndSettle();
    await scan('cars page');
    nav.push(
      MaterialPageRoute(builder: (_) => CarDetailScreen(car: state.cars.first)),
    );
    await tester.pumpAndSettle();
    expect(find.text('FEATURED'), findsNothing);
  });
}
